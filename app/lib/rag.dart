import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;

// ==========================================
// RAG：知識切片、檢索與領域護欄
// ==========================================
// 移植自 OneLeaf-dx/citrus-rag-mobile（KnowledgeRetrievalService、EdgeGuardrailService），
// 演算法、切片格式與 prompt 格式都保持一致：該專案以此設定（取前 2 筆、SFT v5 格式）量到忠實度 84.63%，
// App 0.8 換成以同一格式微調的 citrus-slm 時，prompt 不必再改。
// 知識庫 assets/knowledge/citrus_hierarchical_kb.json（v2.2，34 筆）與出處 sources.json 都從
// OneLeaf-dx/citrus-ragas-eval 的 data/knowledge/ 原封不動複製過來，不在 App 端修改。

class KnowledgeSlice {
  const KnowledgeSlice({
    required this.id,
    required this.crop,
    required this.diseaseName,
    required this.category,
    required this.symptoms,
    required this.preventionAndTreatment,
    this.sourceIds = const [],
  });

  final String id;
  final String crop;
  final String diseaseName;
  final String category;
  final String symptoms;
  final String preventionAndTreatment;

  /// 這筆切片引用的來源（sources.json 的 id）。只在畫面上顯示，不送進 prompt
  final List<String> sourceIds;

  factory KnowledgeSlice.fromJson(Map<String, dynamic> json) => KnowledgeSlice(
        id: json['id'] as String? ?? '',
        crop: json['crop'] as String? ?? '',
        diseaseName: json['disease_name'] as String? ?? '',
        category: json['category'] as String? ?? '',
        symptoms: json['symptoms'] as String? ?? '',
        preventionAndTreatment: json['prevention_and_treatment'] as String? ?? '',
        sourceIds: [
          for (final ref in json['sources'] as List? ?? const [])
            if (ref is Map && ref['id'] is String) ref['id'] as String,
        ],
      );

  /// 送進 prompt 的切片文字，與 citrus-slm v5 微調資料相同（欄位名稱是「病徵」，不是「症狀」）
  String get formattedText => '【$crop $diseaseName】病徵:$symptoms 防治:$preventionAndTreatment';
}

/// 知識庫的出處（sources.json 的一筆）。tier A 是農藥登記，B 是政府研究推廣機關
class KnowledgeSource {
  const KnowledgeSource({
    required this.id,
    required this.tier,
    required this.publisher,
    required this.title,
    required this.url,
  });

  final String id;
  final String tier;
  final String publisher;
  final String title;
  final String url;

  factory KnowledgeSource.fromJson(String id, Map<String, dynamic> json) => KnowledgeSource(
        id: id,
        tier: json['tier'] as String? ?? '',
        publisher: json['publisher'] as String? ?? '',
        title: json['title'] as String? ?? '',
        url: json['url'] as String? ?? '',
      );

  /// 畫面上的一行：發布單位〈標題〉
  String get label => '$publisher〈$title〉';
}

class KnowledgeSources {
  KnowledgeSources(this.byId);

  factory KnowledgeSources.fromJson(String json) => KnowledgeSources({
        for (final MapEntry(:key, :value) in (jsonDecode(json) as Map<String, dynamic>).entries)
          key: KnowledgeSource.fromJson(key, value as Map<String, dynamic>),
      });

  static const String asset = 'assets/knowledge/sources.json';
  static Future<KnowledgeSources>? _instance;

  static Future<KnowledgeSources> get instance => _instance ??= rootBundle
          .loadString(asset)
          .then(KnowledgeSources.fromJson)
          .catchError((Object e, StackTrace st) {
        _instance = null;
        Error.throwWithStackTrace(e, st);
      });

  final Map<String, KnowledgeSource> byId;

  /// 這幾筆切片用到的來源：依切片順序去重，登記資料（A 級）排在最後
  List<KnowledgeSource> forSlices(List<KnowledgeSlice> slices) {
    final seen = <String>{};
    final found = [
      for (final slice in slices)
        for (final id in slice.sourceIds)
          if (byId[id] case final source? when seen.add(id)) source,
    ];
    return [...found.where((s) => s.tier != 'A'), ...found.where((s) => s.tier == 'A')];
  }
}

