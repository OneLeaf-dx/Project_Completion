import 'dart:ui' show Rect;

// 🎯 英文代碼對應中文名稱字典（v13 模型 9 類，鍵與 labels.txt / 權重檔內 names 一致）
const Map<String, String> labelTranslations = {
  'Oily_Spot': '油斑病',
  'Canker': '潰瘍病',
  'Sooty_Mold': '煤煙病',
  'Black_Spot': '黑點病',
  'Scale_Insect': '介殼蟲',
  'Citrus_Leaf_Miner': '潛葉蛾',
  'Thrips': '薊馬',
  'Aphid': '蚜蟲',
  'Thrips_Damage': '薊馬葉害',
};

// ==========================================
// RecognitionResult 類別定義
// ==========================================
class RecognitionResult {
  final String label;
  final double score;
  final Rect boundingBox;

  RecognitionResult({
    required this.label,
    required this.score,
    required this.boundingBox,
  });
}
