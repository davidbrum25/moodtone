import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'dart:ui' show Locale;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/color_engine.dart';
import '../core/models.dart';
import '../core/moodinfinite_bridge.dart';
import '../core/presets.dart';
import '../l10n/app_strings.dart';
import '../platform/native_bridge.dart';

/// Central reactive state controller for the Moodtone Studio mobile app.
class PaletteController extends ChangeNotifier {
  PaletteController();

  static const int maxHistory = 50;
  static const int minSwatches = 2;
  static const int maxSwatches = 12;

  static const String _keyCurrent = 'moodtone:current:v1';
  static const String _keyLibrary = 'moodtone:library:v1';
  static const String _keyPrefs = 'moodtone:prefs:v1';

  static final math.Random _rng = math.Random();

  SharedPreferences? _prefs;
  bool _initialized = false;

  PaletteModel _palette = CURATED_PRESETS.first;
  int _focusedIndex = 2;

  final List<PaletteModel> _history = [];
  int _historyIndex = -1;

  List<PaletteModel> _library = [];
  String _langPref = 'auto'; // 'auto' | 'es' | 'en'
  String _effectiveLang = 'es'; // 'es' | 'en'
  ColorDisplayFormat _displayFormat = ColorDisplayFormat.oklch;
  bool _hapticsEnabled = true;

  String? _pendingSharedImagePath;
  int _activeTabIndex = 0;

  String _selectedPairFg = '#F4F1EA';
  String _selectedPairBg = '#121110';

  String? _toastMessage;
  int _toastNonce = 0;

  // Getters
  bool get initialized => _initialized;
  PaletteModel get palette => _palette;
  int get focusedIndex => _focusedIndex;
  bool get canUndo => _historyIndex > 0;
  bool get canRedo => _historyIndex >= 0 && _historyIndex < _history.length - 1;
  List<PaletteModel> get history => List<PaletteModel>.unmodifiable(_history);
  List<PaletteModel> get library => List<PaletteModel>.unmodifiable(_library);
  String get langPref => _langPref;
  String get effectiveLang => _effectiveLang;
  ColorDisplayFormat get displayFormat => _displayFormat;
  bool get hapticsEnabled => _hapticsEnabled;
  String? get pendingSharedImagePath => _pendingSharedImagePath;
  int get activeTabIndex => _activeTabIndex;
  String get selectedPairFg => _selectedPairFg;
  String get selectedPairBg => _selectedPairBg;
  String? get toastMessage => _toastMessage;
  int get toastNonce => _toastNonce;
  AppStrings get strings => AppStrings.of(_effectiveLang);

  bool get allLocked =>
      _palette.colors.isNotEmpty &&
      _palette.colors.asMap().keys.every((i) => _isLockedAt(i));

  bool get anyLocked =>
      _palette.colors.asMap().keys.any((i) => _isLockedAt(i));

  bool _isLockedAt(int index) {
    if (index < 0 || index >= _palette.lockedColors.length) return false;
    final lock = _palette.lockedColors[index];
    return lock != null && lock.isNotEmpty;
  }

  static String _resolveLang(String pref, Locale? deviceLocale) {
    if (pref == 'es' || pref == 'en') return pref;
    final code = deviceLocale?.languageCode.toLowerCase() ?? 'es';
    return code == 'en' ? 'en' : 'es';
  }

