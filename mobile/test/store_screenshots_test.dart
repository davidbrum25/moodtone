import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:moodtone/app.dart';
import 'package:moodtone/core/models.dart';
import 'package:moodtone/core/presets.dart';
import 'package:moodtone/screens/camera_screen.dart';
import 'package:moodtone/screens/inspect_screen.dart';
import 'package:moodtone/state/palette_controller.dart';
import 'package:moodtone/widgets/photo_extractor_view.dart';
import 'package:shared_preferences/shared_preferences.dart';

Directory _resolveOutDir() {
  final dir = Directory('${Directory.current.path}/../store/raw_captures');
  if (!dir.existsSync()) {
    dir.createSync(recursive: true);
  }
  return dir;
}

Future<void> _loadFontFamily(String family, List<String> assetPaths) async {
  final loader = FontLoader(family);
  for (final path in assetPaths) {
    final data = await rootBundle.load(path);
    loader.addFont(Future<ByteData>.value(data));
  }
  await loader.load();
}

Future<void> _loadFileFontFamily(String family, List<String> filePaths) async {
  final existing = filePaths.map(File.new).where((f) => f.existsSync()).toList();
  if (existing.isEmpty) return;
  final loader = FontLoader(family);
  for (final file in existing) {
    final bytes = await file.readAsBytes();
    loader.addFont(Future<ByteData>.value(ByteData.sublistView(bytes)));
  }
  await loader.load();
}

Future<void> _loadFonts() async {
  await _loadFontFamily('Outfit', const [
    'assets/fonts/Outfit-Bold.ttf',
    'assets/fonts/Outfit-Black.ttf',
  ]);
  await _loadFontFamily('PlusJakartaSans', const [
    'assets/fonts/PlusJakartaSans-Regular.ttf',
    'assets/fonts/PlusJakartaSans-SemiBold.ttf',
  ]);

  // Load MaterialIcons so Icon widgets render crisp vector glyphs instead of boxes.
  final flutterRoot = Platform.environment['FLUTTER_ROOT'];
  final iconCandidates = <String>[
    if (flutterRoot != null && flutterRoot.isNotEmpty)
      '$flutterRoot/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
    '/opt/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
  ];
  await _loadFileFontFamily('MaterialIcons', iconCandidates);

  // Load monospace font for code token previews on Export screen.
  await _loadFileFontFamily('monospace', const [
    '/usr/share/fonts/truetype/dejavu/DejaVuSansMono.ttf',
    '/usr/share/fonts/truetype/dejavu/DejaVuSansMono-Bold.ttf',
  ]);
}

Future<PaletteController> _createSeededController({
  ColorDisplayFormat format = ColorDisplayFormat.hex,
}) async {
  SharedPreferences.setMockInitialValues({});
  final controller = PaletteController();
  await controller.init(deviceLocale: const ui.Locale('es', 'AR'));
  await controller.setLangPref('es', deviceLocale: const ui.Locale('es', 'AR'));
  await controller.setDisplayFormat(format);
  controller.setPalette(
    CURATED_PRESETS.first, // Arena & Silicio: #121110, #24201B, #D4A359, #2589BD, #F4F1EA
    recordHistory: true,
    syncWidget: false,
  );
  controller.setFocusedIndex(2);
  return controller;
}

Future<void> _pumpFrames(WidgetTester tester, [int count = 8]) async {
  for (var i = 0; i < count; i++) {
    await tester.pump(const Duration(milliseconds: 50));
  }
}

Future<void> _precacheImages(WidgetTester tester) async {
  final imageElements = find.byType(Image).evaluate().toList();
  for (final element in imageElements) {
    final widget = element.widget as Image;
    await tester.runAsync(() async {
      await precacheImage(widget.image, element);
    });
  }
  await tester.pump(const Duration(milliseconds: 80));
}

