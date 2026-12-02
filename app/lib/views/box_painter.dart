import 'package:flutter/material.dart';

import '../detection/labels.dart';

// ==========================================
// CustomPainter 畫框繪製
// ==========================================
// 0.10.0 拆分主程式時改名：原本的 BoxPainter 和 Flutter 內建的同名
class DetectionBoxPainter extends CustomPainter {
  final List<RecognitionResult> recognitions; // boundingBox 為原圖的 0~1 正規化座標

  DetectionBoxPainter({required this.recognitions});

  @override
  void paint(Canvas canvas, Size size) {
    if (recognitions.isEmpty) return;

    final boxPaint = Paint()
      ..color = Colors.limeAccent
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.5;

    final textPainter = TextPainter(textDirection: TextDirection.ltr);

    final scaleX = size.width;
    final scaleY = size.height;

    for (var res in recognitions) {
      final Rect rect = res.boundingBox;

      final left = rect.left * scaleX;
      final top = rect.top * scaleY;
      final width = rect.width * scaleX;
      final height = rect.height * scaleY;

      canvas.drawRect(Rect.fromLTWH(left, top, width, height), boxPaint);

      final String chineseLabel = labelTranslations[res.label] ?? res.label;
      final String labelText =
          "$chineseLabel ${(res.score * 100).toStringAsFixed(1)}%";

      textPainter.text = TextSpan(
        text: labelText,
        style: const TextStyle(
          color: Colors.black,
          fontSize: 13,
          fontWeight: FontWeight.bold,
          backgroundColor: Colors.limeAccent,
        ),
      );

      textPainter.layout();
      textPainter.paint(
        canvas,
        Offset(
          left,
          top - textPainter.height > 0 ? top - textPainter.height : top,
        ),
      );
    }
  }

  @override
  bool shouldRepaint(covariant DetectionBoxPainter oldDelegate) {
    return oldDelegate.recognitions != recognitions;
  }
}