  Future<void> init({Locale? deviceLocale}) async {
    try {
      _prefs = await SharedPreferences.getInstance();
    } catch (_) {
      _prefs = null;
    }

    // Load preferences
    final rawPrefs = _prefs?.getString(_keyPrefs);
    if (rawPrefs != null && rawPrefs.isNotEmpty) {
      try {
        final map = jsonDecode(rawPrefs) as Map<String, dynamic>;
        final lang = map['langPref'] as String?;
        if (lang == 'auto' || lang == 'es' || lang == 'en') {
          _langPref = lang!;
        } else if (map['lang'] == 'en' || map['lang'] == 'es') {
          _langPref = map['lang'] as String;
        }
        _displayFormat = ColorDisplayFormat.fromWire(map['displayFormat'] as String?);
        if (map['hapticsEnabled'] is bool) {
          _hapticsEnabled = map['hapticsEnabled'] as bool;
        }
      } catch (_) {
        // Ignore corrupted prefs JSON
      }
    }
    _effectiveLang = _resolveLang(_langPref, deviceLocale);
    _applyNativeHapticsPref();

    // Load current palette
    final rawCurrent = _prefs?.getString(_keyCurrent);
    if (rawCurrent != null && rawCurrent.isNotEmpty) {
      try {
        final decoded = jsonDecode(rawCurrent) as Map<String, dynamic>;
        final loaded = PaletteModel.fromJson(decoded);
        if (loaded.colors.length >= minSwatches) {
          _palette = loaded;
        }
      } catch (_) {
        // Fallback to Arena & Silicio preset
      }
    }

    // Load library
    final rawLib = _prefs?.getString(_keyLibrary);
    if (rawLib != null && rawLib.isNotEmpty) {
      try {
        final list = jsonDecode(rawLib);
        if (list is List) {
          _library = list
              .whereType<Map>()
              .map((m) => PaletteModel.fromJson(
                    m.map((k, v) => MapEntry(k.toString(), v)),
                  ))
              .where((p) => p.colors.length >= minSwatches)
              .toList();
        }
      } catch (_) {
        _library = [];
      }
    }

    _focusedIndex = _focusedIndex.clamp(0, math.max(0, _palette.colors.length - 1));
    _syncDefaultPair();
    _history
      ..clear()
      ..add(_palette);
    _historyIndex = 0;
    _initialized = true;

    _syncWidgetSafely();
    notifyListeners();
  }

  void _syncDefaultPair() {
    if (_palette.colors.isEmpty) return;
    _selectedPairFg = '#F4F1EA';
    _selectedPairBg = '#121110';
  }

  void _recordHistorySnapshot(PaletteModel snapshot) {
    if (_historyIndex < _history.length - 1) {
      _history.removeRange(_historyIndex + 1, _history.length);
    }
    _history.add(snapshot);
    if (_history.length > maxHistory) {
      _history.removeAt(0);
    }
    _historyIndex = _history.length - 1;
  }

  void _applyPalette(
    PaletteModel next, {
    bool recordHistory = true,
    bool syncWidget = true,
  }) {
    _palette = next.copyWith(
      colors: next.colors.map((c) => ColorEngine.normalizeHex(c)).toList(),
      lockedColors: next.lockedColors
          .map((l) => (l != null && l.isNotEmpty) ? ColorEngine.normalizeHex(l) : null)
          .toList(),
      baseColor: ColorEngine.normalizeHex(next.baseColor),
      updatedAt: DateTime.now().toUtc(),
    );
    _focusedIndex = _focusedIndex.clamp(0, math.max(0, _palette.colors.length - 1));
    if (recordHistory) {
      _recordHistorySnapshot(_palette);
    }
    _persistCurrent();
    if (syncWidget) {
      _syncWidgetSafely();
    }
    notifyListeners();
  }

  void _persistCurrent() {
    final prefs = _prefs;
    if (prefs == null) return;
    unawaited(
      prefs.setString(_keyCurrent, jsonEncode(_palette.toJson())).catchError((_) => false),
    );
  }

  Future<void> _persistLibrary() async {
    final prefs = _prefs;
    if (prefs == null) return;
    try {
      final encoded = jsonEncode(_library.map((p) => p.toJson()).toList());
      await prefs.setString(_keyLibrary, encoded);
    } catch (_) {
      // Ignore storage error
    }
  }

  Future<void> _persistPrefs() async {
    final prefs = _prefs;
    if (prefs == null) return;
    try {
      await prefs.setString(
        _keyPrefs,
        jsonEncode(<String, dynamic>{
          'langPref': _langPref,
          'lang': _effectiveLang,
          'displayFormat': _displayFormat.wireValue,
          'hapticsEnabled': _hapticsEnabled,
        }),
      );
    } catch (_) {
      // Ignore storage error
    }
  }

