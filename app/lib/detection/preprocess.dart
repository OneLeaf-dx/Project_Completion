import 'dart:isolate';
import 'dart:math' as math;
import 'dart:typed_data';

// ==========================================
// YOLO 前處理：Letterbox + NCHW
// ==========================================
// 規格見 OneLeaf-dx/detection 的 weight/best/v13/README.md：
// 依 EXIF 轉正（decodePhoto 已處理）→ 等比縮放使長邊等於輸入尺寸、置中補灰 114 → RGB / 255 → NCHW [1, 3, S, S]
class LetterboxInput {
  final Float32List tensor;
  final int srcWidth;
  final int srcHeight;
  final double scale;
  final int padX;
  final int padY;

  LetterboxInput({
    required this.tensor,
    required this.srcWidth,
    required this.srcHeight,
    required this.scale,
    required this.padX,
    required this.padY,
  });
}

// 頂層函式，供 Isolate.run 在背景執行。src 為逐列排列的像素，channels 為 4（RGBA）或 3（RGB）
LetterboxInput letterboxToNchw(
  Uint8List src,
  int srcW,
  int srcH,
  int size, {
  int channels = 4,
}) {
  final scale = math.min(size / srcW, size / srcH);
  final newW = (srcW * scale).round();
  final newH = (srcH * scale).round();
  final padX = (size - newW) ~/ 2;
  final padY = (size - newH) ~/ 2;

  final plane = size * size;
  final tensor = Float32List(3 * plane)..fillRange(0, 3 * plane, 114 / 255.0);

  // 雙線性取樣採像素中心對齊（同 OpenCV INTER_LINEAR，即 ultralytics 訓練時的縮放方式）。
  // 不用 img.copyResize：它的取樣點偏移半個像素，實測會讓分數接近門檻的框出現或消失。
  final ratioX = srcW / newW;
  final ratioY = srcH / newH;
  for (int y = 0; y < newH; y++) {
    final fy = math.max((y + 0.5) * ratioY - 0.5, 0.0);
    final y0 = fy.toInt();
    final y1 = math.min(y0 + 1, srcH - 1);
    final wy = fy - y0;
    final rowOffset = (padY + y) * size + padX;

    for (int x = 0; x < newW; x++) {
      final fx = math.max((x + 0.5) * ratioX - 0.5, 0.0);
      final x0 = fx.toInt();
      final x1 = math.min(x0 + 1, srcW - 1);
      final wx = fx - x0;

      final i00 = (y0 * srcW + x0) * channels;
      final i01 = (y0 * srcW + x1) * channels;
      final i10 = (y1 * srcW + x0) * channels;
      final i11 = (y1 * srcW + x1) * channels;
      final dst = rowOffset + x;

      for (int c = 0; c < 3; c++) {
        final top = src[i00 + c] + (src[i01 + c] - src[i00 + c]) * wx;
        final bottom = src[i10 + c] + (src[i11 + c] - src[i10 + c]) * wx;
        tensor[c * plane + dst] = (top + (bottom - top) * wy).roundToDouble() / 255.0;
      }
    }
  }

  return LetterboxInput(
    tensor: tensor,
    srcWidth: srcW,
    srcHeight: srcH,
    scale: scale,
    padX: padX,
    padY: padY,
  );
}

// closure 必須在頂層建立：若在 State 方法內寫 Isolate.run(() => ...)，
// VM 可能連同外層捕獲的 this（State）一起送出而失敗
Future<LetterboxInput> letterboxInBackground(
  Uint8List rgba,
  int width,
  int height,
  int size,
) =>
    Isolate.run(() => letterboxToNchw(rgba, width, height, size));
