import 'dart:async';
import 'dart:convert';

import 'package:flutter/widgets.dart';
import 'package:fpaint/constants/constants.dart';
import 'package:fpaint/helpers/drawing_assist_settings.dart';
import 'package:fpaint/helpers/json_values.dart';
import 'package:fpaint/helpers/log_helper.dart';
import 'package:fpaint/models/brush_style.dart';
import 'package:fpaint/models/color_palette.dart';
import 'package:fpaint/models/fill_region_options.dart';
import 'package:fpaint/models/hatch_marks.dart';
import 'package:fpaint/models/hatch_pattern.dart';
import 'package:fpaint/models/saved_brush.dart';
import 'package:fpaint/models/tool_descriptor.dart';
import 'package:fpaint/providers/inherited_provider.dart';
import 'package:fpaint/providers/security_scoped_file_service.dart';
import 'package:logging/logging.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Manages the application's persistent settings using SharedPreferences.
class AppPreferences extends ChangeNotifier implements DrawingAssistSettings {
  AppPreferences() {
    unawaited(_loadInitialPreferences());
  }

  static final Logger _log = Logger(logNameAppPreferences);

  SharedPreferences? _prefs;
  Future<void>? _loadFuture;

  /// Changes made while [isLoaded] was false, re-applied over the loaded values.
  final List<VoidCallback> _changesBeforeLoad = <VoidCallback>[];

  /// Retrieves the [AppPreferences] instance from the widget tree.
  static AppPreferences of(
    BuildContext context, {
    bool listen = false,
  }) => InheritedControllerScope.of<AppPreferences>(context, listen: listen);

  /// Indicates whether the preferences have been loaded.
  bool get isLoaded => _prefs != null;

  // Keys for preferences
  static const String keyBrushSize = 'keyBrushSize';

  /// The size of each tool the user has resized, by [ToolDescriptor.id].
  static const String keyToolBrushSizes = 'keyToolBrushSizes';
  static const String keyBrushStyle = 'keyBrushStyle';
  static const String keyHatchPattern = 'keyHatchPattern';
  static const String keyHatchMarks = 'keyHatchMarks';
  static const String keyFillRegionOptions = 'keyFillRegionOptions';
  static const String keySavedBrushes = 'keySavedBrushes';
  static const String keyColorPalettes = 'keyColorPalettes';
  static const String keySelectedPalette = 'keySelectedPalette';
  static const String keySmudgeIntensity = 'keySmudgeIntensity';
  static const String keyBlurBrushIntensity = 'keyBlurBrushIntensity';
  static const String keyLastBrushColor = 'keyLastBrushColor';
  static const String keyLastFillColor = 'keyLastFillColor';
  static const String keySidePanelDistance = 'keySidePanelDistance';
  // Keep the legacy token so existing installations retain their preference.
  static const String keyPenOnlyDrawing = 'keyUseApplePencil';
  static const String keyKeepSaveBackups = 'keyKeepSaveBackups';
  static const String keyTrackpadPressure = 'keyTrackpadPressure';
  static const String keyStreamLine = 'keyStreamLine';
  static const String keyQuickShape = 'keyQuickShape';
  static const String keyFingerTapGestures = 'keyFingerTapGestures';
  static const String keyControlSize = 'keyControlSize';
  static const String keyBrushSizeSliderEdge = 'keyBrushSizeSliderEdge';

  /// Set at the first pen contact, when the editor turns pen-only drawing on
  /// (or finds it on already), so it never turns it on again by itself after
  /// the user turns it off.
  static const String keyFirstPenContactHandled = 'keyFirstPenContactHandled';

  /// Set once the welcome painting has played, so it plays only once.
  static const String keyWelcomePaintingSeen = 'keyWelcomePaintingSeen';
  static const String keyLanguageCode = 'keyLanguageCode';
  static const String keyRecoveryDraftSourceFilePath = 'keyRecoveryDraftSourceFilePath';
  static const String keyRecentFiles = 'keyRecentFiles';
  static const String keyRecentFileBookmarks = 'keyRecentFileBookmarks';