Future<void> _waitForPhotoExtraction(WidgetTester tester) async {
  // Wait for rootBundle image load + package:image decode + pin extraction.
  for (var attempt = 0; attempt < 25; attempt++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 120)),
    );
    await tester.pump(const Duration(milliseconds: 60));
    final loading = find.byType(CircularProgressIndicator);
    if (find.byType(PhotoExtractorView).evaluate().isNotEmpty &&
        loading.evaluate().isEmpty &&
        find.byType(Image).evaluate().isNotEmpty) {
      break;
    }
  }
  await _precacheImages(tester);
  await _pumpFrames(tester, 10);
}

Future<void> _captureToFile(
  WidgetTester tester,
  GlobalKey boundaryKey,
  File outFile,
) async {
  await _precacheImages(tester);
  await tester.pump(const Duration(milliseconds: 80));
  final renderObject = boundaryKey.currentContext!.findRenderObject()!;
  final boundary = renderObject as RenderRepaintBoundary;
  final bytes = await tester.runAsync<Uint8List>(() async {
    final image = await boundary.toImage(
      pixelRatio: tester.view.devicePixelRatio,
    );
    try {
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      return byteData!.buffer.asUint8List();
    } finally {
      image.dispose();
    }
  });
  expect(bytes, isNotNull, reason: 'Failed to encode ${outFile.path}');
  await tester.runAsync(() => outFile.writeAsBytes(bytes!, flush: true));
}