  void _syncWidgetSafely() {
    try {
      unawaited(
        NativeBridge.instance
            .syncHomeWidget(_palette)
            .catchError((Object _) {}),
      );
    } on MissingPluginException {
      // Expected in unit tests / non-Android runtimes
    } catch (_) {
      // Ignore bridge errors gracefully
    }
  }

  void _applyNativeHapticsPref() {
    try {
      NativeBridge.instance.hapticsEnabled = _hapticsEnabled;
    } on MissingPluginException {
      // Ignore in tests
    } catch (_) {
      // Ignore
    }
  }

  void _hapticLight() {
    if (!_hapticsEnabled) return;
    try {
      unawaited(NativeBridge.instance.hapticLight().catchError((Object _) {}));
    } catch (_) {}
  }

  void _hapticMedium() {
    if (!_hapticsEnabled) return;
    try {
      unawaited(NativeBridge.instance.hapticMedium().catchError((Object _) {}));
    } catch (_) {}
  }

  void _hapticSuccess() {
    if (!_hapticsEnabled) return;
    try {
      unawaited(NativeBridge.instance.hapticSuccess().catchError((Object _) {}));
    } catch (_) {}
  }

  void showToast(String message) {
    _toastMessage = message;
    _toastNonce += 1;
    notifyListeners();
  }

  void clearToast() {
    if (_toastMessage == null) return;
    _toastMessage = null;
    notifyListeners();
  }

  void setFocusedIndex(int index) {
    if (_palette.colors.isEmpty) return;
    final clamped = index.clamp(0, _palette.colors.length - 1);
    if (clamped == _focusedIndex) return;
    _focusedIndex = clamped;
    notifyListeners();
  }

  void setPalette(
    PaletteModel next, {
    bool recordHistory = true,
    bool syncWidget = true,
  }) {
    if (next.colors.length < minSwatches) return;
    final clipped = next.colors.length > maxSwatches
        ? next.copyWith(
            colors: next.colors.take(maxSwatches).toList(),
            lockedColors: next.lockedColors.take(maxSwatches).toList(),
          )
        : next;
    _applyPalette(clipped, recordHistory: recordHistory, syncWidget: syncWidget);
  }

  void setName(String name) {
    final trimmed = name.trim();
    if (trimmed == _palette.name) return;
    _applyPalette(_palette.copyWith(name: trimmed), recordHistory: true);
  }

  void setMode(HarmonyMode mode) {
    if (mode == _palette.mode) return;
    final generated = ColorEngine.generatePalette(
      _palette.baseColor,
      mode,
      _palette.lockedColors,
    );
    _applyPalette(
      _palette.copyWith(
        mode: mode,
        colors: generated,
      ),
    );
    _hapticLight();
  }

  void setBaseColor(String hex, {bool regenerate = true}) {
    if (ColorEngine.parseHexColor(hex) == null) return;
    final norm = ColorEngine.normalizeHex(hex);
    if (regenerate) {
      final generated = ColorEngine.generatePalette(
        norm,
        _palette.mode,
        _palette.lockedColors,
      );
      _applyPalette(_palette.copyWith(baseColor: norm, colors: generated));
    } else {
      _applyPalette(_palette.copyWith(baseColor: norm));
    }
    showToast(strings.t('toastBaseSet'));
    _hapticLight();
  }

  void generateRandom() {
    final seed = ColorEngine.randomPleasantHex();
    final generated = ColorEngine.generatePalette(
      seed,
      _palette.mode,
      _palette.lockedColors,
    );
    _applyPalette(_palette.copyWith(baseColor: seed, colors: generated));
    showToast(strings.t('toastGenerated'));
    _hapticMedium();
  }

  void regenerateFromBase() {
    final generated = ColorEngine.generatePalette(
      _palette.baseColor,
      _palette.mode,
      _palette.lockedColors,
    );
    _applyPalette(_palette.copyWith(colors: generated));
    showToast(strings.t('toastGenerated'));
    _hapticLight();
  }