  /// Paths, most-recent-first, of files whose last-selected layer is remembered
  /// for formats that cannot embed the selection (PNG, JPEG, WebP, HEIC).
  static const String keyLastLayerFiles = 'keyLastLayerFiles';

  /// Selected layer indices, positionally paired with [keyLastLayerFiles].
  static const String keyLastLayerIndices = 'keyLastLayerIndices';

  /// Legacy separator used by the previous path+bookmark serialized format.
  static const String _legacyBookmarkSeparator = '\x00';

  // Default values
  double _sidePanelDistance = AppLayout.sidePanelTopDefault;
  double _brushSize = AppDefaults.brushSize;
  Map<String, double> _toolBrushSizes = <String, double>{};
  BrushStyle _brushStyle = BrushStyle.solid;
  HatchPattern _hatchPattern = const HatchPattern();
  HatchMarks _hatchMarks = const HatchMarks();
  FillRegionOptions _fillRegionOptions = const FillRegionOptions();
  List<SavedBrush> _savedBrushes = <SavedBrush>[];
  List<ColorPalette> _colorPalettes = <ColorPalette>[];
  int _selectedPaletteIndex = AppMath.zero;
  double _smudgeIntensity = AppDefaults.smudgeIntensity;
  double _blurBrushIntensity = AppDefaults.blurBrushIntensity;
  Color _brushColor = AppDefaults.brushColor;
  Color _fillColor = AppDefaults.fillColor;
  bool _penOnlyDrawing = AppDefaults.penOnlyDrawing;
  bool _keepSaveBackups = AppDefaults.keepSaveBackups;
  bool _trackpadPressure = AppDefaults.trackpadPressure;
  double _streamLine = AppDrawingAssist.streamLineDefault;
  bool _quickShape = AppDrawingAssist.quickShapeDefault;
  bool _fingerTapGestures = AppDrawingAssist.fingerTapGesturesDefault;
  ControlSize _controlSize = ControlSize.automatic;
  CanvasEdge _brushSizeSliderEdge = CanvasEdge.left;
  bool _firstPenContactHandled = false;
  bool _welcomePaintingSeen = false;
  String? _languageCode;
  List<String> _recentFiles = <String>[];

  /// macOS security-scoped bookmarks keyed by file path.
  Map<String, String> _recentFileBookmarks = <String, String>{};

  /// Last-selected layer index keyed by file path, for formats that cannot
  /// embed the selection. Insertion order is most-recent-first and the map is
  /// capped at [AppLimits.maxRecentFiles] entries.
  final Map<String, int> _lastLayerIndexByPath = <String, int>{};

  // Getters

  /// Gets the side panel distance.
  double get sidePanelDistance => _sidePanelDistance;

  /// Gets the brush size of every tool that has none of its own, as last set
  /// with [setBrushSize]; see [brushSizeFor].
  double get brushSize => _brushSize;

  /// The size [tool] paints with: the one it was last given, or [brushSize].
  double brushSizeFor(ToolDescriptor tool) => _toolBrushSizes[tool.id] ?? _brushSize;

  /// Gets the brush style.
  BrushStyle get brushStyle => _brushStyle;

  /// Gets the line geometry of the hatch brushes and the hatch fill.
  HatchPattern get hatchPattern => _hatchPattern;

  /// Gets the mark geometry of the hatch-marks brush.
  HatchMarks get hatchMarks => _hatchMarks;

  /// Gets how the paint bucket treats the lines around the area it fills.
  FillRegionOptions get fillRegionOptions => _fillRegionOptions;

  /// Gets the brushes saved by the user, oldest first.
  List<SavedBrush> get savedBrushes => List<SavedBrush>.unmodifiable(_savedBrushes);

  /// The palettes the artist keeps, in the order they were made.
  List<ColorPalette> get colorPalettes => List<ColorPalette>.unmodifiable(_colorPalettes);

  /// Which of [colorPalettes] is shown; meaningless while there are none.
  int get selectedPaletteIndex => _selectedPaletteIndex;

  /// Gets the brush color.
  Color get brushColor => _brushColor;