enum GuardrailStatus {
  allowed,
  rejectedOutOfDomain, // 問題提到其他作物或與農業無關的內容
  rejectedNonChinese, // 問題沒有任何中文（例如「1+1=?」）
  rejectedZeroHit, // 知識庫沒有相關度夠高的切片
}

class RetrievalResult {
  const RetrievalResult({
    required this.slices,
    required this.scores,
    required this.latencyMs,
    required this.status,
  });

  final List<KnowledgeSlice> slices;
  final List<double> scores;
  final double latencyMs;
  final GuardrailStatus status;

  bool get hasSlices => slices.isNotEmpty;
}

// 端側護欄：問題提到其他作物或與農業無關的關鍵字時，不檢索也不呼叫 LLM
class EdgeGuardrail {
  static const List<String> outOfDomainKeywords = [
    '芒果', '水稻', '稻熱病', '茶樹', '蘋果', '香蕉', '番茄', '草莓',
    'python', 'sql', '代碼', '天氣預報', '股票', '密碼', 'jailbreak',
  ];

  static final RegExp _chinese = RegExp(r'[一-龥]');

  /// 先擋禁用關鍵字，再擋完全沒有中文的問題。
  /// 不另外要求「農業用詞」：「剛剛說的第一點要怎麼做？」這類接續前文的追問也沒有農業用詞
  static GuardrailStatus check(String query) {
    final lower = query.toLowerCase();
    if (outOfDomainKeywords.any(lower.contains)) return GuardrailStatus.rejectedOutOfDomain;
    if (!_chinese.hasMatch(query)) return GuardrailStatus.rejectedNonChinese;
    return GuardrailStatus.allowed;
  }
}

// 辨識後自動提問與快捷卡片的主題。關鍵字取自知識庫切片標題（病名括號內）的用詞；
// 送給模型的問句見 question()，卡片上顯示的是 label
enum RagTopic {
  overview('病因與防治', ''), // 自動提問：病徵一筆、防治一筆
  symptoms('怎麼確認是這個病', '診斷病徵 特徵'),
  treatment('防治方法與用藥時機', '防治用藥 施藥 噴施 黃金期 藥劑 防護 抑制 防治時期'),
  caution('用藥要注意什麼', '用藥禁忌 安全採收期 藥害 高溫'),
  prevention('平時怎麼預防', '預防 防護 監測 防風網 阻斷 清園'),
  care('日常栽培管理', '管理 修剪 通風 抹芽 復壯 防曬'); // 沒有病徵時

  const RagTopic(this.label, this.keywords);

  final String label;
  final String keywords;

  static const List<RagTopic> diseaseChips = [symptoms, treatment, caution, prevention];
  static const List<RagTopic> healthyChips = [care, prevention];

  /// 送給模型的問句。subject 是病名加類別（RagQuestion.subject），沒有病徵時為 null。
  /// citrus-slm v5 的訓練資料都是果農口吻的完整問句（例如「潰瘍病可以噴大生粉來治療嗎？」）；
  /// 0.8 第一輪實測時，「果樹患有【潰瘍病】，我想進一步了解：用藥要注意什麼」這種樣板常讓它反問。
  /// 自動提問只問切片裡有的病徵與防治：第二輪問「這是怎麼造成的」，切片沒有原因，
  /// 模型就自己編（例如「柑橘果蠟螨」「由細菌引起的真菌性病害」）
  String question(String? subject) => switch (this) {
        overview => '我的柑橘被辨識出${subject ?? '病蟲害'}，有哪些病徵？該怎麼防治？',
        symptoms => '要怎麼確認是${subject ?? '哪一種病蟲害'}？有哪些特徵？',
        treatment => '${subject ?? '柑橘病蟲害'}該怎麼防治？什麼時候用藥最有效？',
        caution => '防治${subject ?? '柑橘病蟲害'}用藥時要注意什麼？',
        prevention => '平時要怎麼預防${subject ?? '柑橘的病蟲害'}？',
        care => '柑橘平時要怎麼做好栽培管理？',
      };
}

class RagQuestion {
  /// 問句裡的病名加上病害類別，例如「潰瘍病（細菌性病害）」。
  /// 切片文字不含分類欄位，模型看不到就會自己猜：0.7 把細菌性的潰瘍病說成真菌
  static String subject(String disease, String? classLabel) {
    final category = KnowledgeBase.classCategoryLabel[classLabel];
    return category == null ? disease : '$disease（$category）';
  }

