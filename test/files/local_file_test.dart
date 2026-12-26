import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:fpaint/files/local_file_io.dart' as native;
import 'package:fpaint/files/local_file_web.dart' as web;
import 'package:path/path.dart' as p;

const List<int> _contents = <int>[7, 8, 9];
const String _fileName = 'local_file_test.bin';
const String _missingFileName = 'missing.bin';
const String _tempFolderPrefix = 'fpaint_local_file_test';

void main() {
  group('native local files', () {
    late Directory folder;
    late String path;

    setUp(() async {
      folder = await Directory.systemTemp.createTemp(_tempFolderPrefix);
      path = p.join(folder.path, _fileName);
      await File(path).writeAsBytes(_contents);
    });

    tearDown(() => folder.delete(recursive: true));

    test('reads the bytes of a file', () async {
      expect(await native.localFileSystem.readBytes(path), Uint8List.fromList(_contents));
    });

    test('tells whether a file exists', () async {
      expect(await native.localFileSystem.exists(path), isTrue);
      expect(await native.localFileSystem.exists(p.join(folder.path, _missingFileName)), isFalse);
    });

    test("reports a file's last change", () async {
      expect(await native.localFileSystem.lastModified(path), await File(path).lastModified());
    });
  });

  group('web local files', () {
    test('report no file and refuse to read one', () async {
      expect(await web.localFileSystem.exists(_fileName), isFalse);
      await expectLater(web.localFileSystem.readBytes(_fileName), throwsUnsupportedError);
      await expectLater(web.localFileSystem.lastModified(_fileName), throwsUnsupportedError);
    });
  });
}