  void updateSwatchColor(
    int index,
    String hex, {
    bool recordHistory = true,
  }) {
    if (index < 0 || index >= _palette.colors.length) return;
    if (ColorEngine.parseHexColor(hex) == null) return;
    final norm = ColorEngine.normalizeHex(hex);
    final nextColors = List<String>.from(_palette.colors);
    final nextLocks = List<String?>.from(_palette.lockedColors);
    nextColors[index] = norm;
    if (nextLocks[index] != null && nextLocks[index]!.isNotEmpty) {
      nextLocks[index] = norm;
    }
    _applyPalette(
      _palette.copyWith(colors: nextColors, lockedColors: nextLocks),
      recordHistory: recordHistory,
    );
  }

  void toggleLock(int index) {
    if (index < 0 || index >= _palette.colors.length) return;
    final nextLocks = List<String?>.from(_palette.lockedColors);
    final locking = nextLocks[index] == null || nextLocks[index]!.isEmpty;
    nextLocks[index] = locking ? _palette.colors[index] : null;
    _applyPalette(_palette.copyWith(lockedColors: nextLocks));
    showToast(strings.t(locking ? 'toastLocked' : 'toastUnlocked'));
    _hapticLight();
  }

  void toggleLockAll() {
    final shouldUnlock = allLocked;
    final nextLocks = shouldUnlock
        ? List<String?>.filled(_palette.colors.length, null)
        : List<String?>.from(_palette.colors);
    _applyPalette(_palette.copyWith(lockedColors: nextLocks));
    showToast(strings.t(shouldUnlock ? 'toastAllUnlocked' : 'toastAllLocked'));
    _hapticMedium();
  }

  void addSwatch({String? hex, int? afterIndex}) {
    if (_palette.colors.length >= maxSwatches) {
      showToast(strings.t('toastMaxColors'));
      return;
    }
    final nextColors = List<String>.from(_palette.colors);
    final nextLocks = List<String?>.from(_palette.lockedColors);

    if (afterIndex != null && afterIndex >= 0 && afterIndex < nextColors.length - 1) {
      final inserted = hex != null && ColorEngine.parseHexColor(hex) != null
          ? ColorEngine.normalizeHex(hex)
          : ColorEngine.interpolateOklabHex(
              nextColors[afterIndex],
              nextColors[afterIndex + 1],
              0.5,
            );
      nextColors.insert(afterIndex + 1, inserted);
      nextLocks.insert(afterIndex + 1, null);
      _focusedIndex = afterIndex + 1;
      _applyPalette(_palette.copyWith(colors: nextColors, lockedColors: nextLocks));
      showToast(strings.t('toastMidInserted'));
    } else {
      final last = nextColors.last;
      final added = hex != null && ColorEngine.parseHexColor(hex) != null
          ? ColorEngine.normalizeHex(hex)
          : ColorEngine.interpolateOklabHex(last, '#F4F1EA', 0.35);
      nextColors.add(added);
      nextLocks.add(null);
      _focusedIndex = nextColors.length - 1;
      _applyPalette(_palette.copyWith(colors: nextColors, lockedColors: nextLocks));
    }
    _hapticLight();
  }

  void removeSwatch(int index) {
    if (_palette.colors.length <= minSwatches) {
      showToast(strings.t('toastMinColors'));
      return;
    }
    if (index < 0 || index >= _palette.colors.length) return;
    final nextColors = List<String>.from(_palette.colors)..removeAt(index);
    final nextLocks = List<String?>.from(_palette.lockedColors)..removeAt(index);
    _focusedIndex = math.min(_focusedIndex, nextColors.length - 1);
    _applyPalette(_palette.copyWith(colors: nextColors, lockedColors: nextLocks));
    _hapticLight();
  }

  void reorderSwatch(int oldIndex, int newIndex) {
    final len = _palette.colors.length;
    if (oldIndex < 0 || oldIndex >= len) return;
    final target = newIndex.clamp(0, len - 1);
    if (oldIndex == target) return;

    final nextColors = List<String>.from(_palette.colors);
    final nextLocks = List<String?>.from(_palette.lockedColors);
    final movedColor = nextColors.removeAt(oldIndex);
    final movedLock = nextLocks.removeAt(oldIndex);
    nextColors.insert(target, movedColor);
    nextLocks.insert(target, movedLock);
    _focusedIndex = target;
    _applyPalette(_palette.copyWith(colors: nextColors, lockedColors: nextLocks));
    _hapticLight();
  }