  /// 自己打的追問：有病徵時先交代辨識結果，問題照使用者原本的寫法
  static String followUp(String query, {String? disease, String? classLabel}) =>
      disease == null ? query : '我的柑橘被辨識出${subject(disease, classLabel)}。$query';
}

class KnowledgeBase {
  KnowledgeBase(this.slices);

  /// 偵測類別 → 知識庫切片 id 前綴（知識庫沒有薊馬葉害，沿用薊馬的切片）
  static const Map<String, String> classSlicePrefix = {
    'Oily_Spot': 'greasy_spot_',
    'Canker': 'canker_',
    'Sooty_Mold': 'sooty_mold_',
    'Black_Spot': 'melanose_',
    'Scale_Insect': 'scale_',
    'Citrus_Leaf_Miner': 'leafminer_',
    'Thrips': 'thrips_',
    'Aphid': 'aphids_',
    'Thrips_Damage': 'thrips_',
  };

  /// 切片 id 前綴 → 問題裡代表這種病蟲害的字，用來判斷自己打的追問是不是在問別種病蟲害
  static const Map<String, List<String>> prefixNames = {
    'greasy_spot_': ['油斑'],
    'canker_': ['潰瘍'],
    'sooty_mold_': ['煤煙', '煤病'],
    'melanose_': ['黑點', '沙皮'],
    'scale_': ['介殼蟲'],
    'leafminer_': ['潛葉'],
    'thrips_': ['薊馬'],
    'aphids_': ['蚜蟲'],
  };

  /// 問題有沒有提到偵測到的病蟲害以外的病蟲害（薊馬葉害與薊馬共用切片，算同一種）
  static bool mentionsOtherTarget(String question, String prefix) => prefixNames.entries
      .any((e) => e.key != prefix && e.value.any(question.contains));

  /// 偵測類別 → 問句裡的病害類別（RagQuestion.subject）
  static const Map<String, String> classCategoryLabel = {
    'Oily_Spot': '真菌性病害',
    'Canker': '細菌性病害',
    'Sooty_Mold': '真菌性病害',
    'Black_Spot': '真菌性病害',
    'Scale_Insect': '害蟲',
    'Citrus_Leaf_Miner': '害蟲',
    'Thrips': '害蟲',
    'Aphid': '害蟲',
    'Thrips_Damage': '害蟲危害',
  };

  factory KnowledgeBase.fromJson(String json) => KnowledgeBase([
        for (final item in jsonDecode(json) as List)
          KnowledgeSlice.fromJson(item as Map<String, dynamic>),
      ]);

  static const String asset = 'assets/knowledge/citrus_hierarchical_kb.json';
  static Future<KnowledgeBase>? _instance;

  static Future<KnowledgeBase> get instance => _instance ??= rootBundle
          .loadString(asset)
          .then(KnowledgeBase.fromJson)
          .catchError((Object e, StackTrace st) {
        _instance = null;
        Error.throwWithStackTrace(e, st);
      });

  final List<KnowledgeSlice> slices;

  static final RegExp _nonText = RegExp(r'[^一-龥a-zA-Z0-9]');

  /// 常見的同音錯字校正（例如語音輸入把「病」打成「並」）
  static String normalizeQuery(String text) => text
      .replaceAllMapped(RegExp(r'(黑點|潰瘍|油斑|煤煙|白粉|炭疽|日燒|輪斑|青枯)並'), (m) => '${m[1]}病')
      .replaceAllMapped(RegExp(r'並(如何|怎麼|怎樣|怎辦|防治|噴藥|用藥|危害|症狀)'), (m) => '病${m[1]}')
      .replaceAll(RegExp(r'介殼(成|生)'), '介殼蟲')
      .replaceAll(RegExp(r'潛葉(成|生)'), '潛葉蛾');

  /// 2-gram 與 3-gram 字元片段
  static Set<String> extractNgrams(String text) {
    final clean = text.replaceAll(_nonText, '');
    return {
      for (int i = 0; i < clean.length - 1; i++) clean.substring(i, i + 2).toLowerCase(),
      for (int i = 0; i < clean.length - 2; i++) clean.substring(i, i + 3).toLowerCase(),
    };
  }

