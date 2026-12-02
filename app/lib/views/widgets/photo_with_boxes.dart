import 'package:flutter/material.dart';

import '../../detection/labels.dart';
import '../box_painter.dart';

// 照片加偵測框：結果頁（剛解碼的 ui.Image）與歷史紀錄（存下的 photo.jpg）共用
class PhotoWithBoxes extends StatelessWidget {
  const PhotoWithBoxes({
    super.key,
    required this.image,
    required this.aspectRatio,
    required this.detections,
    this.busy = false,
  });

  final Widget image; // 填滿整個區塊
  final double aspectRatio; // 依原圖比例顯示，框的正規化座標才會對齊
  final List<RecognitionResult> detections;
  final bool busy; // 偵測中：蓋一層半透明與轉圈

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    // 照片高度不超過畫面的六成：直拍照片或平板橫放時，才看得到下方的辨識結果
    final maxPhotoHeight = MediaQuery.sizeOf(context).height * 0.6;
    return Container(
      margin: const EdgeInsets.all(16),
      constraints: BoxConstraints(maxHeight: maxPhotoHeight),
      clipBehavior: Clip.hardEdge,
      decoration: BoxDecoration(
        color: colors.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(12),
      ),
      child: AspectRatio(
        aspectRatio: aspectRatio,
        child: Stack(
          children: [
            Positioned.fill(child: image),
            if (busy)
              const Positioned.fill(
                child: ColoredBox(
                  color: Colors.black26,
                  child: Center(child: CircularProgressIndicator()),
                ),
              ),
            if (detections.isNotEmpty)
              Positioned.fill(
                child: IgnorePointer(
                  child: CustomPaint(painter: DetectionBoxPainter(recognitions: detections)),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
