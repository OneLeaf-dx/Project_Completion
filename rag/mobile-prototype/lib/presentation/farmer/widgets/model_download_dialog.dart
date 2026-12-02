import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../core/services/model_provisioning_service.dart';

/// 組員專屬離線模型裝載導引對話框 (模式 A: 瀏覽器組員授權下載 + 自動自 Download 匯入)
class ModelDownloadDialog extends StatefulWidget {
  final VoidCallback onReady;

  const ModelDownloadDialog({super.key, required this.onReady});

  @override
  State<ModelDownloadDialog> createState() => _ModelDownloadDialogState();
}

class _ModelDownloadDialogState extends State<ModelDownloadDialog> {
  bool _isProcessing = false;
  String _statusText = '請依循步驟 1 與步驟 2 完成離線模型裝載';
  double _progress = 0.0;
  String? _errorMessage;
  StreamSubscription<ModelProvisionProgress>? _sub;

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  /// 步驟 1: 喚起手機外部瀏覽器前往 Google Drive 下載
  Future<void> _openBrowserDownload() async {
    setState(() {
      _errorMessage = null;
      _statusText = '已喚起瀏覽器，請在 Google 雲端點擊「下載」...';
    });
    final opened = await ModelProvisioningService.instance.openGoogleDriveInBrowser();
    if (!opened && mounted) {
      setState(() {
        _errorMessage = '無法自動開啟瀏覽器，請點擊「複製連結」貼至手機 Chrome 開啟。';
      });
    }
  }

