import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:oneleaf/export.dart';

void main() {
  test('資料夾名稱：時間加照片原檔名', () {
    final time = DateTime(2026, 9, 30, 14, 2, 5);
    expect(ResultExporter.folderName(time, '02_Canker_00000.jpg'),
        '20260930-140205_02_Canker_00000');
    expect(ResultExporter.folderName(time, null), '20260930-140205');
    // 中文保留，空白與奇怪符號換成底線
    expect(ResultExporter.folderName(time, '潰瘍病 (1).jpg'), '20260930-140205_潰瘍病__1_');
  });

  group('寫入', () {
    late Directory dir;
    setUp(() => dir = Directory.systemTemp.createTempSync('oneleaf_export'));
    tearDown(() => dir.deleteSync(recursive: true));

    test('result.json、report.txt 與原圖各自成檔', () async {
      final photo = File('${dir.path}/02_Canker_00000.jpg')..writeAsBytesSync([1, 2, 3]);
      final out = await ResultExporter.write(
        root: Directory('${dir.path}/OneLeaf'),
        folderName: '20260930-140205_02_Canker_00000',
        record: {'schema': ResultExporter.schema, 'detections': []},
        report: '測試報告',
        photoPath: photo.path,
      );
      expect(
        (jsonDecode(File('${out.path}/result.json').readAsStringSync()) as Map)['schema'],
        'oneleaf-result/1',
      );
      expect(File('${out.path}/report.txt').readAsStringSync(), '測試報告');
      expect(File('${out.path}/02_Canker_00000.jpg').readAsBytesSync(), [1, 2, 3]);
    });

    test('不附原圖時只有兩個文字檔', () async {
      final out = await ResultExporter.write(
        root: dir,
        folderName: 'x',
        record: const {},
        report: '',
      );
      expect(
        out.listSync().map((e) => e.uri.pathSegments.last).toSet(),
        {'result.json', 'report.txt'},
      );
    });
  });
}
