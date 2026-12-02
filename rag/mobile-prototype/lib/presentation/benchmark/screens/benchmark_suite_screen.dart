import 'package:flutter/material.dart';
import '../../../core/services/benchmark_runner_service.dart';
import '../../../domain/models/benchmark_result.dart';

/// 端側 Golden Benchmark 基準評測全自動跑分螢幕
class BenchmarkSuiteScreen extends StatefulWidget {
  const BenchmarkSuiteScreen({super.key});

  @override
  State<BenchmarkSuiteScreen> createState() => _BenchmarkSuiteScreenState();
}

class _BenchmarkSuiteScreenState extends State<BenchmarkSuiteScreen> {
  String _selectedModel = 'citrus-slm-q4_k_m.gguf';
  bool _fastMode = true; // 預設 12 題快速測試
  bool _isRunning = false;
  bool _isCancelled = false;

  int _currentIndex = 0;
  int _totalQuestions = 0;
  SingleQuestionResult? _latestResult;
  BenchmarkSummary? _summary;
  String? _exportedCsvPath;

  final List<Map<String, String>> _availableModels = [
    {
      'id': 'citrus-slm-q4_k_m.gguf',
      'name': 'SFT v5 柑橘專屬微調模型',
      'desc': 'Qwen2.5-0.5B (379MB) · 經 5 輪 LoRA 微調與切片蒸餾',
    },
    {
      'id': 'qwen2.5-0.5b-instruct-q4_k_m.gguf',
      'name': 'Base 原生基準模型',
      'desc': 'Qwen2.5-0.5B (469MB) · 未經專屬微調之標準 Instruct',
    },
  ];

  Future<void> _startBenchmark() async {
    setState(() {
      _isRunning = true;
      _isCancelled = false;
      _currentIndex = 0;
      _totalQuestions = _fastMode ? 12 : 40;
      _latestResult = null;
      _summary = null;
      _exportedCsvPath = null;
    });

    try {
      final summary = await BenchmarkRunnerService.instance.runBenchmark(
        modelFileName: _selectedModel,
        fastMode: _fastMode,
        onProgress: (cur, total, latest) {
          if (mounted) {
            setState(() {
              _currentIndex = cur;
              _totalQuestions = total;
              _latestResult = latest;
            });
          }
        },
        shouldCancel: () => _isCancelled,
      );

      if (mounted) {
        setState(() {
          _summary = summary;
          _isRunning = false;
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('評測過程發生異常: $e'), backgroundColor: Colors.red),
        );
        setState(() {
          _isRunning = false;
        });
      }
    }
  }