  void reverseSwatches() {
    final nextColors = _palette.colors.reversed.toList();
    final nextLocks = _palette.lockedColors.reversed.toList();
    _focusedIndex = (_palette.colors.length - 1 - _focusedIndex)
        .clamp(0, math.max(0, nextColors.length - 1));
    _applyPalette(_palette.copyWith(colors: nextColors, lockedColors: nextLocks));
    showToast(strings.t('toastReversed'));
    _hapticLight();
  }

  void undo() {
    if (!canUndo) return;
    _historyIndex -= 1;
    final snap = _history[_historyIndex];
    _palette = snap;
    _focusedIndex = _focusedIndex.clamp(0, math.max(0, _palette.colors.length - 1));
    _persistCurrent();
    _syncWidgetSafely();
    _hapticLight();
    notifyListeners();
  }

  void redo() {
    if (!canRedo) return;
    _historyIndex += 1;
    final snap = _history[_historyIndex];
    _palette = snap;
    _focusedIndex = _focusedIndex.clamp(0, math.max(0, _palette.colors.length - 1));
    _persistCurrent();
    _syncWidgetSafely();
    _hapticLight();
    notifyListeners();
  }

  void setSelectedPair(String fg, String bg) {
    if (ColorEngine.parseHexColor(fg) == null || ColorEngine.parseHexColor(bg) == null) {
      return;
    }
    _selectedPairFg = ColorEngine.normalizeHex(fg);
    _selectedPairBg = ColorEngine.normalizeHex(bg);
    notifyListeners();
  }

  static String _newLibraryId() {
    final stamp = DateTime.now().millisecondsSinceEpoch;
    final suffix = _rng.nextInt(0x10000).toRadixString(36).padLeft(4, '0');
    return 'lib_${stamp}_$suffix';
  }

  Future<void> saveToLibrary({String? name}) async {
    final label = (name ?? _palette.name).trim();
    final entry = _palette.copyWith(
      id: _newLibraryId(),
      name: label.isEmpty ? strings.t('paletteNamePlaceholder') : label,
      updatedAt: DateTime.now().toUtc(),
      clearTag: true,
    );
    _library = [entry, ..._library];
    await _persistLibrary();
    showToast(strings.t('toastSaved'));
    _hapticSuccess();
    notifyListeners();
  }

  Future<void> renameInLibrary(String id, String newName) async {
    final trimmed = newName.trim();
    if (trimmed.isEmpty) return;
    final idx = _library.indexWhere((p) => p.id == id);
    if (idx == -1) return;
    final updated = List<PaletteModel>.from(_library);
    updated[idx] = updated[idx].copyWith(
      name: trimmed,
      updatedAt: DateTime.now().toUtc(),
    );
    _library = updated;
    await _persistLibrary();
    showToast(strings.t('toastRenamed'));
    notifyListeners();
  }

  Future<void> duplicateInLibrary(String id) async {
    final idx = _library.indexWhere((p) => p.id == id);
    if (idx == -1) return;
    final source = _library[idx];
    final copy = source.copyWith(
      id: _newLibraryId(),
      name: '${source.name} (2)',
      updatedAt: DateTime.now().toUtc(),
    );
    _library = [copy, ..._library];
    await _persistLibrary();
    showToast(strings.t('toastDuplicated'));
    notifyListeners();
  }

  Future<void> deleteFromLibrary(String id) async {
    final next = _library.where((p) => p.id != id).toList();
    if (next.length == _library.length) return;
    _library = next;
    await _persistLibrary();
    showToast(strings.t('toastDeleted'));
    notifyListeners();
  }

