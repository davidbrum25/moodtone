import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:moodtone/app.dart';
import 'package:moodtone/core/models.dart';
import 'package:moodtone/core/presets.dart';
import 'package:moodtone/screens/camera_screen.dart';
import 'package:moodtone/screens/export_screen.dart';
import 'package:moodtone/screens/inspect_screen.dart';
import 'package:moodtone/screens/library_screen.dart';
import 'package:moodtone/screens/studio_screen.dart';
import 'package:moodtone/state/palette_controller.dart';
import 'package:moodtone/widgets/contrast_matrix_view.dart';
import 'package:moodtone/widgets/cvd_simulator_view.dart';
import 'package:moodtone/widgets/mode_picker_sheet.dart';
import 'package:moodtone/widgets/preview_mockups_view.dart';
import 'package:moodtone/widgets/settings_sheet.dart';
import 'package:moodtone/widgets/tonal_ramp_view.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<PaletteController> _createController({
  Locale deviceLocale = const Locale('es', 'AR'),
  String? langPref,
}) async {
  SharedPreferences.setMockInitialValues({});
  final controller = PaletteController();
  await controller.init(deviceLocale: deviceLocale);
  if (langPref != null) {
    await controller.setLangPref(langPref, deviceLocale: deviceLocale);
  }
  return controller;
}

