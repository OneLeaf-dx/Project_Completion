import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';

import 'package:oneleaf/llm_engine.dart';
import 'package:oneleaf/detection/engine.dart';
import 'package:oneleaf/detection/photo.dart';
import 'package:oneleaf/detection/preprocess.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('letterboxToNchw', () {
    test('等比縮放、置中補灰 114', () {
      // 4×2 的純白圖放進 8×8：放大 2 倍成 8×4，上下各補 2 列
      final rgba = Uint8List(4 * 2 * 4)..fillRange(0, 4 * 2 * 4, 255);
      final lb = letterboxToNchw(rgba, 4, 2, 8);

      expect(lb.scale, 2.0);
      expect(lb.padX, 0);
      expect(lb.padY, 2);
      const plane = 64;
      for (int c = 0; c < 3; c++) {
        expect(lb.tensor[c * plane + 0], closeTo(114 / 255, 1e-6)); // 第 0 列：補邊
        expect(lb.tensor[c * plane + 2 * 8], 1.0); // 第 2 列：影像
        expect(lb.tensor[c * plane + 6 * 8], closeTo(114 / 255, 1e-6)); // 第 6 列：補邊
      }
    });

    test('RGBA 與 RGB 輸入結果相同', () {
      const w = 7, h = 5;
      final rgb = Uint8List(w * h * 3);
      final rgba = Uint8List(w * h * 4);
      for (int i = 0; i < w * h; i++) {
        for (int c = 0; c < 3; c++) {
          rgb[i * 3 + c] = (i * 37 + c * 91) % 256;
          rgba[i * 4 + c] = rgb[i * 3 + c];
        }
        rgba[i * 4 + 3] = 255;
      }
      final a = letterboxToNchw(rgb, w, h, 16, channels: 3);
      final b = letterboxToNchw(rgba, w, h, 16);
      expect(b.tensor, a.tensor);
    });
  });

  group('DetectionEngine.postProcess', () {
    const labels = [
      'Oily_Spot', 'Canker', 'Sooty_Mold', 'Black_Spot', 'Scale_Insect',
      'Citrus_Leaf_Miner', 'Thrips', 'Aphid', 'Thrips_Damage',
    ];
    // 1280×960 的照片放進 640：縮放 0.5，上下各補 80
    final lb = LetterboxInput(
      tensor: Float32List(0),
      srcWidth: 1280,
      srcHeight: 960,
      scale: 0.5,
      padX: 0,
      padY: 80,
    );
    // 每列 x1, y1, x2, y2, score, class_id（640×640 輸入上的像素）
    final out = Float32List.fromList([
      0, 80, 640, 560, 0.2, 0, // 整張照片，分數低於預設門檻
      64, 176, 320, 368, 0.9, 1, // 換回原圖為 (128, 192)–(640, 576)
      0, 0, 0, 0, 0, 0,
    ]);

    test('扣掉補邊、除以縮放比例，換回原圖的 0~1 座標', () {
      final results = DetectionEngine.postProcess(out, lb, labels, 0.25);
      expect(results, hasLength(1));
      expect(results.single.label, 'Canker');
      final box = results.single.boundingBox;
      expect([box.left, box.top, box.right, box.bottom], [0.1, 0.2, 0.5, 0.6]);
    });

    test('門檻可調：調低後多出的框依分數由高到低排', () {
      final results = DetectionEngine.postProcess(out, lb, labels, 0.1);
      expect(results.map((r) => r.label), ['Canker', 'Oily_Spot']);
      final full = results.last.boundingBox;
      expect([full.left, full.top, full.right, full.bottom], [0.0, 0.0, 1.0, 1.0]);
    });

    test('類別編號超出標籤表時標成 Class N', () {
      final odd = Float32List.fromList([0, 80, 640, 560, 0.5, 12]);
      expect(DetectionEngine.postProcess(odd, lb, labels, 0.25).single.label, 'Class 12');
    });
  });

  group('fllamaSupportsCpu', () {
    const arm64 = '3.12.2 (stable) on "android_arm64"';
    test('ARMv8.0 無 fp16（Snapdragon 662 實機 /proc/cpuinfo）不支援', () {
      const sd662 =
          'processor\t: 0\nFeatures\t: fp asimd evtstrm aes pmull sha1 sha2 crc32 cpuid\n';
      expect(fllamaSupportsCpu(sd662, arm64), isFalse);
    });
    test('ARMv8.2 含 fp16 與 dotprod（Exynos 1280 類）支援', () {
      const v82 = 'Features\t: fp asimd evtstrm aes pmull sha1 sha2 crc32 atomics '
          'fphp asimdhp cpuid asimdrdm lrcpc dcpop asimddp\n';
      expect(fllamaSupportsCpu(v82, arm64), isTrue);
    });
    test('x86_64 支援、32 位元 ARM 不支援', () {
      expect(fllamaSupportsCpu('flags : sse4_2', 'on "android_x64"'), isTrue);
      expect(fllamaSupportsCpu('Features : neon vfpv4', 'on "android_arm"'), isFalse);
    });
  });

  group('decodePhoto', () {
    test('依 EXIF 轉正（orientation 6：40×20 存檔，顯示為 20×40）', () async {
      final photo = await decodePhoto('test/fixtures/exif_orientation6.jpg');
      expect(photo.image.width, 20);
      expect(photo.image.height, 40);
      // 存檔時左半紅、右半藍；轉正後上半紅、下半藍
      int red(int x, int y) => photo.rgba[(y * 20 + x) * 4];
      int blue(int x, int y) => photo.rgba[(y * 20 + x) * 4 + 2];
      expect(red(10, 5), greaterThan(180));
      expect(blue(10, 5), lessThan(80));
      expect(red(10, 35), lessThan(80));
      expect(blue(10, 35), greaterThan(180));
      photo.image.dispose();
    });

    test('長邊超過 1280 時直接解到 1280，未超過則保持原尺寸', () async {
      Future<String> writePng(int w, int h) async {
        final recorder = ui.PictureRecorder();
        ui.Canvas(recorder).drawRect(
          ui.Rect.fromLTWH(0, 0, w.toDouble(), h.toDouble()),
          ui.Paint()..color = const ui.Color(0xFF3366CC),
        );
        final image = await recorder.endRecording().toImage(w, h);
        final png = await image.toByteData(format: ui.ImageByteFormat.png);
        image.dispose();
        final file = File('${Directory.systemTemp.path}/decode_${w}x$h.png');
        await file.writeAsBytes(png!.buffer.asUint8List());
        return file.path;
      }

      final large = await decodePhoto(await writePng(2000, 1500));
      expect([large.image.width, large.image.height], [1280, 960]);
      expect([large.sourceWidth, large.sourceHeight], [2000, 1500]);
      expect(large.rgba.length, 1280 * 960 * 4);
      large.image.dispose();

      final small = await decodePhoto(await writePng(800, 600));
      expect([small.image.width, small.image.height], [800, 600]);
      small.image.dispose();
    });
  });
}
