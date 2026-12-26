import 'dart:ui' show Locale;

import 'package:flutter_test/flutter_test.dart';
import 'package:moodtone/core/models.dart';
import 'package:moodtone/core/moodinfinite_bridge.dart';
import 'package:moodtone/core/presets.dart';
import 'package:moodtone/state/palette_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('initializes with Arena & Silicio and resolves device locale', () async {
    final ctrl = PaletteController();
    await ctrl.init(deviceLocale: const Locale('en', 'US'));
    expect(ctrl.initialized, isTrue);
    expect(ctrl.palette.colors, CURATED_PRESETS.first.colors);
    expect(ctrl.langPref, 'auto');
    expect(ctrl.effectiveLang, 'en');
    expect(ctrl.canUndo, isFalse);
    expect(ctrl.canRedo, isFalse);
  });

  test('supports undo/redo capped at 50 steps, lock/unlock, add/remove/reorder/reverse', () async {
    final ctrl = PaletteController();
    await ctrl.init(deviceLocale: const Locale('es', 'AR'));
    expect(ctrl.effectiveLang, 'es');

    final initialColors = List<String>.from(ctrl.palette.colors);
    ctrl.toggleLock(2);
    expect(ctrl.anyLocked, isTrue);
    expect(ctrl.allLocked, isFalse);

    ctrl.setMode(HarmonyMode.triadic);
    expect(ctrl.palette.colors[2], initialColors[2]);
    expect(ctrl.canUndo, isTrue);

    ctrl.undo();
    expect(ctrl.palette.mode, HarmonyMode.shades);
    expect(ctrl.canRedo, isTrue);

    ctrl.redo();
    expect(ctrl.palette.mode, HarmonyMode.triadic);

    ctrl.addSwatch(afterIndex: 1);
    expect(ctrl.palette.colors, hasLength(6));

    final beforeReverse = List<String>.from(ctrl.palette.colors);
    ctrl.reverseSwatches();
    expect(ctrl.palette.colors, equals(beforeReverse.reversed.toList()));

    ctrl.reorderSwatch(0, 2);
    expect(ctrl.palette.colors, hasLength(6));

    ctrl.removeSwatch(0);
    expect(ctrl.palette.colors, hasLength(5));

    ctrl.toggleLockAll();
    expect(ctrl.allLocked, isTrue);
    ctrl.toggleLockAll();
    expect(ctrl.anyLocked, isFalse);

    for (var i = 0; i < 60; i++) {
      ctrl.generateRandom();
    }
    expect(ctrl.history.length, PaletteController.maxHistory);
  });

  test('persists library CRUD, prefs, and imports from text & URI', () async {
    final ctrl = PaletteController();
    await ctrl.init(deviceLocale: const Locale('es', 'AR'));

    await ctrl.saveToLibrary(name: 'Prueba Uno');
    expect(ctrl.library, hasLength(1));
    final savedId = ctrl.library.first.id;

    await ctrl.renameInLibrary(savedId, 'Prueba Editada');
    expect(ctrl.library.first.name, 'Prueba Editada');

    await ctrl.duplicateInLibrary(savedId);
    expect(ctrl.library, hasLength(2));

    await ctrl.deleteFromLibrary(savedId);
    expect(ctrl.library, hasLength(1));

    await ctrl.setLangPref('en');
    await ctrl.setDisplayFormat(ColorDisplayFormat.hex);
    await ctrl.setHapticsEnabled(false);
    ctrl.setPendingSharedImage('/tmp/test.png');
    expect(ctrl.consumePendingSharedImage(), '/tmp/test.png');
    expect(ctrl.consumePendingSharedImage(), isNull);

    final imported = ctrl.importFromText('#121110, #D4A359, #2589BD');
    expect(imported, isTrue);
    expect(ctrl.palette.colors, ['#121110', '#D4A359', '#2589BD']);

    final link = MoodinfiniteBridge.buildMoodtoneShareUrl(CURATED_PRESETS[1]);
    expect(ctrl.importFromUri(Uri.parse(link)), isTrue);
    expect(ctrl.palette.name, CURATED_PRESETS[1].name);

    // Reload fresh controller to verify SharedPreferences persistence
    final ctrl2 = PaletteController();
    await ctrl2.init(deviceLocale: const Locale('es', 'AR'));
    expect(ctrl2.effectiveLang, 'en');
    expect(ctrl2.displayFormat, ColorDisplayFormat.hex);
    expect(ctrl2.hapticsEnabled, isFalse);
    expect(ctrl2.library, hasLength(1));
    expect(ctrl2.palette.colors, CURATED_PRESETS[1].colors);
  });
}