  /// Gets the persisted smudge intensity.
  double get smudgeIntensity => _smudgeIntensity;

  /// Gets the persisted blur-brush intensity.
  double get blurBrushIntensity => _blurBrushIntensity;

  /// Gets the fill color.
  Color get fillColor => _fillColor;

  /// Gets whether the welcome painting has played before.
  bool get welcomePaintingSeen => _welcomePaintingSeen;

  /// Gets whether drawing tools should accept pen input only.
  bool get penOnlyDrawing => _penOnlyDrawing;

  /// Gets whether overwriting saves should keep timestamped backups.
  bool get keepSaveBackups => _keepSaveBackups;

  /// Gets whether Brush strokes follow Force Touch trackpad pressure (macOS).
  bool get trackpadPressure => _trackpadPressure;

  @override
  double get streamLine => _streamLine;

  @override
  bool get quickShape => _quickShape;

  @override
  bool get fingerTapGestures => _fingerTapGestures;

  /// Gets the control-size setting: follow the input in use, or keep one size.
  ControlSize get controlSize => _controlSize;

  /// Gets the canvas edge the on-canvas brush size slider sits on.
  CanvasEdge get brushSizeSliderEdge => _brushSizeSliderEdge;

  /// Gets whether the first pen contact has been handled, which turns
  /// pen-only drawing on once.
  bool get firstPenContactHandled => _firstPenContactHandled;

  /// Gets the preferred app language code.
  ///
  /// Returns null to use system locale.
  String? get languageCode => _languageCode;

  /// Gets the preferred app locale.
  ///
  /// Returns null to use system locale.
  Locale? get preferredLocale => _languageCode == null ? null : Locale(_languageCode!);

  /// Gets the list of recently opened file paths (most recent first).
  List<String> get recentFiles => List<String>.unmodifiable(_recentFiles);

  /// Returns the macOS security-scoped bookmark string for [path], or null.
  String? getBookmark(String path) => _recentFileBookmarks[path];

  /// Returns the remembered selected layer index for [path], or null when the
  /// file has no stored selection. Only used for formats that cannot embed the
  /// selection; layered formats (ORA, TIFF) carry it inside the file instead.
  int? lastSelectedLayerFor(String path) => _lastLayerIndexByPath[path];

  /// Gets the SharedPreferences instance.
  Future<SharedPreferences> getPref() async {
    await _ensureLoaded();
    return _prefs!;
  }

  /// Changes one setting: [apply] sets its field at once, then [save] stores it.
  ///
  /// The single path for every setter. A change made before the stored values
  /// have loaded is applied again on top of them, so the load cannot undo it.
  /// [notifies] is false for settings whose owner refreshes the UI itself.
  Future<void> _change(
    VoidCallback apply,
    Future<void> Function(SharedPreferences prefs) save, {
    required bool notifies,
  }) async {
    if (!isLoaded) {
      _changesBeforeLoad.add(apply);
    }
    apply();
    if (notifies) {
      notifyListeners();
    }
    await save(await getPref());
  }

  /// Sets the side panel distance.
  Future<void> setSidePanelDistance(double value) => _change(
    () => _sidePanelDistance = value,
    (SharedPreferences prefs) => prefs.setDouble(keySidePanelDistance, value),
    notifies: false,
  );

  /// Sets the brush size of every tool, replacing the sizes they had.
  Future<void> setBrushSize(double size) => _change(
    () {
      _brushSize = size;
      _toolBrushSizes.clear();
    },
    (SharedPreferences prefs) async {
      await prefs.setDouble(keyBrushSize, size);
      await _saveToolBrushSizes(prefs);
    },
    notifies: false,
  );

  /// Sets the size [tool] paints with, leaving every other tool's alone.
  Future<void> setBrushSizeFor(ToolDescriptor tool, double size) => _change(
    () => _toolBrushSizes[tool.id] = size,
    _saveToolBrushSizes,
    notifies: false,
  );

  Future<void> _saveToolBrushSizes(SharedPreferences prefs) =>
      prefs.setString(keyToolBrushSizes, jsonEncode(_toolBrushSizes));