  Future<void> _exportCsv() async {
    if (_summary == null) return;
    try {
      final path = await BenchmarkRunnerService.instance.exportToCsv(_summary!);
      setState(() {
        _exportedCsvPath = path;
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('✅ CSV 評測報告已成功匯出至:\n$path'),
            backgroundColor: const Color(0xFF2E7D32),
            duration: const Duration(seconds: 4),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('匯出失敗: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: const Text('端側 Benchmark 基準跑分', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
        backgroundColor: const Color(0xFF0F172A),
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildConfigurationCard(),
            const SizedBox(height: 14),
            if (_isRunning) _buildRunningProgressCard(),
            if (_summary != null) _buildSummaryDashboard(),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _buildConfigurationCard() {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.tune, color: Color(0xFF2E7D32), size: 20),
                SizedBox(width: 8),
                Text('評測參數配置', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              ],
            ),
            const Divider(height: 20),

            // 1. 選擇模型
            const Text('受試端側模型：', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13, color: Color(0xFF64748B))),
            const SizedBox(height: 6),
            ..._availableModels.map((m) {
              final isSelected = _selectedModel == m['id'];
              return GestureDetector(
                onTap: _isRunning ? null : () => setState(() => _selectedModel = m['id']!),
                child: Container(
                  margin: const EdgeInsets.symmetric(vertical: 4),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: isSelected ? const Color(0xFFF0FDF4) : Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: isSelected ? const Color(0xFF2E7D32) : Colors.grey.shade300,
                      width: isSelected ? 1.8 : 1.0,
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        isSelected ? Icons.radio_button_checked : Icons.radio_button_off,
                        color: isSelected ? const Color(0xFF2E7D32) : Colors.grey,
                        size: 19,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              m['name']!,
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 13.5,
                                color: isSelected ? const Color(0xFF1E293B) : Colors.grey.shade700,
                              ),
                            ),
                            Text(
                              m['desc']!,
                              style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }),

            const SizedBox(height: 12),

            // 2. 選擇題庫規模
            const Text('題庫規模：', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13, color: Color(0xFF64748B))),
            const SizedBox(height: 6),
            Row(
              children: [
                Expanded(
                  child: ChoiceChip(
                    label: const Center(child: Text('⚡ 快速 12 題 (Fast)')),
                    selected: _fastMode,
                    selectedColor: const Color(0xFFDCFCE7),
                    labelStyle: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 12.5,
                      color: _fastMode ? const Color(0xFF166534) : Colors.black87,
                    ),
                    onSelected: _isRunning ? null : (val) => setState(() => _fastMode = true),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ChoiceChip(
                    label: const Center(child: Text('🏆 完整 40 題 (Full)')),
                    selected: !_fastMode,
                    selectedColor: const Color(0xFFDCFCE7),
                    labelStyle: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 12.5,
                      color: !_fastMode ? const Color(0xFF166534) : Colors.black87,
                    ),
                    onSelected: _isRunning ? null : (val) => setState(() => _fastMode = false),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 16),

            // 3. 啟動跑分按鈕
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton.icon(
                onPressed: _isRunning
                    ? () => setState(() => _isCancelled = true)
                    : _startBenchmark,
                icon: Icon(_isRunning ? Icons.stop : Icons.play_arrow, size: 22),
                label: Text(
                  _isRunning ? '中止評測' : '啟動端側全自動評測',
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, letterSpacing: 0.5),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: _isRunning ? Colors.red.shade700 : const Color(0xFF2E7D32),
                  foregroundColor: Colors.white,
                  elevation: 1.5,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRunningProgressCard() {
    final progress = _totalQuestions > 0 ? (_currentIndex / _totalQuestions) : 0.0;

    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Expanded(
                  child: Text(
                    '端側推論進行中...',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                Text(
                  '$_currentIndex / $_totalQuestions (${(progress * 100).toStringAsFixed(0)}%)',
                  style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF2E7D32)),
                ),
              ],
            ),
            const SizedBox(height: 10),
            LinearProgressIndicator(
              value: progress,
              minHeight: 8,
              backgroundColor: Colors.grey.shade200,
              color: const Color(0xFF2E7D32),
              borderRadius: BorderRadius.circular(4),
            ),
            const SizedBox(height: 14),

            if (_latestResult != null) ...[
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.grey.shade50,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.grey.shade200),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '最新題號: ${_latestResult!.question.id} · ${_latestResult!.question.diseaseName}',
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12.5),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _latestResult!.question.question,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 11.5, color: Colors.grey.shade700),
                    ),
                    const Divider(height: 14),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        _buildMetricChip('TTFT', '${_latestResult!.ttftMs.toStringAsFixed(0)} ms'),
                        _buildMetricChip('TPS', '${_latestResult!.decodeTps.toStringAsFixed(2)} tok/s'),
                        _buildMetricChip('Tokens', '${_latestResult!.generatedTokens}'),
                        _buildMetricChip('檢索', '${_latestResult!.retrievalMs.toStringAsFixed(1)} ms'),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildSummaryDashboard() {
    final s = _summary!;

    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Row(
                  children: [
                    Icon(Icons.emoji_events, color: Colors.amber, size: 22),
                    SizedBox(width: 8),
                    Text('評測成績大盤', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                  ],
                ),
                IconButton(
                  onPressed: _exportCsv,
                  icon: const Icon(Icons.download, color: Color(0xFF2E7D32)),
                  tooltip: '匯出 CSV 報告',
                ),
              ],
            ),
            const Divider(height: 16),

            // 指標大卡
            Row(
              children: [
                Expanded(child: _buildScoreBox('忠實度', '${s.faithfulnessRate.toStringAsFixed(1)}%', Colors.green)),
                const SizedBox(width: 8),
                Expanded(child: _buildScoreBox('結論先行', '${s.conclusionFirstRate.toStringAsFixed(1)}%', Colors.blue)),
                const SizedBox(width: 8),
                Expanded(child: _buildScoreBox('護欄拒絕', '${s.refusalRate.toStringAsFixed(1)}%', Colors.orange)),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(child: _buildScoreBox('平均 TTFT', '${s.avgTtftMs.toStringAsFixed(0)} ms', Colors.purple)),
                const SizedBox(width: 8),
                Expanded(child: _buildScoreBox('平均 TPS', '${s.avgDecodeTps.toStringAsFixed(2)} tok/s', Colors.teal)),
                const SizedBox(width: 8),
                Expanded(child: _buildScoreBox('總耗時', '${s.totalExecutionSec.toStringAsFixed(1)} s', Colors.blueGrey)),
              ],
            ),

            const SizedBox(height: 16),

            // 一鍵匯出 CSV 按鈕
            SizedBox(
              width: double.infinity,
              height: 44,
              child: OutlinedButton.icon(
                onPressed: _exportCsv,
                icon: const Icon(Icons.file_download_outlined, color: Color(0xFF2E7D32)),
                label: Text(
                  _exportedCsvPath != null ? '已匯出 CSV 至 Download 資料夾' : '一鍵匯出完整評測 CSV',
                  style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF2E7D32)),
                ),
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: Color(0xFF2E7D32)),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
              ),
            ),

            const SizedBox(height: 16),
            const Text('逐題結果摘要：', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
            const SizedBox(height: 8),

            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: s.results.length,
              separatorBuilder: (_, __) => const Divider(height: 10),
              itemBuilder: (context, idx) {
                final r = s.results[idx];
                return Theme(
                  data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
                  child: ExpansionTile(
                    tilePadding: EdgeInsets.zero,
                    dense: true,
                    title: Row(
                      children: [
                        Expanded(
                          child: Text(
                            '. [] ',
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'ms · tps',
                          style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
                        ),
                      ],
                    ),
                    children: [
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: Colors.grey.shade50,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: Colors.grey.shade200),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('【問】：${r.question.question}', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                            const SizedBox(height: 4),
                            Text('【答】：${r.modelAnswer}', style: const TextStyle(fontSize: 12, color: Color(0xFF334155))),
                            const SizedBox(height: 4),
                            Text('【標答】：${r.question.groundTruth}', style: TextStyle(fontSize: 11, color: Colors.grey.shade600)),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMetricChip(String label, String value) {
    return Column(
      children: [
        Text(label, style: TextStyle(fontSize: 10, color: Colors.grey.shade500)),
        const SizedBox(height: 2),
        Text(value, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 11.5, color: Color(0xFF1E293B))),
      ],
    );
  }

  Widget _buildScoreBox(String title, String score, MaterialColor color) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(
        color: color.shade50,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.shade200),
      ),
      child: Column(
        children: [
          Text(title, style: TextStyle(fontSize: 10.5, color: color.shade800, fontWeight: FontWeight.w600)),
          const SizedBox(height: 2),
          Text(score, style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.bold, color: color.shade900)),
        ],
      ),
    );
  }
}
