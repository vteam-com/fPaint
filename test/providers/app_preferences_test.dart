import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:fpaint/constants/constants.dart';
import 'package:fpaint/providers/app_preferences.dart';
import 'package:shared_preferences/shared_preferences.dart';

const String _testRecentFilePath = '/tmp/a.png';
const String _testRecentFileBookmark = 'bookmark-a';
const String _testSecondRecentFilePath = '/tmp/b.png';
const double _outOfRangeIntensity = 2.5;
const double _midIntensity = 0.4;

/// A stored control-size name no version of the app ever wrote.
const String _unknownControlSizeName = 'huge';
const String _unknownCanvasEdgeName = 'top';

void main() {
  late AppPreferences preferences;

  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    preferences = AppPreferences();
    await preferences.getPref();
  });

  group('defaults', () {
    test('match the loaded defaults before getPref completes', () {
      // Read before the async load: a field initialiser that disagrees with the
      // load fallback would apply the wrong value until (or unless) it loads.
      final AppPreferences unloaded = AppPreferences();
      expect(unloaded.isLoaded, isFalse);
      expect(unloaded.penOnlyDrawing, AppDefaults.penOnlyDrawing);
      expect(unloaded.brushColor, AppDefaults.brushColor);
      expect(unloaded.fillColor, AppDefaults.fillColor);
      expect(unloaded.penOnlyDrawing, preferences.penOnlyDrawing);
      expect(unloaded.brushColor, preferences.brushColor);
      expect(unloaded.fillColor, preferences.fillColor);
    });

    test('isLoaded is true after getPref', () {
      expect(preferences.isLoaded, isTrue);
    });

    test('brushSize has default value', () {
      expect(preferences.brushSize, AppDefaults.brushSize);
    });

    test('brushColor defaults to black', () {
      expect(preferences.brushColor, AppColors.black);
    });

    test('fillColor defaults to blue', () {
      expect(preferences.fillColor, AppColors.blue);
    });

    test('penOnlyDrawing defaults to AppDefaults value', () {
      expect(preferences.penOnlyDrawing, AppDefaults.penOnlyDrawing);
    });

    test('keepSaveBackups defaults to AppDefaults value', () {
      expect(preferences.keepSaveBackups, AppDefaults.keepSaveBackups);
    });

    test('trackpadPressure defaults to on', () {
      expect(preferences.trackpadPressure, isTrue);
    });

    test('languageCode defaults to null', () {
      expect(preferences.languageCode, isNull);
    });

    test('preferredLocale defaults to null', () {
      expect(preferences.preferredLocale, isNull);
    });

    test('sidePanelDistance has default value', () {
      expect(preferences.sidePanelDistance, AppLayout.sidePanelTopDefault);
    });
  });

  group('setBrushSize', () {
    test('updates brushSize', () async {
      await preferences.setBrushSize(15.0);
      expect(preferences.brushSize, 15.0);
    });

    test('persists to SharedPreferences', () async {
      await preferences.setBrushSize(20.0);
      final SharedPreferences prefs = await preferences.getPref();
      expect(prefs.getDouble(AppPreferences.keyBrushSize), 20.0);
    });
  });

  group('setBrushColor', () {
    test('updates brushColor', () async {
      await preferences.setBrushColor(const Color(0xFFFF0000));
      expect(preferences.brushColor, const Color(0xFFFF0000));
    });

    test('persists to SharedPreferences', () async {
      const Color red = Color(0xFFFF0000);
      await preferences.setBrushColor(red);
      final SharedPreferences prefs = await preferences.getPref();
      expect(prefs.getInt(AppPreferences.keyLastBrushColor), red.toARGB32());
    });
  });

  group('setFillColor', () {
    test('updates fillColor', () async {
      await preferences.setFillColor(const Color(0xFF00FF00));
      expect(preferences.fillColor, const Color(0xFF00FF00));
    });

    test('persists to SharedPreferences', () async {
      const Color green = Color(0xFF00FF00);
      await preferences.setFillColor(green);
      final SharedPreferences prefs = await preferences.getPref();
      expect(prefs.getInt(AppPreferences.keyLastFillColor), green.toARGB32());
    });
  });

  group('setPenOnlyDrawing', () {
    test('updates penOnlyDrawing', () async {
      await preferences.setPenOnlyDrawing(false);
      expect(preferences.penOnlyDrawing, isFalse);
    });

    test('notifies listeners', () async {
      int notifyCount = 0;
      preferences.addListener(() => notifyCount++);
      await preferences.setPenOnlyDrawing(false);
      expect(notifyCount, 1);
    });

    test('persists to SharedPreferences', () async {
      await preferences.setPenOnlyDrawing(false);
      final SharedPreferences prefs = await preferences.getPref();
      expect(prefs.getBool(AppPreferences.keyPenOnlyDrawing), isFalse);
    });
  });

  group('setKeepSaveBackups', () {
    test('updates keepSaveBackups', () async {
      await preferences.setKeepSaveBackups(true);
      expect(preferences.keepSaveBackups, isTrue);
    });

    test('notifies listeners', () async {
      int notifyCount = 0;
      preferences.addListener(() => notifyCount++);
      await preferences.setKeepSaveBackups(true);
      expect(notifyCount, 1);
    });

    test('persists to SharedPreferences', () async {
      await preferences.setKeepSaveBackups(true);
      final SharedPreferences prefs = await preferences.getPref();
      expect(prefs.getBool(AppPreferences.keyKeepSaveBackups), isTrue);
    });
  });

  group('setTrackpadPressure', () {
    test('updates, notifies, and persists trackpadPressure', () async {
      int notifyCount = 0;
      preferences.addListener(() => notifyCount++);
      await preferences.setTrackpadPressure(false);
      expect(preferences.trackpadPressure, isFalse);
      expect(notifyCount, 1);
      final SharedPreferences prefs = await preferences.getPref();
      expect(prefs.getBool(AppPreferences.keyTrackpadPressure), isFalse);
    });
  });

  group('setLanguageCode', () {
    test('updates languageCode', () async {
      await preferences.setLanguageCode('fr');
      expect(preferences.languageCode, 'fr');
    });

    test('setting to null clears languageCode', () async {
      await preferences.setLanguageCode('es');
      await preferences.setLanguageCode(null);
      expect(preferences.languageCode, isNull);
    });

    test('preferredLocale reflects languageCode', () async {
      await preferences.setLanguageCode('es');
      expect(preferences.preferredLocale, const Locale('es'));
    });

    test('preferredLocale is null when languageCode is null', () async {
      await preferences.setLanguageCode(null);
      expect(preferences.preferredLocale, isNull);
    });

    test('notifies listeners', () async {
      int notifyCount = 0;
      preferences.addListener(() => notifyCount++);
      await preferences.setLanguageCode('fr');
      expect(notifyCount, 1);
    });
  });

  group('setSidePanelDistance', () {
    test('updates sidePanelDistance', () async {
      await preferences.setSidePanelDistance(250.0);
      expect(preferences.sidePanelDistance, 250.0);
    });

    test('persists to SharedPreferences', () async {
      await preferences.setSidePanelDistance(300.0);
      final SharedPreferences prefs = await preferences.getPref();
      expect(prefs.getDouble(AppPreferences.keySidePanelDistance), 300.0);
    });
  });

  group('recoveryDraftSourceFilePath', () {
    test('returns null when not set', () async {
      final String? path = await preferences.getRecoveryDraftSourceFilePath();
      expect(path, isNull);
    });

    test('set and get round-trip', () async {
      await preferences.setRecoveryDraftSourceFilePath('/tmp/test.ora');
      final String? path = await preferences.getRecoveryDraftSourceFilePath();
      expect(path, '/tmp/test.ora');
    });

    test('setting null clears the path', () async {
      await preferences.setRecoveryDraftSourceFilePath('/tmp/test.ora');
      await preferences.setRecoveryDraftSourceFilePath(null);
      final String? path = await preferences.getRecoveryDraftSourceFilePath();
      expect(path, isNull);
    });

    test('setting empty clears the path', () async {
      await preferences.setRecoveryDraftSourceFilePath('/tmp/test.ora');
      await preferences.setRecoveryDraftSourceFilePath('');
      final String? path = await preferences.getRecoveryDraftSourceFilePath();
      expect(path, isNull);
    });

    test('clearRecoveryDraftSourceFilePath clears value', () async {
      await preferences.setRecoveryDraftSourceFilePath('/tmp/test.ora');
      await preferences.clearRecoveryDraftSourceFilePath();
      final String? path = await preferences.getRecoveryDraftSourceFilePath();
      expect(path, isNull);
    });
  });

  group('loading from persisted values', () {
    test('loads saved brushSize on re-init', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        AppPreferences.keyBrushSize: 42.0,
      });
      final AppPreferences prefs2 = AppPreferences();
      await prefs2.getPref();
      expect(prefs2.brushSize, 42.0);
    });

    test('loads saved languageCode on re-init', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        AppPreferences.keyLanguageCode: 'es',
      });
      final AppPreferences prefs2 = AppPreferences();
      await prefs2.getPref();
      expect(prefs2.languageCode, 'es');
      expect(prefs2.preferredLocale, const Locale('es'));
    });

    test('loads saved penOnlyDrawing on re-init', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        AppPreferences.keyPenOnlyDrawing: false,
      });
      final AppPreferences prefs2 = AppPreferences();
      await prefs2.getPref();
      expect(prefs2.penOnlyDrawing, isFalse);
    });

    test('loads saved keepSaveBackups on re-init', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        AppPreferences.keyKeepSaveBackups: true,
      });
      final AppPreferences prefs2 = AppPreferences();
      await prefs2.getPref();
      expect(prefs2.keepSaveBackups, isTrue);
    });

    test('loads saved trackpadPressure on re-init', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        AppPreferences.keyTrackpadPressure: false,
      });
      final AppPreferences prefs2 = AppPreferences();
      await prefs2.getPref();
      expect(prefs2.trackpadPressure, isFalse);
    });

    test('loads saved recentFiles on re-init', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        AppPreferences.keyRecentFiles: <String>['/tmp/a.png', '/tmp/b.ora'],
      });
      final AppPreferences prefs2 = AppPreferences();
      await prefs2.getPref();
      expect(prefs2.recentFiles, <String>['/tmp/a.png', '/tmp/b.ora']);
    });
  });

  group('recentFiles', () {
    test('defaults to empty list', () {
      expect(preferences.recentFiles, isEmpty);
    });

    test('addRecentFile adds a path', () async {
      await preferences.addRecentFile('/tmp/test.png');
      expect(preferences.recentFiles, <String>['/tmp/test.png']);
    });

    test('addRecentFile moves duplicate to front', () async {
      await preferences.addRecentFile('/tmp/a.png');
      await preferences.addRecentFile('/tmp/b.png');
      await preferences.addRecentFile('/tmp/a.png');
      expect(preferences.recentFiles, <String>['/tmp/a.png', '/tmp/b.png']);
    });

    test('addRecentFile caps at maxRecentFiles', () async {
      for (int i = 0; i < AppLimits.maxRecentFiles + 5; i++) {
        await preferences.addRecentFile('/tmp/file_$i.png');
      }
      expect(preferences.recentFiles.length, AppLimits.maxRecentFiles);
      // Most recent should be first
      expect(
        preferences.recentFiles.first,
        '/tmp/file_${AppLimits.maxRecentFiles + 4}.png',
      );
    });

    test('addRecentFile persists to SharedPreferences', () async {
      await preferences.addRecentFile('/tmp/test.png');
      final SharedPreferences prefs = await preferences.getPref();
      expect(
        prefs.getStringList(AppPreferences.keyRecentFiles),
        <String>['/tmp/test.png'],
      );
    });

    test('addRecentFile notifies listeners', () async {
      int notifyCount = 0;
      preferences.addListener(() => notifyCount++);
      await preferences.addRecentFile('/tmp/test.png');
      expect(notifyCount, 1);
    });

    test('recentFiles list is unmodifiable', () {
      expect(
        () => preferences.recentFiles.add('/tmp/hack.png'),
        throwsUnsupportedError,
      );
    });

    test('loads bookmarks stored alongside recent files by index', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        AppPreferences.keyRecentFiles: <String>[_testRecentFilePath],
        AppPreferences.keyRecentFileBookmarks: <String>[_testRecentFileBookmark],
      });

      final AppPreferences prefs2 = AppPreferences();
      await prefs2.getPref();

      expect(prefs2.getBookmark(_testRecentFilePath), _testRecentFileBookmark);
    });

    test('migrates legacy concatenated bookmark entries', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        AppPreferences.keyRecentFiles: <String>[_testRecentFilePath],
        AppPreferences.keyRecentFileBookmarks: <String>[
          '$_testRecentFilePath$_testRecentFileBookmark',
        ],
      });

      final AppPreferences prefs2 = AppPreferences();
      await prefs2.getPref();
      final SharedPreferences prefs = await prefs2.getPref();

      expect(prefs2.getBookmark(_testRecentFilePath), _testRecentFileBookmark);
      expect(
        prefs.getStringList(AppPreferences.keyRecentFileBookmarks),
        <String>[_testRecentFileBookmark],
      );
    });

    test('migrates legacy separator bookmark entries', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        AppPreferences.keyRecentFiles: <String>[_testRecentFilePath],
        AppPreferences.keyRecentFileBookmarks: <String>[
          '$_testRecentFilePath\x00$_testRecentFileBookmark',
        ],
      });

      final AppPreferences prefs2 = AppPreferences();
      await prefs2.getPref();
      final SharedPreferences prefs = await prefs2.getPref();

      expect(prefs2.getBookmark(_testRecentFilePath), _testRecentFileBookmark);
      expect(
        prefs.getStringList(AppPreferences.keyRecentFileBookmarks),
        <String>[_testRecentFileBookmark],
      );
    });
  });

  group('lastSelectedLayer', () {
    test('returns null for an unknown path', () {
      expect(preferences.lastSelectedLayerFor('/tmp/unknown.png'), isNull);
    });

    test('recordLastSelectedLayer stores the index for a path', () async {
      await preferences.recordLastSelectedLayer('/tmp/a.png', 3);
      expect(preferences.lastSelectedLayerFor('/tmp/a.png'), 3);
    });

    test('recordLastSelectedLayer overwrites an existing index', () async {
      await preferences.recordLastSelectedLayer('/tmp/a.png', 3);
      await preferences.recordLastSelectedLayer('/tmp/a.png', 1);
      expect(preferences.lastSelectedLayerFor('/tmp/a.png'), 1);
    });

    test('recordLastSelectedLayer persists both parallel lists', () async {
      await preferences.recordLastSelectedLayer('/tmp/a.png', 2);
      final SharedPreferences prefs = await preferences.getPref();
      expect(prefs.getStringList(AppPreferences.keyLastLayerFiles), <String>['/tmp/a.png']);
      expect(prefs.getStringList(AppPreferences.keyLastLayerIndices), <String>['2']);
    });

    test('recordLastSelectedLayer caps at maxRecentFiles, evicting the oldest', () async {
      for (int i = 0; i < AppLimits.maxRecentFiles + 5; i++) {
        await preferences.recordLastSelectedLayer('/tmp/file_$i.png', i);
      }
      // The oldest entry is evicted; the very first path is gone.
      expect(preferences.lastSelectedLayerFor('/tmp/file_0.png'), isNull);
      // The most recent entry is retained.
      final int newest = AppLimits.maxRecentFiles + 4;
      expect(preferences.lastSelectedLayerFor('/tmp/file_$newest.png'), newest);
      final SharedPreferences prefs = await preferences.getPref();
      expect(
        prefs.getStringList(AppPreferences.keyLastLayerFiles)!.length,
        AppLimits.maxRecentFiles,
      );
    });

    test('loads persisted selections on re-init', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        AppPreferences.keyLastLayerFiles: <String>['/tmp/a.png', '/tmp/b.jpg'],
        AppPreferences.keyLastLayerIndices: <String>['4', '0'],
      });
      final AppPreferences prefs2 = AppPreferences();
      await prefs2.getPref();
      expect(prefs2.lastSelectedLayerFor('/tmp/a.png'), 4);
      expect(prefs2.lastSelectedLayerFor('/tmp/b.jpg'), 0);
    });

    test('ignores entries with an unparsable index on load', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        AppPreferences.keyLastLayerFiles: <String>['/tmp/a.png', '/tmp/b.jpg'],
        AppPreferences.keyLastLayerIndices: <String>['not-a-number', '2'],
      });
      final AppPreferences prefs2 = AppPreferences();
      await prefs2.getPref();
      expect(prefs2.lastSelectedLayerFor('/tmp/a.png'), isNull);
      expect(prefs2.lastSelectedLayerFor('/tmp/b.jpg'), 2);
    });
  });
  group('blur brush intensity', () {
    test('clamps, exposes, and persists the value', () async {
      await preferences.setBlurBrushIntensity(_outOfRangeIntensity);
      expect(preferences.blurBrushIntensity, AppEffects.maxIntensity);

      await preferences.setBlurBrushIntensity(_midIntensity);
      expect(preferences.blurBrushIntensity, _midIntensity);
      final SharedPreferences prefs = await preferences.getPref();
      expect(prefs.getDouble(AppPreferences.keyBlurBrushIntensity), _midIntensity);
    });
  });

  group('removeRecentFile', () {
    test('drops the entry and its bookmark, keeping the rest persisted', () async {
      int notifications = 0;
      preferences.addListener(() => notifications++);
      await preferences.addRecentFile(_testRecentFilePath, bookmark: _testRecentFileBookmark);
      await preferences.addRecentFile(_testSecondRecentFilePath);

      await preferences.removeRecentFile(_testRecentFilePath);

      expect(preferences.recentFiles, <String>[_testSecondRecentFilePath]);
      expect(preferences.getBookmark(_testRecentFilePath), isNull);
      final SharedPreferences prefs = await preferences.getPref();
      expect(prefs.getStringList(AppPreferences.keyRecentFiles), <String>[_testSecondRecentFilePath]);
      expect(prefs.getStringList(AppPreferences.keyRecentFileBookmarks), <String>['']);
      expect(notifications, greaterThan(0));
    });

    test('removing the last entry clears the persisted bookmark list', () async {
      await preferences.addRecentFile(_testRecentFilePath, bookmark: _testRecentFileBookmark);

      await preferences.removeRecentFile(_testRecentFilePath);

      expect(preferences.recentFiles, isEmpty);
      final SharedPreferences prefs = await preferences.getPref();
      expect(prefs.getStringList(AppPreferences.keyRecentFiles), isEmpty);
      expect(prefs.containsKey(AppPreferences.keyRecentFileBookmarks), isFalse);
    });
  });

  group('drawing assists', () {
    test('default to StreamLine off, QuickShape and finger taps on', () {
      expect(preferences.streamLine, AppDrawingAssist.streamLineDefault);
      expect(preferences.quickShape, AppDrawingAssist.quickShapeDefault);
      expect(preferences.fingerTapGestures, AppDrawingAssist.fingerTapGesturesDefault);
    });

    test('set, clamp, notify, persist and reload', () async {
      int notifications = 0;
      preferences.addListener(() => notifications++);

      await preferences.setStreamLine(_outOfRangeIntensity);
      expect(preferences.streamLine, AppDrawingAssist.streamLineMax);
      await preferences.setStreamLine(_midIntensity);
      await preferences.setQuickShape(false);
      await preferences.setFingerTapGestures(false);
      expect(notifications, 4);

      final AppPreferences reloaded = AppPreferences();
      await reloaded.getPref();
      await pumpEventQueue();
      expect(reloaded.streamLine, _midIntensity);
      expect(reloaded.quickShape, isFalse);
      expect(reloaded.fingerTapGestures, isFalse);
    });
  });

  group('adaptive UI settings', () {
    test('default to automatic control size and no pen seen yet', () {
      expect(preferences.controlSize, ControlSize.automatic);
      expect(preferences.firstPenContactHandled, isFalse);
    });

    test('control size notifies, persists and reloads', () async {
      int notifications = 0;
      preferences.addListener(() => notifications++);

      await preferences.setControlSize(ControlSize.compact);
      expect(notifications, 1);

      final AppPreferences reloaded = AppPreferences();
      await reloaded.getPref();
      await pumpEventQueue();
      expect(reloaded.controlSize, ControlSize.compact);
    });

    test('an unknown stored control size falls back to automatic', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{AppPreferences.keyControlSize: _unknownControlSizeName});
      final AppPreferences reloaded = AppPreferences();
      await reloaded.getPref();
      await pumpEventQueue();
      expect(reloaded.controlSize, ControlSize.automatic);
      expect(ControlSize.fromName(null), ControlSize.automatic);
      expect(ControlSize.fromName(ControlSize.large.name), ControlSize.large);
    });

    test('the first pen contact flag persists and reloads', () async {
      await preferences.setFirstPenContactHandled(true);

      final AppPreferences reloaded = AppPreferences();
      await reloaded.getPref();
      await pumpEventQueue();
      expect(reloaded.firstPenContactHandled, isTrue);
    });

    test('the brush size slider starts on the left edge', () {
      expect(preferences.brushSizeSliderEdge, CanvasEdge.left);
    });

    test('the brush size slider edge notifies, persists and reloads', () async {
      int notifications = 0;
      preferences.addListener(() => notifications++);

      await preferences.setBrushSizeSliderEdge(CanvasEdge.right);
      expect(notifications, 1);

      final AppPreferences reloaded = AppPreferences();
      await reloaded.getPref();
      await pumpEventQueue();
      expect(reloaded.brushSizeSliderEdge, CanvasEdge.right);
    });

    test('an unknown stored edge falls back to the left', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        AppPreferences.keyBrushSizeSliderEdge: _unknownCanvasEdgeName,
      });
      final AppPreferences reloaded = AppPreferences();
      await reloaded.getPref();
      await pumpEventQueue();
      expect(reloaded.brushSizeSliderEdge, CanvasEdge.left);
      expect(CanvasEdge.fromName(null), CanvasEdge.left);
      expect(CanvasEdge.fromName(CanvasEdge.right.name), CanvasEdge.right);
    });
  });

  group('changes made before the stored values load', () {
    test('win over the stored values, in memory and on disk', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        AppPreferences.keyBrushSize: 5.0,
        AppPreferences.keySmudgeIntensity: 0.2,
        AppPreferences.keyPenOnlyDrawing: false,
        AppPreferences.keyLanguageCode: 'fr',
        AppPreferences.keyRecentFiles: <String>[_testRecentFilePath],
      });
      final AppPreferences early = AppPreferences();
      expect(early.isLoaded, isFalse);

      final Future<void> saved = Future.wait(<Future<void>>[
        early.setBrushSize(40),
        early.setBrushSize(42),
        early.setSmudgeIntensity(_midIntensity),
        early.setPenOnlyDrawing(true),
        early.setLanguageCode(null),
        early.addRecentFile(_testSecondRecentFilePath, bookmark: _testRecentFileBookmark),
        early.recordLastSelectedLayer(_testRecentFilePath, 2),
      ]);
      expect(early.brushSize, 42, reason: 'a change shows at once, loaded or not');
      await saved;

      void expectChanges(AppPreferences preferences) {
        expect(preferences.brushSize, 42);
        expect(preferences.smudgeIntensity, _midIntensity);
        expect(preferences.penOnlyDrawing, isTrue);
        expect(preferences.languageCode, isNull);
        expect(preferences.recentFiles, <String>[_testSecondRecentFilePath, _testRecentFilePath]);
        expect(preferences.lastSelectedLayerFor(_testRecentFilePath), 2);
      }

      expectChanges(early);
      final AppPreferences reopened = AppPreferences();
      await reopened.getPref();
      expectChanges(reopened);
    });

    test('are never reported to listeners with the stored value', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{AppPreferences.keyPenOnlyDrawing: false});
      final AppPreferences early = AppPreferences();
      final List<bool> seen = <bool>[];
      early.addListener(() => seen.add(early.penOnlyDrawing));

      await early.setPenOnlyDrawing(true);

      expect(seen, isNotEmpty);
      expect(seen, everyElement(isTrue));
    });
  });
}