  /// Sets the brush style.
  Future<void> setBrushStyle(BrushStyle value) => _change(
    () => _brushStyle = value,
    (SharedPreferences prefs) => prefs.setString(keyBrushStyle, value.name),
    notifies: false,
  );

  /// Sets the line geometry of the hatch brushes and the hatch fill.
  Future<void> setHatchPattern(HatchPattern value) => _change(
    () => _hatchPattern = value,
    (SharedPreferences prefs) => prefs.setString(keyHatchPattern, jsonEncode(value.toJson())),
    notifies: false,
  );

  /// Sets the mark geometry of the hatch-marks brush.
  Future<void> setHatchMarks(HatchMarks value) => _change(
    () => _hatchMarks = value,
    (SharedPreferences prefs) => prefs.setString(keyHatchMarks, jsonEncode(value.toJson())),
    notifies: false,
  );

  /// Sets how the paint bucket treats the lines around the area it fills.
  Future<void> setFillRegionOptions(FillRegionOptions value) => _change(
    () => _fillRegionOptions = value,
    (SharedPreferences prefs) => prefs.setString(keyFillRegionOptions, jsonEncode(value.toJson())),
    notifies: false,
  );

  /// Changes the saved brushes with [edit], which is given the current list.
  ///
  /// An edit rather than a new list, so that one made before the stored
  /// brushes have loaded keeps them.
  Future<void> editSavedBrushes(void Function(List<SavedBrush> brushes) edit) => _change(
    () => edit(_savedBrushes),
    (SharedPreferences prefs) => prefs.setStringList(
      keySavedBrushes,
      _savedBrushes.map((SavedBrush brush) => brush.encode()).toList(),
    ),
    notifies: true,
  );

  /// Changes the palettes with [edit], which is given the current list and
  /// returns the index of the one to show. An edit rather than a new list for
  /// the same reason as [editSavedBrushes].
  Future<void> editColorPalettes(int Function(List<ColorPalette> palettes) edit) => _change(
    () => _selectedPaletteIndex = edit(_colorPalettes),
    (SharedPreferences prefs) async {
      await prefs.setInt(keySelectedPalette, _selectedPaletteIndex);
      await prefs.setStringList(
        keyColorPalettes,
        _colorPalettes.map((ColorPalette palette) => palette.encode()).toList(),
      );
    },
    notifies: true,
  );

  /// Clamps a smudge/blur intensity into its valid range. Applied to stored
  /// values on load too, so a value saved before a range change is repaired.
  static double _validIntensity(double value) => value.clamp(AppEffects.minIntensity, AppEffects.maxIntensity);

  /// Clamps a StreamLine amount into its valid range, on set and on load.
  static double _validStreamLine(double value) =>
      value.clamp(AppDrawingAssist.streamLineMin, AppDrawingAssist.streamLineMax);

  /// Sets the smudge intensity.
  Future<void> setSmudgeIntensity(double value) => _change(
    () => _smudgeIntensity = _validIntensity(value),
    (SharedPreferences prefs) => prefs.setDouble(keySmudgeIntensity, _validIntensity(value)),
    notifies: false,
  );

  /// Sets the blur-brush intensity.
  Future<void> setBlurBrushIntensity(double value) => _change(
    () => _blurBrushIntensity = _validIntensity(value),
    (SharedPreferences prefs) => prefs.setDouble(keyBlurBrushIntensity, _validIntensity(value)),
    notifies: false,
  );

  /// Sets the brush color.
  Future<void> setBrushColor(Color color) => _change(
    () => _brushColor = color,
    (SharedPreferences prefs) => prefs.setInt(keyLastBrushColor, color.toARGB32()),
    notifies: false,
  );

  /// Sets the fill color.
  Future<void> setFillColor(Color color) => _change(
    () => _fillColor = color,
    (SharedPreferences prefs) => prefs.setInt(keyLastFillColor, color.toARGB32()),
    notifies: false,
  );

