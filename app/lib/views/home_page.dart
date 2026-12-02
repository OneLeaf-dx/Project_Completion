import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../app_settings.dart';
import '../dev_mode.dart';
import 'dev_params_page.dart';
import 'history_page.dart';
import 'result_page.dart';
import 'settings_page.dart';

// ==========================================
// 1. 首頁 (Home Page)
// ==========================================
class HomePage extends ConsumerWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = Theme.of(context).colorScheme;
    return Scaffold(
      // 畫面中央已有歡迎標題，頂列只留設定按鈕；開發者模式多一個參數調整的捷徑，
      // 不用每次都從「設定 → 開發者選項」進去（組員回饋）
      appBar: AppBar(
        actions: [
          if (ref.watch(developerModeProvider))
            IconButton(
              icon: const Icon(Icons.tune),
              tooltip: '參數調整',
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const DevParamsPage()),
              ),
            ),
          IconButton(
            icon: const Icon(Icons.settings),
            tooltip: '設定',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const SettingsPage()),
              );
            },
          ),
        ],
      ),
      body: ContentWidth(
        maxWidth: 480, // 按鈕在平板上不拉成整個畫面寬
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // App 圖示的柑橘放在同色的深綠圓角底上，淺色與深色模式看起來都和桌面圖示一致（0.12.0）
              Center(
                child: Container(
                  width: 112,
                  height: 112,
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: brandGreen,
                    borderRadius: BorderRadius.circular(28),
                  ),
                  child: Image.asset('assets/icon/home_mark.png', semanticLabel: 'OneLeaf 標誌'),
                ),
              ),
              const SizedBox(height: 20),
              const Text(
                'OneLeaf 一葉知病',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 10),
              Text(
                '結合本地端 TFLite 影像辨識與 RAG AI 防治建議',
                textAlign: TextAlign.center,
                style: TextStyle(color: colors.onSurfaceVariant),
              ),
              const SizedBox(height: 50),
              FilledButton.icon(
                icon: const Icon(Icons.camera_alt),
                label: const Text('拍攝葉片照片'),
                style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
                onPressed: () => _pickImage(context, ImageSource.camera),
              ),
              const SizedBox(height: 16),
              OutlinedButton.icon(
                icon: const Icon(Icons.photo_library),
                label: const Text('從相簿選擇圖片'),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
                onPressed: () => _pickImage(context, ImageSource.gallery),
              ),
              const SizedBox(height: 16),
              TextButton.icon(
                icon: const Icon(Icons.history),
                label: const Text('歷史紀錄'),
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const HistoryPage()),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _pickImage(BuildContext context, ImageSource source) async {
    final picker = ImagePicker();
    final XFile? image = await picker.pickImage(source: source);

    if (image != null && context.mounted) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => InferenceResultPage(imagePath: image.path),
        ),
      );
    }
  }
}
