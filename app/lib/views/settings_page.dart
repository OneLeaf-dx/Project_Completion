import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../app_settings.dart';
import '../detection/engine.dart';
import '../dev_mode.dart';
import '../llm_engine.dart';
import '../llm_models.dart';
import 'dev_params_page.dart';
import 'widgets/common.dart';

class SettingsPage extends ConsumerStatefulWidget {
  const SettingsPage({super.key});

  @override
  ConsumerState<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends ConsumerState<SettingsPage> {
  final _tapCounter = UnlockTapCounter();

  static const List<String> _engineStages = [
    'detector load',
    'detector warm-up',
    'llm init',
    'llm prefix warm-up',
  ];

  void _onVersionTap() {
    final messenger = ScaffoldMessenger.of(context)..hideCurrentSnackBar();
    if (ref.read(developerModeProvider)) {
      messenger.showSnackBar(const SnackBar(content: Text('開發者模式已開啟')));
      return;
    }
    final remaining = _tapCounter.tap();
    if (remaining == 0) {
      ref.read(developerModeProvider.notifier).set(true);
      messenger.showSnackBar(const SnackBar(content: Text('已開啟開發者模式')));
    } else if (remaining <= 4) {
      messenger.showSnackBar(
        SnackBar(
          content: Text('再點 $remaining 次即可開啟開發者模式'),
          duration: const Duration(milliseconds: 800),
        ),
      );
    }
  }

  List<String> _engineLines() => [
        '【引擎】偵測 ${DetectionEngine.status.value}｜LLM ${LlmEngine.status.value}',
        if (LlmEngine.detail.value case final detail?) 'llama.cpp：$detail',
        for (final stage in _engineStages) formatStage(perfRecords.value, stage),
      ];

  Future<void> _copyReport() async {
    final text = [...await reportHeader(), ..._engineLines()].join('\n');
    if (!mounted) return;
    await copyWithSnackBar(context, text, '已複製手機與引擎資訊');
  }

  @override
  Widget build(BuildContext context) {
    final developerMode = ref.watch(developerModeProvider);
    final params = ref.watch(effectiveParamsProvider);
    final changes = ref.watch(devParamsProvider).changesFromDefault();

    return Scaffold(
      appBar: AppBar(title: const Text('設定')),
      body: ContentWidth(
        child: ListView(
          children: [
            const _SectionHeader('外觀'),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
              // 360 dp 的手機一段只有約 109 dp，放圖示或選中時的勾勾，「跟隨系統」就會擠成兩行；
              // 選中的那段已有底色區分。系統字體放大時讓文字換行，不用 FittedBox 縮小，免得抵銷使用者調大的字體
              child: SegmentedButton<ThemeMode>(
                showSelectedIcon: false,
                segments: const [
                  ButtonSegment(value: ThemeMode.system, label: Text('跟隨系統')),
                  ButtonSegment(value: ThemeMode.light, label: Text('淺色')),
                  ButtonSegment(value: ThemeMode.dark, label: Text('深色')),
                ],
                selected: {ref.watch(themeModeProvider)},
                onSelectionChanged: (selection) =>
                    ref.read(themeModeProvider.notifier).set(selection.first),
              ),
            ),
            const Divider(),
            const _SectionHeader('關於'),
            FutureBuilder<DeviceInfo>(
              future: DeviceInfo.instance,
              builder: (context, snapshot) => ListTile(
                leading: const Icon(Icons.info_outline),
                title: const Text('版本'),
                subtitle: Text(snapshot.data?.appVersion ?? '讀取中…'),
                onTap: _onVersionTap,
              ),
            ),
            ListTile(
              leading: const Icon(Icons.center_focus_strong),
              title: const Text('偵測模型'),
              subtitle: Text(params.detectorModel.fileName),
            ),
            const Divider(),
            const _SectionHeader('語言模型'),
            const _ModelSection(),
            if (developerMode) ...[
              const Divider(),
              const _SectionHeader('開發者選項'),
              SwitchListTile(
                secondary: const Icon(Icons.developer_mode),
                title: const Text('開發者模式'),
                subtitle: const Text('在辨識結果頁顯示各階段耗時、全部偵測框與 LLM 速度；關閉後參數一律恢復預設'),
                value: true,
                onChanged: (value) =>
                    ref.read(developerModeProvider.notifier).set(value),
              ),
              ListTile(
                leading: const Icon(Icons.tune),
                title: const Text('參數調整'),
                subtitle: Text(
                  changes.isEmpty ? '全部為預設值' : '已調整：${changes.join('、')}',
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const DevParamsPage()),
                ),
              ),
              FutureBuilder<DeviceInfo>(
                future: DeviceInfo.instance,
                builder: (context, snapshot) => ListTile(
                  leading: const Icon(Icons.phone_android),
                  title: const Text('手機'),
                  subtitle: Text(snapshot.data?.lines.join('\n') ?? '讀取中…'),
                ),
              ),
              // 引擎在 App 啟動後才載入（切換偵測模型時也會重新載入），停在這頁時要跟著更新
              ListenableBuilder(
                listenable: Listenable.merge(
                  [perfRecords, DetectionEngine.status, LlmEngine.status, LlmEngine.detail],
                ),
                builder: (context, _) => ListTile(
                  leading: const Icon(Icons.memory),
                  title: const Text('引擎'),
                  subtitle: Text(_engineLines().join('\n')),
                ),
              ),
              ListTile(
                leading: const Icon(Icons.copy),
                title: const Text('複製手機與引擎資訊'),
                onTap: _copyReport,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader(this.title);

  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
      child: Text(
        title,
        style: TextStyle(
          color: Theme.of(context).colorScheme.primary,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}

// 不含模型的 APK：語言模型（約 400–530 MB）第一次使用前要從手機的 Download 匯入。
// 內含模型的 APK：預設模型第一次啟動時自動複製（BundledModel），這裡顯示進度，其他模型仍可匯入。
// 一般使用者只看得到目前使用的模型；開發者模式列出全部，方便切換比較
class _ModelSection extends ConsumerStatefulWidget {
  const _ModelSection();

  @override
  ConsumerState<_ModelSection> createState() => _ModelSectionState();
}

class _ModelSectionState extends ConsumerState<_ModelSection> {
  bool _importing = false;
  double? _progress; // 選好檔案、開始複製後才有進度

  Future<void> _import() async {
    setState(() {
      _importing = true;
      _progress = null;
    });
    final messenger = ScaffoldMessenger.of(context);
    String? message;
    try {
      final model = await ModelImporter.pickAndImport(
        onProgress: (p) {
          if (mounted) setState(() => _progress = p);
        },
      );
      if (model != null) {
        message = '已匯入 ${model.label}';
        ref.invalidate(installedModelsProvider);
        // 使用中的模型之前載入失敗（還沒匯入），現在重新載入，下一張照片不用等
        final params = ref.read(effectiveParamsProvider);
        if (model == params.llmModel) LlmEngine.warmUp(params.llmRuntime, model);
      }
    } on ModelImportException catch (e) {
      message = e.message;
    } finally {
      if (mounted) {
        setState(() {
          _importing = false;
          _progress = null;
        });
      }
    }
    if (message != null) {
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final installed = ref.watch(installedModelsProvider).value;
    final current = ref.watch(effectiveParamsProvider).llmModel;
    final models = ref.watch(developerModeProvider) ? LlmModel.values : [current];
    final progress = _progress;

    return Column(
      children: [
        for (final model in models)
          // 內含的模型只會在載入使用中的模型時複製，所以進度屬於「使用中」的那一個
          ValueListenableBuilder(
            valueListenable: BundledModel.progress,
            builder: (context, extracting, _) {
              final ready = installed?.contains(model) ?? false;
              final copying = !ready && model == current && extracting != null;
              return ListTile(
                leading: Icon(
                  ready
                      ? Icons.check_circle
                      : copying
                      ? Icons.downloading
                      : Icons.error_outline,
                  color: ready || copying ? colors.primary : colors.error,
                ),
                title: Text('${model.label}${model == current ? '（使用中）' : ''}'),
                subtitle: Text(
                  '${model.fileName}｜${model.sizeLabel}｜'
                  '${installed == null
                      ? '檢查中…'
                      : ready
                      ? '已匯入'
                      : copying
                      ? '內建模型複製中 ${(extracting * 100).round()}%'
                      : '尚未匯入'}',
                ),
              );
            },
          ),
        ListTile(
          leading: const Icon(Icons.file_open_outlined),
          title: const Text('匯入模型檔'),
          subtitle: _importing
              ? Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      LinearProgressIndicator(value: progress),
                      const SizedBox(height: 4),
                      Text(
                        progress == null
                            ? '請選擇 .gguf 檔…'
                            : '複製並檢查中 ${(progress * 100).round()}%',
                      ),
                    ],
                  ),
                )
              : const Text('先把 .gguf 檔放到手機的 Download，再從這裡選擇；匯入後即可刪除 Download 裡的原檔'),
          enabled: !_importing,
          onTap: _import,
        ),
      ],
    );
  }
}