  /// Sets whether drawing tools should accept pen input only.
  Future<void> setPenOnlyDrawing(bool value) => _change(
    () => _penOnlyDrawing = value,
    (SharedPreferences prefs) => prefs.setBool(keyPenOnlyDrawing, value),
    notifies: true,
  );

  /// Sets whether overwriting saves should keep timestamped backups.
  Future<void> setKeepSaveBackups(bool value) => _change(
    () => _keepSaveBackups = value,
    (SharedPreferences prefs) => prefs.setBool(keyKeepSaveBackups, value),
    notifies: true,
  );

  /// Sets whether Brush strokes follow Force Touch trackpad pressure.
  Future<void> setTrackpadPressure(bool value) => _change(
    () => _trackpadPressure = value,
    (SharedPreferences prefs) => prefs.setBool(keyTrackpadPressure, value),
    notifies: true,
  );

  /// Sets the StreamLine stroke-stabilization amount.
  Future<void> setStreamLine(double value) => _change(
    () => _streamLine = _validStreamLine(value),
    (SharedPreferences prefs) => prefs.setDouble(keyStreamLine, _validStreamLine(value)),
    notifies: true,
  );

  /// Sets whether holding at the end of a stroke snaps it to a clean shape.
  Future<void> setQuickShape(bool value) => _change(
    () => _quickShape = value,
    (SharedPreferences prefs) => prefs.setBool(keyQuickShape, value),
    notifies: true,
  );

  /// Sets whether multi-finger taps undo and redo.
  Future<void> setFingerTapGestures(bool value) => _change(
    () => _fingerTapGestures = value,
    (SharedPreferences prefs) => prefs.setBool(keyFingerTapGestures, value),
    notifies: true,
  );

  /// Sets the control-size setting.
  Future<void> setControlSize(ControlSize value) => _change(
    () => _controlSize = value,
    (SharedPreferences prefs) => prefs.setString(keyControlSize, value.name),
    notifies: true,
  );

  /// Sets the canvas edge the on-canvas brush size slider sits on.
  Future<void> setBrushSizeSliderEdge(CanvasEdge value) => _change(
    () => _brushSizeSliderEdge = value,
    (SharedPreferences prefs) => prefs.setString(keyBrushSizeSliderEdge, value.name),
    notifies: true,
  );

  /// Records whether the first pen contact has been handled.
  Future<void> setFirstPenContactHandled(bool value) => _change(
    () => _firstPenContactHandled = value,
    (SharedPreferences prefs) => prefs.setBool(keyFirstPenContactHandled, value),
    notifies: false,
  );

  /// Records whether the welcome painting has played.
  Future<void> setWelcomePaintingSeen(bool value) => _change(
    () => _welcomePaintingSeen = value,
    (SharedPreferences prefs) => prefs.setBool(keyWelcomePaintingSeen, value),
    notifies: false,
  );

  /// Sets the preferred app language code.
  ///
  /// Pass null to use the system locale.
  Future<void> setLanguageCode(String? value) => _change(
    () => _languageCode = value,
    (SharedPreferences prefs) =>
        value == null ? prefs.remove(keyLanguageCode) : prefs.setString(keyLanguageCode, value),
    notifies: true,
  );

  /// Persists the source file path associated with the recovery draft.
  Future<void> setRecoveryDraftSourceFilePath(String? value) async {
    final SharedPreferences prefs = await getPref();
    if (value == null || value.isEmpty) {
      await prefs.remove(keyRecoveryDraftSourceFilePath);
      return;
    }

    await prefs.setString(keyRecoveryDraftSourceFilePath, value);
  }

  /// Returns the source file path associated with the recovery draft, if any.
  Future<String?> getRecoveryDraftSourceFilePath() async {
    return (await getPref()).getString(keyRecoveryDraftSourceFilePath);
  }

  /// Clears the stored recovery draft source file path.
  Future<void> clearRecoveryDraftSourceFilePath() async {
    await (await getPref()).remove(keyRecoveryDraftSourceFilePath);
  }

