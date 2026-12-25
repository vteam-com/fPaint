import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:fpaint/updates/app_updater.dart';
import 'package:fpaint/updates/platform_updater_io.dart' as native;
import 'package:fpaint/updates/platform_updater_web.dart' as web;
import 'package:fpaint/updates/release_updater.dart';

void main() {
  test('native builds update through the desktop updater of their system', () {
    final ReleaseUpdater? updater = native.createPlatformUpdater();
    if (Platform.isMacOS || Platform.isWindows || Platform.isLinux) {
      expect(updater, isA<AppUpdater>());
      (updater! as AppUpdater).client.close();
    } else {
      expect(updater, isNull);
    }
  });

  test('web builds never update themselves', () {
    expect(web.createPlatformUpdater(), isNull);
    expect(web.exitApp, returnsNormally);
  });
}