void _setViewport(WidgetTester tester, Size logicalSize, double dpr) {
  tester.view.physicalSize = logicalSize * dpr;
  tester.view.devicePixelRatio = dpr;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

Future<void> _pumpFrames(WidgetTester tester, [int count = 6]) async {
  for (var i = 0; i < count; i++) {
    await tester.pump(const Duration(milliseconds: 60));
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('Phone 390x844 boots Studio cleanly with zero overflow', (
    tester,
  ) async {
    _setViewport(tester, const Size(390, 844), 2.0);
    final controller = await _createController();
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      MoodtoneApp(controller: controller, demoMode: true),
    );
    await _pumpFrames(tester, 8);

    expect(find.byType(StudioScreen), findsOneWidget);
    expect(find.text('Arena & Silicio'), findsOneWidget);
    expect(find.text(controller.strings.navStudio), findsOneWidget);
    expect(find.text(controller.strings.navCapture), findsOneWidget);
    expect(find.text(controller.strings.navInspect), findsOneWidget);
    expect(find.text(controller.strings.navLibrary), findsOneWidget);
    expect(find.text(controller.strings.navExport), findsOneWidget);
    expect(find.byType(NavigationRail), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Tablet/Foldable 960x844 renders NavigationRail dual-pane cleanly', (
    tester,
  ) async {
    _setViewport(tester, const Size(960, 844), 2.0);
    final controller = await _createController();
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      MoodtoneApp(controller: controller, demoMode: true),
    );
    await _pumpFrames(tester, 8);

    // Tab 0 renders NavigationRail + expanded Studio.
    expect(find.byType(NavigationRail), findsOneWidget);
    expect(find.byType(StudioScreen), findsOneWidget);

    // Tab 2 renders NavigationRail + dual-pane (Studio + InspectScreen).
    controller.setActiveTab(2);
    await _pumpFrames(tester, 8);
    expect(find.byType(StudioScreen), findsOneWidget);
    expect(find.byType(InspectScreen), findsOneWidget);

    // Tab 1 renders dual-pane (Studio + CameraScreen in demoMode).
    controller.setActiveTab(1);
    await _pumpFrames(tester, 6);
    expect(find.byType(StudioScreen), findsOneWidget);
    expect(find.byType(CameraScreen), findsOneWidget);

    // Tab 3 (Library) and Tab 4 (Export) dual-pane.
    controller.setActiveTab(3);
    await _pumpFrames(tester, 6);
    expect(find.byType(StudioScreen), findsOneWidget);
    expect(find.byType(LibraryScreen), findsOneWidget);

    controller.setActiveTab(4);
    await _pumpFrames(tester, 6);
    expect(find.byType(StudioScreen), findsOneWidget);
    expect(find.byType(ExportScreen), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Harmony switch, lock + generate preserves locked swatch, undo/redo work', (
    tester,
  ) async {
    _setViewport(tester, const Size(390, 844), 2.0);
    final controller = await _createController();
    addTearDown(controller.dispose);

    final initialColors = List<String>.from(controller.palette.colors);
    expect(controller.palette.mode, HarmonyMode.shades);

    await tester.pumpWidget(
      MoodtoneApp(controller: controller, demoMode: true),
    );
    await _pumpFrames(tester, 6);

    // 1. Open ModePickerSheet and switch to Triadic.
    await tester.tap(find.text(controller.strings.modeLabel(HarmonyMode.shades)));
    await _pumpFrames(tester, 8);
    expect(find.byType(ModePickerSheet), findsOneWidget);

    final triadicLabel = controller.strings.modeLabel(HarmonyMode.triadic);
    await tester.tap(find.text(triadicLabel));
    await _pumpFrames(tester, 8);
    expect(controller.palette.mode, HarmonyMode.triadic);
    expect(controller.palette.colors, isNot(equals(initialColors)));

    // 2. Lock the first swatch and press Generate.
    final lockedHexBefore = controller.palette.colors[0];
    await tester.tap(find.byTooltip(controller.strings.t('lockBtn')).first);
    await _pumpFrames(tester, 4);
    expect(controller.palette.lockedColors[0], equals(lockedHexBefore));

    final beforeGenerate = List<String>.from(controller.palette.colors);
    await tester.tap(find.text(controller.strings.generateBtn));
    await _pumpFrames(tester, 6);
    final afterGenerate = List<String>.from(controller.palette.colors);

    // Locked swatch MUST stay unchanged!
    expect(afterGenerate[0], equals(lockedHexBefore));
    expect(afterGenerate, isNot(equals(beforeGenerate)));

    // 3. Undo and Redo via top bar icons.
    expect(controller.canUndo, isTrue);
    await tester.tap(find.byTooltip(controller.strings.undoTitle));
    await _pumpFrames(tester, 4);
    expect(controller.palette.colors, equals(beforeGenerate));
    expect(controller.canRedo, isTrue);

    await tester.tap(find.byTooltip(controller.strings.redoTitle));
    await _pumpFrames(tester, 4);
    expect(controller.palette.colors, equals(afterGenerate));
    expect(tester.takeException(), isNull);
  });

  testWidgets('Navigates across all 5 tabs and all 4 Inspect sub-tabs with zero overflow', (
    tester,
  ) async {
    _setViewport(tester, const Size(390, 844), 2.0);
    final controller = await _createController();
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      MoodtoneApp(controller: controller, demoMode: true),
    );
    await _pumpFrames(tester, 6);

    // Camera tab (demoMode live + switch to photo extractor).
    await tester.tap(find.text(controller.strings.navCapture));
    await _pumpFrames(tester, 6);
    expect(find.byType(CameraScreen), findsOneWidget);

    await tester.tap(find.text(controller.strings.t('captureTabPhoto')));
    await _pumpFrames(tester, 6);
    // Allow brief decode ticks without blocking forever.
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 400)));
    await _pumpFrames(tester, 6);

    // Inspect tab + all 4 sub-tabs (Contrast, Preview, CVD, Tonal ramp).
    await tester.tap(find.text(controller.strings.navInspect));
    await _pumpFrames(tester, 8);
    expect(find.byType(InspectScreen), findsOneWidget);
    expect(find.byType(ContrastMatrixView), findsOneWidget);

    final previewPill = find.text('Vista previa');
    await tester.ensureVisible(previewPill);
    await tester.tap(previewPill);
    await _pumpFrames(tester, 6);
    expect(find.byType(PreviewMockupsView), findsOneWidget);

    final cvdPill = find.text('Daltonismo');
    await tester.ensureVisible(cvdPill);
    await tester.tap(cvdPill);
    await _pumpFrames(tester, 6);
    expect(find.byType(CvdSimulatorView), findsOneWidget);

    final rampPill = find.text('Rampa tonal');
    await tester.ensureVisible(rampPill);
    await tester.tap(rampPill);
    await _pumpFrames(tester, 6);
    expect(find.byType(TonalRampView), findsOneWidget);

    // Library tab.
    await tester.tap(find.text(controller.strings.navLibrary));
    await _pumpFrames(tester, 8);
    expect(find.byType(LibraryScreen), findsOneWidget);
    expect(find.text('Bauhaus Archivo'), findsOneWidget);
    expect(CURATED_PRESETS.length, 11);

    // Export tab.
    await tester.tap(find.text(controller.strings.navExport));
    await _pumpFrames(tester, 8);
    expect(find.byType(ExportScreen), findsOneWidget);
    expect(find.text('Tailwind v4'), findsOneWidget);

    // Back to Studio tab.
    await tester.tap(find.text(controller.strings.navStudio));
    await _pumpFrames(tester, 6);
    expect(find.byType(StudioScreen), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Saves palette to Library and toggles language ES <-> EN', (
    tester,
  ) async {
    _setViewport(tester, const Size(390, 844), 2.0);
    final controller = await _createController();
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      MoodtoneApp(controller: controller, demoMode: true),
    );
    await _pumpFrames(tester, 6);

    // Go to Library and save current palette under a custom name.
    await tester.tap(find.text(controller.strings.navLibrary));
    await _pumpFrames(tester, 6);
    expect(controller.library, isEmpty);

    final nameField = find.byType(TextField).first;
    await tester.enterText(nameField, 'Estudio Prueba');
    await _pumpFrames(tester, 3);
    await tester.tap(find.text(controller.strings.saveBtn));
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 80)));
    await _pumpFrames(tester, 6);

    expect(controller.library, hasLength(1));
    expect(controller.library.first.name, 'Estudio Prueba');
    expect(find.text('Estudio Prueba'), findsWidgets);

    // Switch back to Studio, open SettingsSheet, toggle ES -> EN -> ES.
    await tester.tap(find.text(controller.strings.navStudio));
    await _pumpFrames(tester, 6);

    await tester.tap(find.byTooltip(controller.strings.settingsTitle));
    await _pumpFrames(tester, 8);
    expect(find.byType(SettingsSheet), findsOneWidget);
    expect(controller.effectiveLang, 'es');

    await tester.tap(find.text('EN'));
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 60)));
    await _pumpFrames(tester, 6);
    expect(controller.effectiveLang, 'en');
    expect(find.text('Settings'), findsOneWidget);

    await tester.tap(find.text('ES'));
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 60)));
    await _pumpFrames(tester, 6);
    expect(controller.effectiveLang, 'es');
    expect(find.text('Ajustes'), findsOneWidget);

    // Close settings sheet.
    await tester.tap(find.byTooltip(controller.strings.close));
    await _pumpFrames(tester, 6);
    expect(tester.takeException(), isNull);
  });
}