  /// 步驟 2: 一鍵從手機 Download 資料夾掃描並自動移入沙盒
  void _startImportFromDownloads() {
    setState(() {
      _isProcessing = true;
      _errorMessage = null;
      _statusText = '正在掃描手機下載資料夾...';
      _progress = 0.0;
    });

    _sub = ModelProvisioningService.instance.importFromDownloadsStream().listen(
      (p) {
        if (!mounted) return;
        setState(() {
          _progress = p.progress;
          _statusText = p.statusText;
          if (p.errorMessage != null) {
            _errorMessage = p.errorMessage;
            _isProcessing = false;
          }
          if (p.isCompleted) {
            _isProcessing = false;
          }
        });

        if (p.isCompleted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              backgroundColor: Color(0xFF2E7D32),
              content: Text('🎉 離線專家模型裝載完成！正在啟動...'),
              duration: Duration(seconds: 2),
            ),
          );
          Future.delayed(const Duration(milliseconds: 600), () {
            if (mounted) {
              Navigator.of(context).pop();
              widget.onReady();
            }
          });
        }
      },
      onError: (err) {
        if (!mounted) return;
        setState(() {
          _isProcessing = false;
          _errorMessage = '匯入失敗: $err';
          _statusText = '請確認檔案已完全下載，或使用 ADB 手動傳入。';
        });
      },
    );
  }

  /// 備用: 重新檢查本機沙盒目錄
  Future<void> _checkLocalAgain() async {
    setState(() {
      _errorMessage = null;
      _statusText = '正在檢測沙盒目錄中的模型檔案...';
    });
    final ready = await ModelProvisioningService.instance.isModelReady();
    if (!mounted) return;
    if (ready) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          backgroundColor: Color(0xFF2E7D32),
          content: Text('✅ 偵測到有效模型檔案！'),
          duration: Duration(seconds: 1),
        ),
      );
      Navigator.of(context).pop();
      widget.onReady();
    } else {
      setState(() {
        _errorMessage = '沙盒中未檢測到有效模型 (需 ≥ 350MB)。請確認已點擊「步驟 2」進行匯入。';
      });
    }
  }

  void _copyShareLink() {
    Clipboard.setData(const ClipboardData(text: ModelProvisioningService.googleDriveShareUrl));
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('已複製 Google 雲端下載連結至剪貼簿！'),
        duration: Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_isProcessing,
      child: Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.all(22.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 標題區
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: const Color(0xFF2E7D32).withOpacity(0.12),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.shield_outlined,
                        color: Color(0xFF2E7D32),
                        size: 26,
                      ),
                    ),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '組員專屬：裝載離線專家大腦',
                            style: TextStyle(
                              fontSize: 16.5,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF1E293B),
                            ),
                          ),
                          SizedBox(height: 2),
                          Text(
                            'Citrus SLM v5 (Qwen2.5-0.5B · 379MB)',
                            style: TextStyle(fontSize: 11.5, color: Color(0xFF64748B)),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // 權限說明卡片
                Container(
                  padding: const EdgeInsets.all(13),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.lock_rounded, size: 15, color: Color(0xFF2E7D32)),
                          const SizedBox(width: 6),
                          const Expanded(
                            child: Text(
                              '內部授權模式 (Google Drive 存取限制)',
                              style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold, color: Color(0xFF1E293B)),
                            ),
                          ),
                          InkWell(
                            onTap: _copyShareLink,
                            child: const Padding(
                              padding: EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                              child: Row(
                                children: [
                                  Icon(Icons.copy_rounded, size: 13, color: Color(0xFF2E7D32)),
                                  SizedBox(width: 3),
                                  Text('複製連結', style: TextStyle(fontSize: 11, color: Color(0xFF2E7D32))),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        '本模型目前僅開放已授權之組員 Google 帳號存取。請依以下兩步驟完成初次部署：',
                        style: TextStyle(fontSize: 12, height: 1.45, color: Color(0xFF475569)),
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        '• 步驟 1：點擊「開啟雲端」以手機瀏覽器登入組員帳號下載 (379MB)。\n• 步驟 2：下載完畢切回本頁，點擊「從下載資料夾自動匯入」。',
                        style: TextStyle(fontSize: 11.5, height: 1.5, color: Color(0xFF334155), fontWeight: FontWeight.w500),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // 進度條 (複製中或掃描中)
                if (_isProcessing) ...[
                  LinearProgressIndicator(
                    value: _progress > 0 ? _progress : null,
                    backgroundColor: Colors.grey.shade200,
                    color: const Color(0xFF2E7D32),
                    minHeight: 7,
                    borderRadius: BorderRadius.circular(4),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          _statusText,
                          style: const TextStyle(fontSize: 11.5, color: Color(0xFF2E7D32), fontWeight: FontWeight.w600),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (_progress > 0)
                        Text(
                          '${(_progress * 100).toStringAsFixed(0)}%',
                          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF2E7D32)),
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                ] else if (_errorMessage != null) ...[
                  Container(
                    padding: const EdgeInsets.all(9),
                    decoration: BoxDecoration(
                      color: Colors.red.shade50,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.red.shade200),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(Icons.error_outline_rounded, color: Colors.red, size: 16),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            _errorMessage!,
                            style: const TextStyle(fontSize: 11.5, color: Colors.red, fontWeight: FontWeight.w500),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                ],

                // 核心操作按鈕群
                Row(
                  children: [
                    // 步驟 1 按鈕
                    Expanded(
                      flex: 5,
                      child: OutlinedButton.icon(
                        onPressed: _isProcessing ? null : _openBrowserDownload,
                        icon: const Icon(Icons.open_in_browser_rounded, size: 16),
                        label: const Text('1. 開啟雲端', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 13),
                          side: const BorderSide(color: Color(0xFF2E7D32)),
                          foregroundColor: const Color(0xFF2E7D32),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    // 步驟 2 按鈕
                    Expanded(
                      flex: 7,
                      child: ElevatedButton.icon(
                        onPressed: _isProcessing ? null : _startImportFromDownloads,
                        icon: const Icon(Icons.folder_copy_rounded, size: 16),
                        label: const Text('2. 從 Download 匯入', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF2E7D32),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 13),
                          elevation: 0,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),

                // 底部重新掃描文字按鈕
                Center(
                  child: TextButton.icon(
                    onPressed: _isProcessing ? null : _checkLocalAgain,
                    icon: const Icon(Icons.refresh_rounded, size: 14, color: Color(0xFF64748B)),
                    label: const Text(
                      '已透過 USB/檔案管理員手動放入？點此重新檢測',
                      style: TextStyle(fontSize: 11, color: Color(0xFF64748B)),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