  /// Adds a file path to the recent files list.
  ///
  /// The path is moved to the front if already present. The list is capped at
  /// [AppLimits.maxRecentFiles]. A security-scoped [bookmark] is stored so the
  /// file can be re-opened and saved across sessions; when none is given, one
  /// is created on macOS.
  Future<void> addRecentFile(String path, {String? bookmark}) async {
    final SharedPreferences prefs = await getPref();
    _recentFiles.remove(path);
    _recentFiles.insert(0, path);
    if (_recentFiles.length > AppLimits.maxRecentFiles) {
      _recentFiles = _recentFiles.sublist(0, AppLimits.maxRecentFiles);
    }
    _pruneRecentFileBookmarks();
    await prefs.setStringList(keyRecentFiles, _recentFiles);
    // Store a security-scoped bookmark for sandboxed file access.
    final String? resolvedBookmark = bookmark ?? await SecurityScopedFileService.createBookmark(path);
    if (resolvedBookmark != null) {
      _recentFileBookmarks[path] = resolvedBookmark;
    }
    await _persistRecentFileBookmarks(prefs);
    notifyListeners();
  }

  /// Removes a file path from the recent files list.
  Future<void> removeRecentFile(String path) async {
    final SharedPreferences prefs = await getPref();
    _recentFiles.remove(path);
    _recentFileBookmarks.remove(path);
    await prefs.setStringList(keyRecentFiles, _recentFiles);
    await _persistRecentFileBookmarks(prefs);
    notifyListeners();
  }

  /// Remembers the [index] of the last-selected layer for [path].
  ///
  /// Intended for formats that cannot embed the selection inside the file
  /// (PNG, JPEG, WebP, HEIC). The entry is moved to the front and the list is
  /// capped at [AppLimits.maxRecentFiles] so only the most recently worked-on
  /// files are retained.
  Future<void> recordLastSelectedLayer(
    String path,
    int index,
  ) async {
    final SharedPreferences prefs = await getPref();
    final Map<String, int> reordered = <String, int>{path: index};
    for (final MapEntry<String, int> entry in _lastLayerIndexByPath.entries) {
      if (entry.key == path || reordered.length >= AppLimits.maxRecentFiles) {
        continue;
      }
      reordered[entry.key] = entry.value;
    }
    _lastLayerIndexByPath
      ..clear()
      ..addAll(reordered);
    await prefs.setStringList(keyLastLayerFiles, _lastLayerIndexByPath.keys.toList());
    await prefs.setStringList(
      keyLastLayerIndices,
      _lastLayerIndexByPath.values.map((int value) => value.toString()).toList(),
    );
  }

  /// Rebuilds [_lastLayerIndexByPath] from the two persisted parallel lists.
  void _loadLastLayerSelections({
    required List<String> files,
    required List<String> indices,
  }) {
    _lastLayerIndexByPath.clear();
    final int sharedCount = files.length < indices.length ? files.length : indices.length;
    for (int i = 0; i < sharedCount && i < AppLimits.maxRecentFiles; i++) {
      final int? index = int.tryParse(indices[i]);
      if (index != null) {
        _lastLayerIndexByPath[files[i]] = index;
      }
    }
  }

  /// Removes bookmarks for files that are no longer present in the MRU list.
  void _pruneRecentFileBookmarks() {
    _recentFileBookmarks.removeWhere(
      (String path, String _) => !_recentFiles.contains(path),
    );
  }

  /// Persists bookmark strings in the same order as [keyRecentFiles].
  Future<void> _persistRecentFileBookmarks(SharedPreferences prefs) async {
    _pruneRecentFileBookmarks();
    if (_recentFiles.isEmpty) {
      await prefs.remove(keyRecentFileBookmarks);
      return;
    }

    final List<String> bookmarkEntries = _recentFiles.map((String path) => _recentFileBookmarks[path] ?? '').toList();
    await prefs.setStringList(keyRecentFileBookmarks, bookmarkEntries);
  }

  /// Ensures preferences are loaded once before any persisted value is read.
  ///
  /// Concurrent callers share the same in-flight load future so
  /// [SharedPreferences] initialization is not duplicated. Once loading
  /// completes, listeners are notified so widgets depending on persisted values
  /// can rebuild.
  Future<void> _ensureLoaded() async {
    if (_prefs != null) {
      return;
    }

    if (_loadFuture != null) {
      await _loadFuture;
      return;
    }

    _loadFuture = _loadPreferences();
    try {
      await _loadFuture;
      notifyListeners();
    } finally {
      _loadFuture = null;
    }
  }

