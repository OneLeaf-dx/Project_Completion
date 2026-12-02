import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../app_settings.dart';
import '../chat.dart';
import '../detection/engine.dart';
import '../llm_engine.dart';
import '../llm_models.dart';

// 開發者模式的參數調整：偵測模型與門檻、LLM 引擎與模型、生成參數、匯出選項。
// 改動立即生效（下一張照片、下一次提問），並寫入 settings.json
class DevParamsPage extends ConsumerWidget {
  const DevParamsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final params = ref.watch(devParamsProvider);
    final notifier = ref.read(devParamsProvider.notifier);
    final llm = params.llm;
    final installed = ref.watch(installedModelsProvider).value;

    // 先在背景換好，下一次提問不用等模型載入（模型沒匯入時只會在狀態列顯示原因）
    void setLlmEngine({LlmRuntime? runtime, LlmModel? model}) {
      final next = params.copyWith(llmRuntime: runtime, llmModel: model);
      notifier.set(next);
      LlmEngine.warmUp(next.llmRuntime, next.llmModel);
    }

    void setLlm(LlmParams value, {bool persist = true}) =>
        notifier.set(params.copyWith(llm: value), persist: persist);

    return Scaffold(
      appBar: AppBar(
        title: const Text('參數調整'),
        actions: [
          ValueListenableBuilder(
            valueListenable: LlmEngine.switching,
            builder: (context, switching, _) => TextButton(
              onPressed: switching ||
                      params.changesFromDefault().isEmpty &&
                          params.exportPhoto == const DevParams().exportPhoto
                  ? null
                  : () {
                      notifier.reset();
                      const defaults = DevParams();
                      DetectionEngine.forModel(defaults.detectorModel).ignore();
                      LlmEngine.warmUp(defaults.llmRuntime, defaults.llmModel);
                    },
              child: const Text('恢復預設'),
            ),
          ),
        ],
      ),
      body: ContentWidth(
        child: ListView(
          children: [
            const _Header('偵測模型'),
            for (final model in DetectorModel.values)
              ListTile(
                leading: Icon(
                  model == params.detectorModel
                      ? Icons.radio_button_checked
                      : Icons.radio_button_unchecked,
                ),
                title: Text('${model.label}${model == const DevParams().detectorModel ? '（預設）' : ''}'),
                subtitle: Text('mAP50 ${model.mAP50}｜${model.size}｜${model.note}'),
                onTap: () {
                  notifier.set(params.copyWith(detectorModel: model));
                  // 先在背景換好，下一張照片不用等模型載入
                  DetectionEngine.forModel(model).ignore();
                },
              ),
            ValueListenableBuilder(
              valueListenable: DetectionEngine.status,
              builder: (context, status, _) => ListTile(
                dense: true,
                leading: const Icon(Icons.memory),
                title: Text('偵測引擎：$status'),
              ),
            ),
            _SliderTile(
              title: '信心門檻',
              value: params.scoreThreshold,
              defaultValue: DevParams.defaultScoreThreshold,
              min: 0.05,
              max: 0.9,
              divisions: 17,
              format: (v) => v.toStringAsFixed(2),
              note: '低於門檻的框不顯示；最高信心度的框決定送給 LLM 的病名',
              onChanged: (v, persist) =>
                  notifier.set(params.copyWith(scoreThreshold: v), persist: persist),
            ),
            const Divider(),
            const _Header('語言模型'),
            // 換引擎或模型的流程結束前不接受新的選擇；fllama 載入不支援的模型會讓 App 閃退，直接停用
            ValueListenableBuilder(
              valueListenable: LlmEngine.switching,
              builder: (context, switching, _) => Column(
                children: [
                  for (final runtime in LlmRuntime.values)
                    ListTile(
                      enabled: !switching &&
                          (runtime.resolved != LlmRuntime.fllama || params.llmModel.fllamaCompatible),
                      leading: Icon(
                        runtime == params.llmRuntime
                            ? Icons.radio_button_checked
                            : Icons.radio_button_unchecked,
                      ),
                      title: Text(
                        runtime == LlmRuntime.auto
                            ? '自動（預設）：${runtime.resolved.label}'
                            : runtime.label,
                      ),
                      subtitle: Text(runtime.note),
                      onTap: () => setLlmEngine(runtime: runtime),
                    ),
                  for (final model in LlmModel.values)
                    ListTile(
                      enabled: !switching &&
                          (params.llmRuntime.resolved != LlmRuntime.fllama || model.fllamaCompatible),
                      leading: Icon(
                        model == params.llmModel
                            ? Icons.radio_button_checked
                            : Icons.radio_button_unchecked,
                      ),
                      title: Text('${model.label}${model == const DevParams().llmModel ? '（預設）' : ''}'),
                      subtitle: Text(
                        '${model.fileName}｜${model.sizeLabel}｜'
                        '${installed == null ? '檢查中…' : installed.contains(model) ? '已匯入' : '尚未匯入（到設定頁匯入）'}'
                        '${model.fllamaCompatible ? '' : '｜fllama 不支援'}',
                      ),
                      onTap: () => setLlmEngine(model: model),
                    ),
                  ValueListenableBuilder(
                    valueListenable: LlmEngine.status,
                    builder: (context, status, _) => ListTile(
                      dense: true,
                      leading: const Icon(Icons.memory),
                      title: Text('語言模型引擎：$status'),
                      subtitle: switching ? const LinearProgressIndicator() : null,
                    ),
                  ),
                ],
              ),
            ),
            _SliderTile(
              title: '溫度',
              value: llm.temperature,
              defaultValue: const LlmParams().temperature,
              min: 0,
              max: 1,
              divisions: 20,
              format: (v) => v.toStringAsFixed(2),
              note: '越低越保守、越固定；越高越多變化',
              onChanged: (v, persist) =>
                  setLlm(llm.copyWith(temperature: v), persist: persist),
            ),
            _SliderTile(
              title: '重複懲罰',
              value: llm.repeatPenalty,
              defaultValue: const LlmParams().repeatPenalty,
              min: 1,
              max: 1.3,
              divisions: 30,
              format: (v) => v.toStringAsFixed(2),
              note: '太高會避開問題裡出現過的字，把病名寫錯（0.4 的 1.18 就是如此）',
              onChanged: (v, persist) =>
                  setLlm(llm.copyWith(repeatPenalty: v), persist: persist),
            ),
            _SliderTile(
              title: '懲罰範圍（token）',
              value: llm.penaltyLastN.toDouble(),
              defaultValue: const LlmParams().penaltyLastN.toDouble(),
              min: 0,
              max: 256,
              divisions: 16,
              format: (v) => v.round().toString(),
              note: '重複懲罰只看最近幾個 token',
              onChanged: (v, persist) =>
                  setLlm(llm.copyWith(penaltyLastN: v.round()), persist: persist),
            ),
            _SliderTile(
              title: '回答上限（token）',
              value: llm.maxAnswerTokens.toDouble(),
              defaultValue: const LlmParams().maxAnswerTokens.toDouble(),
              min: 100,
              max: 600,
              divisions: 10,
              format: (v) => v.round().toString(),
              note: 'llama.cpp 在天璣 8300 約 25–30 tok/s；上限越高，能帶進 prompt 的先前問答越少',
              onChanged: (v, persist) =>
                  setLlm(llm.copyWith(maxAnswerTokens: v.round()), persist: persist),
            ),
            const Divider(),
            const _Header('RAG（知識切片）'),
            SwitchListTile(
              title: const Text('送入知識切片'),
              subtitle: const Text('關閉時只少了切片，問題寫法與 system prompt 不變，用來對照 RAG 的效果；自己打的問題仍會經過領域護欄'),
              value: params.ragEnabled,
              onChanged: (v) => notifier.set(params.copyWith(ragEnabled: v)),
            ),
            if (params.ragEnabled)
              _SliderTile(
                title: '每題切片數',
                value: params.ragTopK.toDouble(),
                defaultValue: const DevParams().ragTopK.toDouble(),
                min: 1,
                max: 4,
                divisions: 3,
                format: (v) => v.round().toString(),
                note: '預設 2 筆，與 citrus-rag-mobile 評測時相同；每筆約 150 字，切片越多首字等越久',
                onChanged: (v, persist) =>
                    notifier.set(params.copyWith(ragTopK: v.round()), persist: persist),
              ),
            const Divider(),
            const _Header('追問記憶'),
            for (final memory in FollowUpMemory.values)
              ListTile(
                leading: Icon(
                  memory == params.followUpMemory ? Icons.radio_button_checked : Icons.radio_button_unchecked,
                ),
                title: Text('${memory.label}${memory == const DevParams().followUpMemory ? '（預設）' : ''}'),
                subtitle: Text(memory.note),
                onTap: () => notifier.set(params.copyWith(followUpMemory: memory)),
              ),
            const Divider(),
            const _Header('匯出'),
            SwitchListTile(
              title: const Text('附上原圖'),
              subtitle: const Text('原圖另存成獨立檔案（0.3–5 MB），result.json 本身只有十幾 KB'),
              value: params.exportPhoto,
              onChanged: (v) => notifier.set(params.copyWith(exportPhoto: v)),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header(this.title);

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

// 拖動時只更新畫面（persist: false），放開才寫入設定檔
class _SliderTile extends StatelessWidget {
  const _SliderTile({
    required this.title,
    required this.value,
    required this.defaultValue,
    required this.min,
    required this.max,
    required this.divisions,
    required this.format,
    required this.note,
    required this.onChanged,
  });

  final String title;
  final double value;
  final double defaultValue;
  final double min;
  final double max;
  final int divisions;
  final String Function(double) format;
  final String note;
  final void Function(double value, bool persist) onChanged;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final changed = format(value) != format(defaultValue);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text(title, style: const TextStyle(fontSize: 16))),
              Text(
                changed
                    ? '${format(value)}（預設 ${format(defaultValue)}）'
                    : format(value),
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: changed ? colors.error : colors.onSurface,
                ),
              ),
            ],
          ),
          Slider(
            value: value.clamp(min, max),
            min: min,
            max: max,
            divisions: divisions,
            label: format(value),
            // 滑桿的值有浮點誤差（0.05 + 4 × 0.05 ≠ 0.25），先依顯示的位數取整，
            // 否則調回預設值也會被當成「已調整」
            onChanged: (v) => onChanged(double.parse(format(v)), false),
            onChangeEnd: (v) => onChanged(double.parse(format(v)), true),
          ),
          Text(
            note,
            style: TextStyle(fontSize: 12, color: colors.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}