  void loadFromLibrary(PaletteModel presetOrSaved, {bool isPreset = false}) {
    _applyPalette(
      presetOrSaved.copyWith(
        id: 'palette-current',
        lockedColors: List<String?>.filled(presetOrSaved.colors.length, null),
      ),
    );
    showToast(strings.t(isPreset ? 'toastPresetApplied' : 'toastLoaded'));
    _hapticSuccess();
  }

  bool importFromText(String text) {
    final parsed = MoodinfiniteBridge.parseIncomingPaletteText(text);
    if (parsed == null) {
      showToast(strings.t('toastImportError'));
      return false;
    }
    _applyPalette(parsed.copyWith(id: 'palette-current'));
    showToast(strings.t('toastImported'));
    _hapticSuccess();
    return true;
  }

  bool importFromUri(Uri uri) {
    final parsed = MoodinfiniteBridge.parseDeepLinkUri(uri);
    if (parsed == null) return false;
    _applyPalette(parsed.copyWith(id: 'palette-current'));
    showToast(strings.t('toastReceivedLink'));
    _hapticSuccess();
    return true;
  }

  void applyExtractedPins(List<SamplePin> pins, {String? name}) {
    final colors = pins
        .map((p) => ColorEngine.normalizeHex(p.hex))
        .take(maxSwatches)
        .toList();
    if (colors.length < minSwatches) return;
    final mid = colors[colors.length ~/ 2];
    _applyPalette(
      PaletteModel(
        id: 'palette-current',
        name: (name ?? '').trim().isNotEmpty ? name!.trim() : _palette.name,
        mode: _palette.mode,
        baseColor: mid,
        colors: colors,
        lockedColors: List<String?>.filled(colors.length, null),
        updatedAt: DateTime.now().toUtc(),
      ),
    );
    showToast(strings.t('toastExtracted'));
    _hapticSuccess();
  }

  void applyHarmonyFromColor(String hex, {HarmonyMode? mode}) {
    if (ColorEngine.parseHexColor(hex) == null) return;
    final norm = ColorEngine.normalizeHex(hex);
    final nextMode = mode ?? _palette.mode;
    final colors = ColorEngine.generatePalette(norm, nextMode, null);
    _applyPalette(
      _palette.copyWith(
        mode: nextMode,
        baseColor: norm,
        colors: colors,
        lockedColors: List<String?>.filled(colors.length, null),
      ),
    );
    showToast(strings.t('toastGenerated'));
    _hapticSuccess();
  }

  Future<void> setLangPref(String pref, {Locale? deviceLocale}) async {
    if (pref != 'auto' && pref != 'es' && pref != 'en') return;
    _langPref = pref;
    _effectiveLang = _resolveLang(pref, deviceLocale);
    await _persistPrefs();
    notifyListeners();
  }

  Future<void> setDisplayFormat(ColorDisplayFormat format) async {
    if (format == _displayFormat) return;
    _displayFormat = format;
    await _persistPrefs();
    notifyListeners();
  }

  Future<void> setHapticsEnabled(bool enabled) async {
    if (enabled == _hapticsEnabled) return;
    _hapticsEnabled = enabled;
    _applyNativeHapticsPref();
    await _persistPrefs();
    notifyListeners();
  }

  void setPendingSharedImage(String? path) {
    if (path == _pendingSharedImagePath) return;
    _pendingSharedImagePath = path;
    notifyListeners();
  }

  String? consumePendingSharedImage() {
    final path = _pendingSharedImagePath;
    if (path == null) return null;
    _pendingSharedImagePath = null;
    notifyListeners();
    return path;
  }

  void setActiveTab(int index) {
    if (index == _activeTabIndex) return;
    _activeTabIndex = index;
    notifyListeners();
  }

  Future<bool> pinToAndroidWidget() async {
    try {
      final ok = await NativeBridge.instance.requestPinHomeWidget(_palette);
      showToast(strings.t(ok ? 'toastWidgetPinned' : 'toastWidgetUnavailable'));
      if (ok) _hapticSuccess();
      return ok;
    } on MissingPluginException {
      showToast(strings.t('toastWidgetUnavailable'));
      return false;
    } catch (_) {
      showToast(strings.t('toastWidgetUnavailable'));
      return false;
    }
  }
}
