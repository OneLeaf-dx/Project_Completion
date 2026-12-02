import 'package:flutter/foundation.dart';
import '../widgets/model_download_dialog.dart';
import '../../../core/services/model_provisioning_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import '../../../core/utils/text_sanitizer.dart';
import 'package:provider/provider.dart';
import '../../../core/mode/app_mode_manager.dart';
import '../../../core/services/knowledge_retrieval_service.dart';
import '../../../core/services/local_llm_service.dart';
import '../../../core/services/rag_orchestrator_service.dart';
import '../../../domain/models/retrieval_result.dart';
import '../../../domain/models/knowledge_slice.dart';
import '../widgets/farmer_app_bar.dart';
import '../../benchmark/widgets/telemetry_hud_panel.dart';

/// 聊天訊息資料模型
class ChatMessage {
  final String sender; // 'user' | 'assistant'
  String text;
  final RetrievalResult? retrievalResult;
  bool isStreaming;

  ChatMessage({
    required this.sender,
    required this.text,
    this.retrievalResult,
    this.isStreaming = false,
  });
}

/// 果農主畫面
class FarmerHomeScreen extends StatefulWidget {
  const FarmerHomeScreen({super.key});

  @override
  State<FarmerHomeScreen> createState() => _FarmerHomeScreenState();
}

class _FarmerHomeScreenState extends State<FarmerHomeScreen> {
  final TextEditingController _queryController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  bool _isGenerating = false;

  final List<ChatMessage> _messages = [
    ChatMessage(
      sender: 'assistant',
      text: '您好！我是您的柑橘病蟲害小幫手。\n目前已載入茂谷柑與常見柑橘的 33 筆原子切片，搭配端側 SLM 模型，不需連網即可提供精準即時的開卷診斷！',
    ),
  ];