  Future<void> _loadInitialPreferences() async {
    try {
      await _ensureLoaded();
    } catch (error, stackTrace) {
      _log.severe('Failed to load app preferences.', error, stackTrace);
    }
  }

  /// Loads the preferences from SharedPreferences.
  Future<void> _loadPreferences() async {
    _prefs = await SharedPreferences.getInstance();

    _sidePanelDistance = _prefs!.getDouble(keySidePanelDistance) ?? AppLayout.sidePanelTopDefault;

    // Load brush size
    _brushSize = _prefs!.getDouble(keyBrushSize) ?? AppDefaults.brushSize;
    _loadBrushSettings(_prefs!);
    _loadColorPalettes(_prefs!);

    _smudgeIntensity = _validIntensity(_prefs!.getDouble(keySmudgeIntensity) ?? AppDefaults.smudgeIntensity);

    _blurBrushIntensity = _validIntensity(_prefs!.getDouble(keyBlurBrushIntensity) ?? AppDefaults.blurBrushIntensity);

    // Load last used color
    _brushColor = Color(_prefs!.getInt(keyLastBrushColor) ?? AppDefaults.brushColor.toARGB32());

    _fillColor = Color(_prefs!.getInt(keyLastFillColor) ?? AppDefaults.fillColor.toARGB32());

    _penOnlyDrawing = _prefs!.getBool(keyPenOnlyDrawing) ?? AppDefaults.penOnlyDrawing;

    _keepSaveBackups = _prefs!.getBool(keyKeepSaveBackups) ?? AppDefaults.keepSaveBackups;

    _trackpadPressure = _prefs!.getBool(keyTrackpadPressure) ?? AppDefaults.trackpadPressure;

    _streamLine = _validStreamLine(_prefs!.getDouble(keyStreamLine) ?? AppDrawingAssist.streamLineDefault);

    _quickShape = _prefs!.getBool(keyQuickShape) ?? AppDrawingAssist.quickShapeDefault;

    _fingerTapGestures = _prefs!.getBool(keyFingerTapGestures) ?? AppDrawingAssist.fingerTapGesturesDefault;

    _controlSize = ControlSize.fromName(_prefs!.getString(keyControlSize));

    _brushSizeSliderEdge = CanvasEdge.fromName(_prefs!.getString(keyBrushSizeSliderEdge));

    _firstPenContactHandled = _prefs!.getBool(keyFirstPenContactHandled) ?? false;

    _welcomePaintingSeen = _prefs!.getBool(keyWelcomePaintingSeen) ?? false;

    _languageCode = _prefs!.getString(keyLanguageCode);

    for (final VoidCallback change in _changesBeforeLoad) {
      change();
    }
    _changesBeforeLoad.clear();

    _recentFiles = _prefs!.getStringList(keyRecentFiles) ?? <String>[];
    final List<String> storedBookmarkEntries = _prefs!.getStringList(keyRecentFileBookmarks) ?? <String>[];
    final _LoadedRecentFileBookmarks loadedRecentFileBookmarks = _loadRecentFileBookmarks(
      recentFiles: _recentFiles,
      storedEntries: storedBookmarkEntries,
    );
    _recentFileBookmarks = loadedRecentFileBookmarks.bookmarks;
    if (loadedRecentFileBookmarks.needsResave) {
      await _persistRecentFileBookmarks(_prefs!);
    }

    _loadLastLayerSelections(
      files: _prefs!.getStringList(keyLastLayerFiles) ?? <String>[],
      indices: _prefs!.getStringList(keyLastLayerIndices) ?? <String>[],
    );
  }