  /// 以 n-gram 涵蓋率排序，病名命中時加權；短問句自動降低門檻。回傳前 topK 筆
  RetrievalResult retrieve(
    String query, {
    int topK = 2,
    int? minHits,
    double minThreshold = 0.10,
  }) {
    final sw = Stopwatch()..start();
    RetrievalResult result(List<MapEntry<KnowledgeSlice, double>> top, GuardrailStatus status) =>
        RetrievalResult(
          slices: [for (final e in top) e.key],
          scores: [for (final e in top) e.value],
          latencyMs: sw.elapsedMicroseconds / 1000.0,
          status: status,
        );

    final guardrail = EdgeGuardrail.check(query);
    if (guardrail != GuardrailStatus.allowed) return result(const [], guardrail);

    final queryNgrams = extractNgrams(normalizeQuery(query));
    if (queryNgrams.isEmpty) return result(const [], GuardrailStatus.rejectedZeroHit);

    // 短問句（例如「黑點病如何防治」）降低門檻，長問句提高抗噪能力
    final effectiveMinHits = minHits ??
        (queryNgrams.length <= 12
            ? 2
            : queryNgrams.length <= 20
                ? 3
                : 4);

    final scored = <MapEntry<KnowledgeSlice, double>>[];
    for (final slice in slices) {
      final sliceText = slice.formattedText.toLowerCase();
      final diseaseClean = slice.diseaseName.replaceAll(_nonText, '').toLowerCase();
      final hitCount = queryNgrams.where(sliceText.contains).length;
      final coverage = hitCount / queryNgrams.length;
      // 命中病名的片段越多，加權越高
      final boost = 1.0 + 0.35 * queryNgrams.where(diseaseClean.contains).length;
      if (hitCount >= effectiveMinHits && coverage >= minThreshold) {
        scored.add(MapEntry(slice, coverage * boost));
      }
    }
    scored.sort((a, b) => b.value.compareTo(a.value));
    final top = scored.take(topK).toList();
    return result(top, top.isEmpty ? GuardrailStatus.rejectedZeroHit : GuardrailStatus.allowed);
  }

  List<KnowledgeSlice> groupFor(String classLabel) {
    final prefix = classSlicePrefix[classLabel];
    return prefix == null ? const [] : [for (final s in slices) if (s.id.startsWith(prefix)) s];
  }

  /// 依主題關鍵字排序：標題（病名括號內的主題，例如「防治用藥與施藥黃金期」）命中權重 3，內文 1；
  /// 同分維持知識庫原本的順序
  static List<MapEntry<KnowledgeSlice, double>> rankByKeywords(
    List<KnowledgeSlice> candidates,
    String keywords,
  ) {
    final ngrams = extractNgrams(keywords);
    final scored = [
      for (final (i, s) in candidates.indexed)
        (
          MapEntry(
            s,
            (3 * ngrams.where(s.diseaseName.contains).length +
                    ngrams.where(s.formattedText.contains).length)
                .toDouble(),
          ),
          i,
        ),
    ]..sort((a, b) => a.$1.value != b.$1.value ? b.$1.value.compareTo(a.$1.value) : a.$2.compareTo(b.$2));
    return [for (final e in scored) e.$1];
  }

