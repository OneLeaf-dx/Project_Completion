import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

// ==========================================
// 照片解碼
// ==========================================
// 用 Flutter 引擎的原生解碼器（依 EXIF 轉正），長邊超過 photoMaxSide 時直接解到該尺寸：
// JPEG 可在 DCT 階段縮小，不必解出整張 12MP。解出的 ui.Image 同時用於畫面顯示與 YOLO 前處理。
// 以 v5.7 test 401 張比對：先解到 1280 再 letterbox，mAP50 與從原圖直接縮放相同（0.871 對 0.871）；
// 直接解到 640 則低 0.002，因此保留 1280 這一層。
const int photoMaxSide = 1280;

// sourceWidth / sourceHeight 是原圖（轉正後）的尺寸，開發者模式顯示用
Future<({ui.Image image, Uint8List rgba, int sourceWidth, int sourceHeight})>
    decodePhoto(String path) async {
  final buffer = await ui.ImmutableBuffer.fromFilePath(path);
  final descriptor = await ui.ImageDescriptor.encoded(buffer);
  int? targetWidth;
  int? targetHeight;
  final longSide = math.max(descriptor.width, descriptor.height);
  if (longSide > photoMaxSide) {
    final s = photoMaxSide / longSide;
    targetWidth = (descriptor.width * s).round();
    targetHeight = (descriptor.height * s).round();
  }
  final codec = await descriptor.instantiateCodec(
    targetWidth: targetWidth,
    targetHeight: targetHeight,
  );
  final frame = await codec.getNextFrame();
  final data = await frame.image.toByteData(format: ui.ImageByteFormat.rawRgba);
  final sourceWidth = descriptor.width;
  final sourceHeight = descriptor.height;
  codec.dispose();
  descriptor.dispose();
  buffer.dispose();
  if (data == null) {
    frame.image.dispose();
    throw StateError('無法讀取照片像素');
  }
  return (
    image: frame.image,
    rgba: data.buffer.asUint8List(),
    sourceWidth: sourceWidth,
    sourceHeight: sourceHeight,
  );
}