  /// Loads each tool's size, the brush style, hatch and fill settings, and the
  /// saved brushes. A saved brush that cannot be read is left out.
  void _loadBrushSettings(SharedPreferences prefs) {
    final Map<String, Object?> sizes = decodeJsonObject(prefs.getString(keyToolBrushSizes));
    _toolBrushSizes = <String, double>{
      for (final String toolId in sizes.keys) toolId: jsonDouble(sizes, toolId, _brushSize),
    };
    _brushStyle = BrushStyle.values.asNameMap()[prefs.getString(keyBrushStyle)] ?? BrushStyle.solid;
    _hatchPattern = HatchPattern.fromJson(decodeJsonObject(prefs.getString(keyHatchPattern)));
    _hatchMarks = HatchMarks.fromJson(decodeJsonObject(prefs.getString(keyHatchMarks)));
    _fillRegionOptions = FillRegionOptions.fromJson(decodeJsonObject(prefs.getString(keyFillRegionOptions)));
    _savedBrushes = <SavedBrush>[
      for (final String text in prefs.getStringList(keySavedBrushes) ?? const <String>[]) ?SavedBrush.decode(text),
    ];
  }

  /// Loads the palettes. One that cannot be read is left out.
  void _loadColorPalettes(SharedPreferences prefs) {
    _colorPalettes = <ColorPalette>[
      for (final String text in prefs.getStringList(keyColorPalettes) ?? const <String>[]) ?ColorPalette.decode(text),
    ];
    _selectedPaletteIndex = prefs.getInt(keySelectedPalette) ?? AppMath.zero;
  }

  /// Loads bookmark entries and repairs legacy macOS-pref storage formats.
  static _LoadedRecentFileBookmarks _loadRecentFileBookmarks({
    required List<String> recentFiles,
    required List<String> storedEntries,
  }) {
    final Map<String, String> bookmarks = <String, String>{};
    final int sharedEntryCount = storedEntries.length < recentFiles.length ? storedEntries.length : recentFiles.length;
    bool needsResave = storedEntries.length != recentFiles.length;

    for (int index = 0; index < sharedEntryCount; index++) {
      final _DecodedRecentFileBookmark decodedBookmark = _decodeStoredRecentFileBookmark(
        entry: storedEntries[index],
        path: recentFiles[index],
      );
      needsResave = needsResave || decodedBookmark.needsResave;
      final String? bookmark = decodedBookmark.bookmark;
      if (bookmark != null && bookmark.isNotEmpty) {
        bookmarks[recentFiles[index]] = bookmark;
      }
    }

    return _LoadedRecentFileBookmarks(
      bookmarks: bookmarks,
      needsResave: needsResave,
    );
  }

  /// Decodes a persisted bookmark entry for a single MRU path.
  static _DecodedRecentFileBookmark _decodeStoredRecentFileBookmark({
    required String entry,
    required String path,
  }) {
    if (entry.isEmpty) {
      return const _DecodedRecentFileBookmark(
        bookmark: null,
        needsResave: false,
      );
    }

    if (entry == path) {
      return const _DecodedRecentFileBookmark(
        bookmark: null,
        needsResave: true,
      );
    }

    final int separatorIndex = entry.indexOf(_legacyBookmarkSeparator);
    if (separatorIndex >= 0) {
      final String bookmark = entry.substring(separatorIndex + 1);
      return _DecodedRecentFileBookmark(
        bookmark: bookmark.isEmpty ? null : bookmark,
        needsResave: true,
      );
    }

    if (entry.startsWith(path)) {
      final String bookmark = entry.substring(path.length);
      return _DecodedRecentFileBookmark(
        bookmark: bookmark.isEmpty ? null : bookmark,
        needsResave: true,
      );
    }

    return _DecodedRecentFileBookmark(
      bookmark: entry,
      needsResave: false,
    );
  }
}

class _LoadedRecentFileBookmarks {
  const _LoadedRecentFileBookmarks({
    required this.bookmarks,
    required this.needsResave,
  });

  final Map<String, String> bookmarks;
  final bool needsResave;
}

class _DecodedRecentFileBookmark {
  const _DecodedRecentFileBookmark({
    required this.bookmark,
    required this.needsResave,
  });

  final String? bookmark;
  final bool needsResave;
}