  /// 辨識後的自動提問與快捷卡片：已知病害時先鎖定該病害的切片，再依主題排序。
  /// 原本的 retrieve 是為果農自己打的短問句設計的，App 固定的問句樣板（「果樹患有【薊馬】，請簡短說明…」）
  /// 會稀釋 n-gram 涵蓋率，薊馬、蚜蟲、薊馬葉害連一筆都撈不到
  RetrievalResult retrieveForTopic(String? classLabel, RagTopic topic, {int topK = 2}) {
    final sw = Stopwatch()..start();
    final group = classLabel == null ? const <KnowledgeSlice>[] : groupFor(classLabel);
    List<MapEntry<KnowledgeSlice, double>> ranked;
    switch (topic) {
      case RagTopic.overview:
        // 病徵與防治各取最相關的，交錯排列
        final a = rankByKeywords(group, RagTopic.symptoms.keywords);
        final b = rankByKeywords(group, RagTopic.treatment.keywords);
        final seen = <String>{};
        ranked = [
          for (int i = 0; i < a.length; i++) ...[a[i], b[i]],
        ].where((e) => seen.add(e.key.id)).toList();
      case RagTopic.caution:
        // 該病害自己的注意事項只取最相關的一筆，其餘用「用藥禁忌」類的通用切片補足
        // （例如潰瘍病：自己的用藥禁忌，加上夏季高溫銅劑藥害）
        final general = [for (final s in slices) if (s.category == '用藥禁忌') s];
        ranked = [
          ...rankByKeywords(group, topic.keywords).where((e) => e.value > 0).take(1),
          ...rankByKeywords(general, topic.keywords),
        ];
      case RagTopic.care:
        ranked = rankByKeywords([for (final s in slices) if (s.category == '栽培生理') s], topic.keywords);
      case RagTopic.symptoms || RagTopic.treatment || RagTopic.prevention:
        // 沒有病徵時的「平時怎麼預防」從全部切片裡挑
        ranked = group.isEmpty
            ? rankByKeywords(slices, topic.keywords).where((e) => e.value > 0).toList()
            : rankByKeywords(group, topic.keywords);
    }
    final top = ranked.take(topK).toList();
    return RetrievalResult(
      slices: [for (final e in top) e.key],
      scores: [for (final e in top) e.value],
      latencyMs: sw.elapsedMicroseconds / 1000.0,
      status: top.isEmpty ? GuardrailStatus.rejectedZeroHit : GuardrailStatus.allowed,
    );
  }

  /// 追問在問用藥注意（安全採收期、藥害）或用藥時，用對應卡片的主題關鍵字輔助排序。
  /// 「要用什麼藥？」這類短句和切片幾乎沒有共同的字，原本只能照知識庫順序退回病徵切片
  static RagTopic? followUpIntent(String question) {
    if (RegExp(r'採收|停藥|安全|禁忌|藥害|殘留').hasMatch(question)) return RagTopic.caution;
    if (RegExp(r'藥|噴|稀釋').hasMatch(question)) return RagTopic.treatment;
    return null;
  }

  /// 使用者自己打的追問：沿用原本的 retrieve（加上病名提高相關切片的分數）；
  /// 已知病害卻一筆都沒撈到，或問的是偵測到的病害的用藥時，改從該病害的切片依問題與主題排序
  RetrievalResult retrieveFollowUp(
    String question, {
    String? classLabel,
    String? diseaseName,
    int topK = 2,
  }) {
    final result = retrieve(diseaseName == null ? question : '$diseaseName $question', topK: topK);
    // 護欄擋下的問題（例如「芒果要噴什麼藥」）不換成病害切片
    if (classLabel == null || result.status == GuardrailStatus.rejectedOutOfDomain) return result;
    final prefix = classSlicePrefix[classLabel];
    final intent = followUpIntent(question);
    final zeroHit = result.status == GuardrailStatus.rejectedZeroHit;
    // 問題提到別種病蟲害（例如偵測到薊馬卻問潰瘍病）才照原本的結果。0.8.4 原本看撈到的第一筆是不是
    // 偵測到的病害，但潰瘍病問「採收前多久要停藥？」時，第一筆是標題含「採收前」的薊馬切片，就沒有重排
    final asksOther = prefix != null && mentionsOtherTarget(question, prefix);
    if (!zeroHit && (intent == null || asksOther)) return result;
    final sw = Stopwatch()..start();
    final group = groupFor(classLabel);
    final keywords = intent == null ? question : '$question ${intent.keywords}';
    final ranked = intent == RagTopic.caution
        ? [
            // 和「用藥要注意什麼」卡片相同：病害自己的一筆，再補通用的用藥禁忌
            ...rankByKeywords(group, keywords).where((e) => e.value > 0).take(1),
            ...rankByKeywords([for (final s in slices) if (s.category == '用藥禁忌') s], keywords),
          ]
        : rankByKeywords(group, keywords);
    final top = ranked.take(topK).toList();
    return RetrievalResult(
      slices: [for (final e in top) e.key],
      scores: [for (final e in top) e.value],
      latencyMs: result.latencyMs + sw.elapsedMicroseconds / 1000.0,
      status: top.isEmpty ? GuardrailStatus.rejectedZeroHit : GuardrailStatus.allowed,
    );
  }
}