  // 預留 YOLO 辨識模型接口：目前提供果農快速點擊常見病徵模擬
  final List<Map<String, String>> _quickDiseases = const [
    {'name': '潰瘍病', 'tag': '細菌性', 'icon': '🍋', 'symptom': '火山口隆起、鮮黃光暈'},
    {'name': '介殼蟲', 'tag': '害蟲', 'icon': '🪲', 'symptom': '枝葉蠟質覆蓋、分泌蜜露'},
    {'name': '潛葉蛾', 'tag': '害蟲', 'icon': '🐛', 'symptom': '嫩葉銀白銀色潛食隧道'},
    {'name': '日燒預防', 'tag': '生理管理', 'icon': '☀️', 'symptom': '向陽面高溫灼傷、碳酸鈣'},
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _initializeServices();
      }
    });
  }

  Future<void> _initializeServices() async {
    final modeManager = context.read<AppModeManager>();
    modeManager.updateModelStatus('加載 33 筆切片中...');
    await KnowledgeRetrievalService.instance.loadKnowledgeBase();

    // 在 Web 瀏覽器環境下直接以展示模式啟動，無需彈出 Android 沙盒下載視窗
    if (kIsWeb) {
      await LocalLlmService.instance.loadLocalModel();
      if (mounted) {
        modeManager.updateModelStatus('展示模式 (Web) · 33筆知識在庫');
      }
      return;
    }

    final isReady = await ModelProvisioningService.instance.isModelReady();
    if (!isReady && mounted) {
      modeManager.updateModelStatus('待下載專家模型 (379MB)');
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (_) => ModelDownloadDialog(
          onReady: () async {
            await LocalLlmService.instance.loadLocalModel();
            if (mounted) {
              modeManager.updateModelStatus('SLM v5 (398MB) 已掛載 · 33筆原子切片就緒');
            }
          },
        ),
      );
      return;
    }

    modeManager.updateModelStatus('掛載 SLM v5 GGUF...');
    final loaded = await LocalLlmService.instance.loadLocalModel();
    if (mounted) {
      if (loaded) {
        modeManager.updateModelStatus('SLM v5 (398MB) 已掛載 · 33筆原子切片就緒');
      } else {
        modeManager.updateModelStatus('模擬相容模式 · 33筆原子切片就緒');
      }
    }
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _handleAsk(String question) async {
    final q = question.trim();
    if (q.isEmpty || _isGenerating) return;

    final modeManager = context.read<AppModeManager>();

    setState(() {
      _messages.add(ChatMessage(sender: 'user', text: q));
      _queryController.clear();
      _isGenerating = true;
    });
    _scrollToBottom();

    // 呼叫端側 RAG 全鏈路協同編排服務
    final ragPack = await RagOrchestratorService.instance.processQuestion(q);
    if (!mounted) return;

    // 同步更新檢索遙測數據
    modeManager.updateRetrievalResult(ragPack.retrievalResult);

    // 建立助手訊息泡泡，準備即時串流打字
    final assistantMsg = ChatMessage(
      sender: 'assistant',
      text: '',
      retrievalResult: ragPack.retrievalResult,
      isStreaming: true,
    );

    setState(() {
      _messages.add(assistantMsg);
    });
    _scrollToBottom();

    // 接收端側 SLM 即時 Token 串流
    try {
      await for (final token in ragPack.tokenStream) {
        if (!mounted) break;
        setState(() {
          assistantMsg.text += token;
        });
        _scrollToBottom();
      }
    } finally {
      if (mounted) {
        setState(() {
          assistantMsg.isStreaming = false;
          assistantMsg.text = TextSanitizer.sanitizeCompleteEndings(assistantMsg.text);
          _isGenerating = false;
        });
        _scrollToBottom();

        // 更新最新推論遙測數據至專家 HUD
        final tele = LocalLlmService.instance.latestTelemetry;
        if (tele != null) {
          modeManager.updateInferenceTelemetry(tele);
        }
      }
    }
  }

  @override
  void dispose() {
    _queryController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final modeManager = context.watch<AppModeManager>();
    final isResearcher = modeManager.isResearcherMode;

    return Scaffold(
      appBar: const FarmerAppBar(),
      body: Column(
        children: [
          // 專家模式 HUD 遙測數據面板 (僅在 Researcher 模式顯示)
          if (isResearcher) const TelemetryHudPanel(),

          // 果農端迎賓離線狀態條 (動態展示模型與切片狀態)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            color: const Color(0xFFE8F5E9),
            child: Row(
              children: [
                const Icon(Icons.shield_rounded, size: 16, color: Color(0xFF2E7D32)),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    modeManager.modelStatus,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: Colors.green.shade900,
                    ),
                    overflow: TextOverflow.ellipsis,
                    maxLines: 1,
                  ),
                ),
              ],
            ),
          ),

          // 快速病害點選輪播 (預留給未來 YOLO 辨識結果串接)
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 4),
            child: Row(
              children: [
                const Expanded(
                  child: Text(
                    '常見病徵快速診斷 (YOLO模擬接口)',
                    style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold, color: Colors.black87),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  '點擊帶入',
                  style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
                ),
              ],
            ),
          ),
          SizedBox(
            height: 88,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 10),
              itemCount: _quickDiseases.length,
              itemBuilder: (context, index) {
                final d = _quickDiseases[index];
                final diseaseName = d['name'] ?? '';
                final symptom = d['symptom'] ?? '';
                final icon = d['icon'] ?? '🌿';

                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: () {
                      _handleAsk('茂谷柑出現' + diseaseName + '特徵（' + symptom + '），請問推薦施藥防治方案？');
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: Colors.grey.shade200),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.04),
                            blurRadius: 4,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(icon, style: const TextStyle(fontSize: 15)),
                              const SizedBox(width: 5),
                              Text(
                                diseaseName,
                                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                              ),
                            ],
                          ),
                          const SizedBox(height: 3),
                          Text(
                            symptom,
                            style: TextStyle(fontSize: 10.5, color: Colors.grey.shade600),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),

          const Divider(height: 12, thickness: 0.8),

          // 核心問答對話區域
          Expanded(
            child: ListView.builder(
              controller: _scrollController,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              itemCount: _messages.length,
              itemBuilder: (context, index) {
                final msg = _messages[index];
                final isUser = msg.sender == 'user';

                return Align(
                  alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
                  child: Container(
                    margin: const EdgeInsets.symmetric(vertical: 6),
                    constraints: BoxConstraints(
                      maxWidth: MediaQuery.of(context).size.width * 0.86,
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    decoration: BoxDecoration(
                      color: isUser ? const Color(0xFF2E7D32) : Colors.white,
                      borderRadius: BorderRadius.only(
                        topLeft: const Radius.circular(16),
                        topRight: const Radius.circular(16),
                        bottomLeft: isUser ? const Radius.circular(16) : const Radius.circular(4),
                        bottomRight: isUser ? const Radius.circular(4) : const Radius.circular(16),
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.05),
                          blurRadius: 6,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (isUser)
                          Text(
                            msg.text,
                            style: const TextStyle(
                              fontSize: 14.5,
                              height: 1.45,
                              color: Colors.white,
                            ),
                          )
                        else if (msg.text.isEmpty && msg.isStreaming)
                          const Text(
                            '正在思考與生成診斷中...',
                            style: TextStyle(
                              fontSize: 14,
                              height: 1.45,
                              color: Colors.grey,
                            ),
                          )
                        else
                          MarkdownBody(
                            data: msg.text,
                            selectable: true,
                            styleSheet: MarkdownStyleSheet.fromTheme(Theme.of(context)).copyWith(
                              p: const TextStyle(
                                fontSize: 14.5,
                                height: 1.55,
                                color: Color(0xFF1E293B),
                              ),
                              strong: const TextStyle(
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF0F172A),
                              ),
                              listBullet: const TextStyle(
                                color: Color(0xFF2E7D32),
                                fontWeight: FontWeight.bold,
                                fontSize: 14,
                              ),
                              h1: const TextStyle(
                                fontSize: 16.5,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF0F172A),
                              ),
                              h2: const TextStyle(
                                fontSize: 15.5,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF1E293B),
                              ),
                              h3: const TextStyle(
                                fontSize: 14.5,
                                fontWeight: FontWeight.w600,
                                color: Color(0xFF1E293B),
                              ),
                              blockSpacing: 6,
                            ),
                          ),

                        // 若包含檢索切片依據，顯示切片證明卡片
                        if (msg.retrievalResult != null && msg.retrievalResult!.hasSlices) ...[
                          const SizedBox(height: 10),
                          _buildSliceProofCard(msg.retrievalResult!),
                        ],
                      ],
                    ),
                  ),
                );
              },
            ),
          ),

          if (_isGenerating)
            Container(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  SizedBox(
                    width: 13,
                    height: 13,
                    child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFF2E7D32)),
                  ),
                  SizedBox(width: 8),
                  Text('端側 SLM 逐字推論生成中...', style: TextStyle(fontSize: 11.5, color: Colors.grey)),
                ],
              ),
            ),

          // 底部果農提問欄位與相機模擬按鈕
          Container(
            padding: const EdgeInsets.fromLTRB(10, 8, 10, 14),
            decoration: BoxDecoration(
              color: Colors.white,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.05),
                  blurRadius: 8,
                  offset: const Offset(0, -2),
                ),
              ],
            ),
            child: SafeArea(
              top: false,
              child: Row(
                children: [
                  IconButton(
                    tooltip: '拍照辨識 (YOLO 接口)',
                    icon: const Icon(Icons.camera_alt_rounded, color: Color(0xFF2E7D32), size: 24),
                    onPressed: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('📸 [相機/YOLO接口預留] 未來點擊可拍照或上傳葉片進行病蟲害實體辨識'),
                          duration: Duration(seconds: 2),
                        ),
                      );
                    },
                  ),
                  Expanded(
                    child: TextField(
                      controller: _queryController,
                      style: const TextStyle(fontSize: 14),
                      decoration: InputDecoration(
                        hintText: '描述病徵 (例如: 葉片出現黃光暈...)',
                        hintStyle: TextStyle(fontSize: 12.5, color: Colors.grey.shade400),
                        isDense: true,
                        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                        filled: true,
                        fillColor: const Color(0xFFF1F5F0),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(22),
                          borderSide: BorderSide.none,
                        ),
                      ),
                      onSubmitted: _handleAsk,
                    ),
                  ),
                  const SizedBox(width: 6),
                  CircleAvatar(
                    backgroundColor: const Color(0xFF2E7D32),
                    radius: 20,
                    child: IconButton(
                      icon: const Icon(Icons.send_rounded, color: Colors.white, size: 18),
                      onPressed: () => _handleAsk(_queryController.text),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// 建立切片依據展開卡片
  Widget _buildSliceProofCard(RetrievalResult result) {
    return Container(
      padding: const EdgeInsets.all(9),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAF7),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.green.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.verified_rounded, size: 14, color: Color(0xFF2E7D32)),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  '檢索依據：${result.slices.length} 筆原子切片 (${result.latencyMs.toStringAsFixed(1)}ms)',
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF2E7D32),
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          for (int i = 0; i < result.slices.length; i++) ...[
            _buildSliceItem(result.slices[i], result.scores.length > i ? result.scores[i] : 0.0),
            if (i < result.slices.length - 1) const Divider(height: 8, thickness: 0.5),
          ],
        ],
      ),
    );
  }

  Widget _buildSliceItem(KnowledgeSlice slice, double score) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                '• ${slice.crop} ${slice.diseaseName}',
                style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: Colors.black87),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
              decoration: BoxDecoration(
                color: Colors.green.shade50,
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: Colors.green.shade300),
              ),
              child: Text(
                '匹配 ${(score * 100).toStringAsFixed(0)}%',
                style: TextStyle(fontSize: 9.5, color: Colors.green.shade800, fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
        const SizedBox(height: 2),
        Text(
          '藥劑/措施: ${slice.preventionAndTreatment}',
          style: TextStyle(fontSize: 10, color: Colors.grey.shade700),
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
      ],
    );
  }
}