Future<void> _mountApp(
  WidgetTester tester, {
  required GlobalKey boundaryKey,
  required PaletteController controller,
  required Size logicalSize,
  required double dpr,
}) async {
  tester.view.physicalSize = logicalSize * dpr;
  tester.view.devicePixelRatio = dpr;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  await tester.pumpWidget(
    RepaintBoundary(
      key: boundaryKey,
      child: MoodtoneApp(controller: controller, demoMode: true),
    ),
  );
  // Allow SVG assets & image caches to decode inside the real async zone.
  await tester.runAsync(
    () => Future<void>.delayed(const Duration(milliseconds: 180)),
  );
  await _pumpFrames(tester, 10);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory outDir;

  setUpAll(() async {
    outDir = _resolveOutDir();
    await _loadFonts();
  });

  testWidgets('Captures 01_studio.png (phone Arena & Silicio)', (tester) async {
    final key = GlobalKey();
    final ctrl = await _createSeededController(format: ColorDisplayFormat.hex);
    addTearDown(ctrl.dispose);

    await _mountApp(
      tester,
      boundaryKey: key,
      controller: ctrl,
      logicalSize: const Size(430, 932),
      dpr: 3.0,
    );

    await _captureToFile(tester, key, File('${outDir.path}/01_studio.png'));
  });

  testWidgets('Captures 02_camera_photo.png (photo extractor with 5 pins)', (
    tester,
  ) async {
    final key = GlobalKey();
    final ctrl = await _createSeededController(format: ColorDisplayFormat.hex);
    addTearDown(ctrl.dispose);

    await _mountApp(
      tester,
      boundaryKey: key,
      controller: ctrl,
      logicalSize: const Size(430, 932),
      dpr: 3.0,
    );

    ctrl.setActiveTab(1);
    await _pumpFrames(tester, 6);
    await tester.tap(find.text(ctrl.strings.t('captureTabPhoto')));
    await _waitForPhotoExtraction(tester);
    expect(find.byType(CameraScreen), findsOneWidget);

    await _captureToFile(
      tester,
      key,
      File('${outDir.path}/02_camera_photo.png'),
    );
  });

  testWidgets('Captures 03_contrast_apca.png (WCAG 2.1 + APCA Lc)', (
    tester,
  ) async {
    final key = GlobalKey();
    final ctrl = await _createSeededController(format: ColorDisplayFormat.hex);
    addTearDown(ctrl.dispose);

    await _mountApp(
      tester,
      boundaryKey: key,
      controller: ctrl,
      logicalSize: const Size(430, 932),
      dpr: 3.0,
    );

    ctrl.setActiveTab(2);
    await _pumpFrames(tester, 10);
    expect(find.byType(InspectScreen), findsOneWidget);

    await _captureToFile(
      tester,
      key,
      File('${outDir.path}/03_contrast_apca.png'),
    );
  });

  testWidgets('Captures 04_preview_cvd.png (editorial mockups & OKLab ribbon)', (
    tester,
  ) async {
    final key = GlobalKey();
    final ctrl = await _createSeededController(format: ColorDisplayFormat.hex);
    addTearDown(ctrl.dispose);

    await _mountApp(
      tester,
      boundaryKey: key,
      controller: ctrl,
      logicalSize: const Size(430, 932),
      dpr: 3.0,
    );

    ctrl.setActiveTab(2);
    await _pumpFrames(tester, 8);
    await tester.tap(find.text('Vista previa'));
    await _pumpFrames(tester, 10);

    await _captureToFile(
      tester,
      key,
      File('${outDir.path}/04_preview_cvd.png'),
    );
  });

  testWidgets('Captures 05_export_bridge.png (Moodinfinite bridge & tokens)', (
    tester,
  ) async {
    final key = GlobalKey();
    final ctrl = await _createSeededController(format: ColorDisplayFormat.hex);
    addTearDown(ctrl.dispose);

    await _mountApp(
      tester,
      boundaryKey: key,
      controller: ctrl,
      logicalSize: const Size(430, 932),
      dpr: 3.0,
    );

    ctrl.setActiveTab(4);
    await _pumpFrames(tester, 10);

    await _captureToFile(
      tester,
      key,
      File('${outDir.path}/05_export_bridge.png'),
    );
  });

  testWidgets('Captures 06_library.png (saved + 11 curated BRUSAN collections)', (
    tester,
  ) async {
    final key = GlobalKey();
    final ctrl = await _createSeededController(format: ColorDisplayFormat.hex);
    addTearDown(ctrl.dispose);

    // Seed two saved palettes so Library showcases the saved strip richly.
    ctrl.setPalette(CURATED_PRESETS[0], recordHistory: false, syncWidget: false);
    await ctrl.saveToLibrary(name: 'Arena Editorial');
    ctrl.setPalette(CURATED_PRESETS[1], recordHistory: false, syncWidget: false);
    await ctrl.saveToLibrary(name: 'Póster Bauhaus');
    ctrl.setPalette(CURATED_PRESETS[0], recordHistory: false, syncWidget: false);
    ctrl.clearToast();

    await _mountApp(
      tester,
      boundaryKey: key,
      controller: ctrl,
      logicalSize: const Size(430, 932),
      dpr: 3.0,
    );

    ctrl.setActiveTab(3);
    await _pumpFrames(tester, 10);

    await _captureToFile(tester, key, File('${outDir.path}/06_library.png'));
  });

  testWidgets('Captures 07_tablet_dual.png (dual-pane Studio + Photo Extractor)', (
    tester,
  ) async {
    final key = GlobalKey();
    final ctrl = await _createSeededController(format: ColorDisplayFormat.hex);
    addTearDown(ctrl.dispose);

    await _mountApp(
      tester,
      boundaryKey: key,
      controller: ctrl,
      logicalSize: const Size(1280, 800),
      dpr: 1.5,
    );

    ctrl.setActiveTab(1);
    await _pumpFrames(tester, 6);
    await tester.tap(find.text(ctrl.strings.t('captureTabPhoto')));
    await _waitForPhotoExtraction(tester);

    await _captureToFile(
      tester,
      key,
      File('${outDir.path}/07_tablet_dual.png'),
    );
  });

  testWidgets('Captures 08_tablet_inspect.png (dual-pane Studio + Lab WCAG/APCA)', (
    tester,
  ) async {
    final key = GlobalKey();
    final ctrl = await _createSeededController(format: ColorDisplayFormat.hex);
    addTearDown(ctrl.dispose);

    await _mountApp(
      tester,
      boundaryKey: key,
      controller: ctrl,
      logicalSize: const Size(1280, 800),
      dpr: 1.5,
    );

    ctrl.setActiveTab(2);
    await _pumpFrames(tester, 10);

    await _captureToFile(
      tester,
      key,
      File('${outDir.path}/08_tablet_inspect.png'),
    );
  });
}