class RagPrompt {
  /// 送給模型的 user 訊息，與 citrus-slm v5 微調資料（citrus-ragas-eval 的 build_sft_v5_dataset.py）相同：
  /// 「【參考切片】：」後每行一筆切片、不編號，空一行再接「【提問】：」。
  /// 0.7 沿用 citrus-rag-mobile 的「【依據切片】…【果農諮詢問題】…」，微調模型沒看過，0.8 第一輪實測時會把標題照抄出來。
  /// 關閉 RAG 時只少了切片，問題的寫法不變，對照時唯一的差別就是有沒有切片
  static String compose(String question, List<KnowledgeSlice> slices) {
    final sb = StringBuffer();
    if (slices.isNotEmpty) {
      sb.writeln('【參考切片】：');
      for (final slice in slices) {
        sb.writeln(slice.formattedText);
      }
      sb.writeln();
    }
    sb.write('【提問】：$question');
    return sb.toString();
  }
}

// 一輪問答的檢索紀錄：開發者模式顯示、匯出時寫進 result.json
class RagTrace {
  const RagTrace({
    required this.enabled,
    required this.topK,
    this.result,
    this.reused = false,
    this.missingSliceIds = const [],
  });

  /// 歷史紀錄讀回（toJson 的反向，0.11.0 續問用）：切片依 id 從目前的知識庫找回；
  /// 知識庫更新後找不到的 id 留在 missingSliceIds，畫面上註明
  factory RagTrace.fromRecord(Map<String, Object?> json, KnowledgeBase kb) {
    final slices = <KnowledgeSlice>[];
    final scores = <double>[];
    final missing = <String>[];
    for (final s in (json['slices'] as List?) ?? const []) {
      if (s is! Map || s['id'] is! String) continue;
      final id = s['id'] as String;
      final slice = kb.slices.where((k) => k.id == id).firstOrNull;
      if (slice == null) {
        missing.add(id);
      } else {
        slices.add(slice);
        scores.add((s['score'] as num?)?.toDouble() ?? 0);
      }
    }
    final status = GuardrailStatus.values.asNameMap()[json['status']];
    return RagTrace(
      enabled: json['enabled'] as bool? ?? true,
      topK: (json['topK'] as num?)?.toInt() ?? 2,
      result: status == null
          ? null
          : RetrievalResult(
              slices: slices,
              scores: scores,
              latencyMs: (json['latencyMs'] as num?)?.toDouble() ?? 0,
              status: status,
            ),
      reused: json['reusedFromPrevious'] as bool? ?? false,
      missingSliceIds: missing,
    );
  }

  final bool enabled;
  final int topK;
  final RetrievalResult? result; // 關閉 RAG 時為 null
  // 撈到的切片上一輪都送過了（仍在對話紀錄裡），這一輪不重送，省下處理 prompt 的時間
  final bool reused;
  final List<String> missingSliceIds; // 讀回時目前的知識庫找不到的切片

  RagTrace markReused() =>
      RagTrace(enabled: enabled, topK: topK, result: result, reused: true);

  String get summary {
    final r = result;
    if (!enabled || r == null) return 'RAG 關閉';
    final count = reused ? '沿用上一輪 ${r.slices.length} 筆' : '${r.slices.length} 筆';
    return 'RAG $count ${r.latencyMs.toStringAsFixed(1)} ms';
  }

  /// 命中的切片與分數，例如「canker_symptoms 0.52、canker_treatment_timing 0.41」
  String? get sliceLine {
    final r = result;
    if (r == null || !r.hasSlices) return null;
    return [
      for (final (i, s) in r.slices.indexed) '${s.id} ${r.scores[i].toStringAsFixed(2)}',
    ].join('、');
  }

  Map<String, Object?> toJson() => {
        'enabled': enabled,
        'topK': topK,
        if (reused) 'reusedFromPrevious': true,
        if (result case final r?) ...{
          'status': r.status.name,
          'latencyMs': double.parse(r.latencyMs.toStringAsFixed(2)),
          'slices': [
            for (final (i, s) in r.slices.indexed)
              {'id': s.id, 'disease': s.diseaseName, 'score': double.parse(r.scores[i].toStringAsFixed(4))},
          ],
        },
      };
}
