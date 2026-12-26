import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:moodtone/core/color_engine.dart';
import 'package:moodtone/core/exporters.dart';
import 'package:moodtone/core/image_quantizer.dart';
import 'package:moodtone/core/models.dart';
import 'package:moodtone/core/moodinfinite_bridge.dart';
import 'package:moodtone/core/presets.dart';
import 'package:moodtone/l10n/app_strings.dart';

void main() {
  const arena = PaletteModel(
    id: 'preset-arena-silicio',
    name: 'Arena & Silicio',
    tag: 'BRUSAN',
    mode: HarmonyMode.shades,
    baseColor: '#D4A359',
    colors: ['#121110', '#24201B', '#D4A359', '#2589BD', '#F4F1EA'],
    lockedColors: [null, null, null, null, null],
  );

  group('APCA-W3 0.0.98G-4g contrast', () {
    test('matches canonical BoW and WoB extremes', () {
      final bow = ColorEngine.apcaContrast('#000000', '#FFFFFF');
      final wob = ColorEngine.apcaContrast('#FFFFFF', '#000000');
      expect(bow, closeTo(106.04, 0.05));
      expect(wob, closeTo(-107.88, 0.05));
    });

    test('returns 0 for identical or sub-threshold pairs', () {
      expect(ColorEngine.apcaContrast('#D4A359', '#D4A359'), equals(0.0));
      expect(ColorEngine.apcaContrast('#808080', '#828282'), equals(0.0));
      expect(ColorEngine.apcaContrast('invalid', '#FFFFFF'), equals(0.0));
    });

    test('assigns positive Lc for dark-on-light and negative Lc for light-on-dark', () {
      final darkOnLight = ColorEngine.apcaContrast('#121110', '#F4F1EA');
      final lightOnDark = ColorEngine.apcaContrast('#F4F1EA', '#121110');
      final goldOnDark = ColorEngine.apcaContrast('#D4A359', '#121110');
      expect(darkOnLight, greaterThan(90));
      expect(lightOnDark, lessThan(-90));
      expect(goldOnDark, lessThan(-50));
    });
  });

  group('ColorEngine core utilities', () {
    test('formats all 5 ColorDisplayFormat options', () {
      expect(ColorEngine.formatColorValue('#D4A359', ColorDisplayFormat.hex), '#D4A359');
      expect(ColorEngine.formatColorValue('#D4A359', ColorDisplayFormat.rgb), '212, 163, 89');
      expect(ColorEngine.formatColorValue('#D4A359', ColorDisplayFormat.hsl), '36° 59% 59%');
      expect(ColorEngine.formatColorValue('#D4A359', ColorDisplayFormat.oklch), '75% 0.109 76°');
      expect(ColorEngine.formatColorValue('#D4A359', ColorDisplayFormat.cmyk), '0, 23, 58, 17');
    });

    test('generates monotonic OKLCH tonal ramps with clamped step count', () {
      final ramp = ColorEngine.generateTonalRamp('#D4A359', 9);
      expect(ramp, hasLength(9));
      for (var i = 0; i < ramp.length - 1; i++) {
        final l0 = ColorEngine.hexToOklab(ramp[i]).L;
        final l1 = ColorEngine.hexToOklab(ramp[i + 1]).L;
        expect(l1, greaterThan(l0));
      }
      expect(ColorEngine.generateTonalRamp('#D4A359', 1), hasLength(3));
      expect(ColorEngine.generateTonalRamp('#D4A359', 99), hasLength(13));
    });

    test('detects CVD collisions when swatches collapse under deuteranopia', () {
      final collisions = ColorEngine.findCvdCollisions(
        ['#C24B3B', '#88682B', '#121110', '#F4F1EA'],
        CvdType.deuteranopia,
        threshold: 0.12,
      );
      expect(collisions, isNotEmpty);
      expect(collisions.first.a, 0);
      expect(collisions.first.b, 1);
      expect(
        ColorEngine.findCvdCollisions(['#C24B3B', '#88682B'], CvdType.normal),
        isEmpty,
      );
    });

    test('randomPleasantHex returns valid uppercase 6-digit hex', () {
      for (var i = 0; i < 20; i++) {
        final hex = ColorEngine.randomPleasantHex();
        expect(hex, matches(RegExp(r'^#[0-9A-F]{6}$')));
      }
    });
  });

  group('PaletteExporters', () {
    test('buildAseBinary produces valid ASEF v1.0 header and exact byte length', () {
      final bytes = PaletteExporters.buildAseBinary(arena.colors);
      expect(ascii.decode(bytes.sublist(0, 4)), 'ASEF');
      final view = ByteData.sublistView(bytes);
      expect(view.getUint16(4, Endian.big), 1);
      expect(view.getUint16(6, Endian.big), 0);
      expect(view.getUint32(8, Endian.big), 5);
      // 12 byte header + 5 * (6 byte block header + 38 byte body for "Swatch N\0")
      expect(bytes.length, 12 + 5 * 44);
    });

    test('buildDartFlutterTokens emits valid Color constants', () {
      final code = PaletteExporters.buildDartFlutterTokens(arena.colors, arena.name);
      expect(code, contains('abstract final class ArenaSilicioPalette'));
      expect(code, contains('Color(0xFF121110)'));
      expect(code, contains('Color(0xFFD4A359)'));
      expect(code, contains('Color(0xFFF4F1EA)'));
    });

    test('renderSpecimenPng renders valid full specimen and strip PNG bytes', () async {
      final fullPng = await PaletteExporters.renderSpecimenPng(
        arena,
        width: 960,
        height: 540,
      );
      expect(fullPng.length, greaterThan(1000));
      expect(fullPng.sublist(0, 8), equals([137, 80, 78, 71, 13, 10, 26, 10]));

      final stripPng = await PaletteExporters.renderSpecimenPng(
        arena,
        stripOnly: true,
        width: 960,
        height: 540,
      );
      expect(stripPng.length, greaterThan(500));
      expect(stripPng.sublist(0, 8), equals([137, 80, 78, 71, 13, 10, 26, 10]));
    });
  });

  group('MoodinfiniteBridge', () {
    test('round-trips node and swatch box clipboard payloads', () {
      final nodePayload = MoodinfiniteBridge.buildMoodinfiniteClipboardPayload(arena);
      expect(nodePayload, isNotNull);
      expect(nodePayload!['type'], 'moodinfinite-items');
      final parsedNode = MoodinfiniteBridge.parseIncomingPaletteText(jsonEncode(nodePayload));
      expect(parsedNode, isNotNull);
      expect(parsedNode!.colors, arena.colors);
      expect(parsedNode.mode, arena.mode);

      final boxPayload = MoodinfiniteBridge.buildMoodinfiniteClipboardPayload(
        arena,
        as: 'swatches',
      );
      final parsedBoxes = MoodinfiniteBridge.parseIncomingPaletteText(jsonEncode(boxPayload));
      expect(parsedBoxes, isNotNull);
      expect(parsedBoxes!.name, 'Desde Moodinfinite');
      expect(parsedBoxes.colors, arena.colors);
    });

    test('parses file, W3C tokens, raw array, CSS list, and URLs', () {
      final fileJson = jsonEncode(MoodinfiniteBridge.buildMoodtoneFilePayload(arena));
      expect(MoodinfiniteBridge.parseIncomingPaletteText(fileJson)?.colors, arena.colors);

      final w3c = PaletteExporters.buildW3cTokensJson(arena.colors, arena.name);
      expect(MoodinfiniteBridge.parseIncomingPaletteText(w3c)?.colors, arena.colors);

      final css = PaletteExporters.buildCssTokens(arena.colors, arena.name);
      expect(MoodinfiniteBridge.parseIncomingPaletteText(css)?.colors, arena.colors);

      final arr = jsonEncode(['#112233', '#445566', '#778899']);
      expect(
        MoodinfiniteBridge.parseIncomingPaletteText(arr)?.colors,
        ['#112233', '#445566', '#778899'],
      );

      final importUrl = MoodinfiniteBridge.buildMoodinfiniteImportUrl(arena, as: 'node');
      expect(importUrl, startsWith('https://brusan.ar/moodinfinite/?importMoodtone='));
      expect(MoodinfiniteBridge.parseIncomingPaletteText(importUrl)?.name, arena.name);

      final shareUrl = MoodinfiniteBridge.buildMoodtoneShareUrl(arena);
      expect(shareUrl, startsWith('https://brusan.ar/moodtone/#palette='));
      expect(MoodinfiniteBridge.parseDeepLinkUri(Uri.parse(shareUrl))?.colors, arena.colors);
    });
  });

  group('ImageQuantizer', () {
    test('samples normalized coordinates with anti-noise averaging', () {
      final rgba = Uint8List.fromList([
        // 2x2 solid red/blue gradient
        200, 0, 0, 255, 220, 0, 0, 255,
        200, 0, 0, 255, 220, 0, 0, 255,
      ]);
      expect(
        ImageQuantizer.sampleHexAtNormalized(rgba, 2, 2, 0.5, 0.5, radius: 1),
        '#D20000',
      );
    });

    test('decodes encoded PNG bytes and extracts diverse pins', () async {
      final canvas = img.Image(width: 64, height: 64);
      img.fillRect(canvas, x1: 0, y1: 0, x2: 31, y2: 31, color: img.ColorRgb8(212, 163, 89));
      img.fillRect(canvas, x1: 32, y1: 0, x2: 63, y2: 31, color: img.ColorRgb8(37, 137, 189));
      img.fillRect(canvas, x1: 0, y1: 32, x2: 31, y2: 63, color: img.ColorRgb8(18, 17, 16));
      img.fillRect(canvas, x1: 32, y1: 32, x2: 63, y2: 63, color: img.ColorRgb8(200, 66, 43));
      final pngBytes = Uint8List.fromList(img.encodePng(canvas));

      final res = await ImageQuantizer.extractFromImageBytes(pngBytes, count: 4);
      expect(res.width, 64);
      expect(res.height, 64);
      expect(res.rgba.length, 64 * 64 * 4);
      expect(res.displayPngBytes.sublist(0, 8), [137, 80, 78, 71, 13, 10, 26, 10]);
      expect(res.pins, hasLength(4));
      final hexes = res.pins.map((p) => p.hex).toSet();
      expect(hexes, containsAll(['#D4A359', '#2589BD', '#121110', '#C8422B']));
    });

    test('samples YUV420 planar & semi-planar frames and BGRA frames', () {
      const w = 16;
      const h = 16;
      // Neutral mid-grey Y=128, U=128, V=128 -> #808080
      final y = Uint8List.fromList(List<int>.filled(w * h, 128));
      final u = Uint8List.fromList(List<int>.filled((w ~/ 2) * (h ~/ 2), 128));
      final v = Uint8List.fromList(List<int>.filled((w ~/ 2) * (h ~/ 2), 128));
      final yuvSample = ImageQuantizer.sampleYuv420Frame(
        yPlane: y,
        uPlane: u,
        vPlane: v,
        width: w,
        height: h,
        yRowStride: w,
        uvRowStride: w ~/ 2,
        uvPixelStride: 1,
        sensorOrientation: 90,
      );
      expect(yuvSample.centerHex, '#808080');
      expect(yuvSample.paletteHexes, hasLength(5));

      // Solid BGRA #D4A359 -> B=89, G=163, R=212, A=255
      final bgra = Uint8List(w * h * 4);
      for (var i = 0; i < w * h; i++) {
        bgra[i * 4] = 89;
        bgra[i * 4 + 1] = 163;
        bgra[i * 4 + 2] = 212;
        bgra[i * 4 + 3] = 255;
      }
      final bgraSample = ImageQuantizer.sampleBgraFrame(
        bytes: bgra,
        width: w,
        height: h,
        bytesPerRow: w * 4,
      );
      expect(bgraSample.centerHex, '#D4A359');
      expect(bgraSample.paletteHexes, hasLength(5));
    });
  });

  group('Presets & AppStrings', () {
    test('CURATED_PRESETS contains 11 valid Arena & Silicio + mobile presets', () {
      expect(CURATED_PRESETS, hasLength(11));
      final ids = CURATED_PRESETS.map((p) => p.id).toSet();
      expect(ids, containsAll([
        'preset-arena-silicio',
        'preset-bauhaus',
        'preset-hormigon',
        'preset-risografia',
        'preset-kodak',
        'preset-botanica',
        'preset-terracota',
        'preset-suiza',
        'preset-obsidiana-ambar',
        'preset-pampa-cobalto',
        'preset-estudio-grafito',
      ]));
      for (final p in CURATED_PRESETS) {
        expect(p.colors.length, greaterThanOrEqualTo(5));
        for (final c in p.colors) {
          expect(ColorEngine.parseHexColor(c), isNotNull);
        }
      }
    });

    test('AppStrings covers all 9 modes in Argentine ES and EN', () {
      for (final mode in HarmonyMode.values) {
        expect(AppStrings.es.modeLabel(mode), isNotEmpty);
        expect(AppStrings.es.modeDesc(mode), isNotEmpty);
        expect(AppStrings.en.modeLabel(mode), isNotEmpty);
        expect(AppStrings.en.modeDesc(mode), isNotEmpty);
      }
      // Spot-check Argentine tuteo phrasing
      expect(AppStrings.es.t('extractLead'), contains('Elegí'));
      expect(AppStrings.es.t('extractLead'), contains('arrastrá'));
      expect(AppStrings.es.t('cameraFreeze'), 'Congelar');
      expect(AppStrings.es.t('widgetDesc'), contains('Fijá'));
    });
  });
}
