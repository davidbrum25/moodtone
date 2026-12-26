import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:moodtone/core/color_engine.dart';
import 'package:moodtone/core/exporters.dart';
import 'package:moodtone/core/image_quantizer.dart';
import 'package:moodtone/core/models.dart';
import 'package:moodtone/core/moodinfinite_bridge.dart';

/// Bit-for-bit parity tests against reference vectors captured directly from
/// `/home/antigravity/davidbrum25/moodtone/js/color-engine.js` and
/// `/home/antigravity/davidbrum25/moodtone/js/moodinfinite-bridge.js` via Node 22.
void main() {
  const referencePalettes = <String, Map<String, List<String>>>{
    '#000000': {
      'shades': ['#000000', '#1f1f1f', '#404040', '#808080', '#bfbfbf'],
      'tones': ['#000000', '#0a0a0a', '#000000', '#0a0a0a', '#000000'],
      'harmonies': ['#000000', '#0a0a0a', '#000000', '#0a0a0a', '#000000'],
      'complementary': ['#000000', '#0a0a0a', '#000000', '#0a0a0a', '#000000'],
      'split-complementary': ['#0d0d0d', '#000000', '#0a0a0a', '#000000', '#262626'],
      'triadic': ['#000000', '#262626', '#000000', '#262626', '#000000'],
      'tetradic': ['#000000', '#0a0a0a', '#000000', '#0a0a0a', '#1a1a1a'],
      'monochromatic': ['#211c1c', '#161313', '#000000', '#272121', '#4d4242'],
      'tints': ['#080807', '#040303', '#000000', '#595959', '#adadad'],
    },
    '#FFFFFF': {
      'shades': ['#404040', '#808080', '#bfbfbf', '#e0e0e0', '#FFFFFF'],
      'tones': ['#FFFFFF', '#f5f5f5', '#ffffff', '#f5f5f5', '#ffffff'],
      'harmonies': ['#ffffff', '#f5f5f5', '#FFFFFF', '#f5f5f5', '#ffffff'],
      'complementary': ['#FFFFFF', '#f5f5f5', '#ffffff', '#f5f5f5', '#ffffff'],
      'split-complementary': ['#d9d9d9', '#ffffff', '#f5f5f5', '#ffffff', '#f2f2f2'],
      'triadic': ['#ffffff', '#f2f2f2', '#FFFFFF', '#f2f2f2', '#ffffff'],
      'tetradic': ['#FFFFFF', '#f5f5f5', '#ffffff', '#f5f5f5', '#f2f2f2'],
      'monochromatic': ['#bdb2b2', '#ded8d8', '#FFFFFF', '#e8e3e3', '#f1eeee'],
      'tints': ['#949493', '#d0cfcf', '#FFFFFF', '#f5f5f5', '#ffffff'],
    },
    '#808080': {
      'shades': ['#1a1a1a', '#4d4d4d', '#808080', '#b3b3b3', '#e6e6e6'],
      'tones': ['#808080', '#936c6c', '#a65959', '#c63939', '#e61919'],
      'harmonies': ['#808080', '#8a8a8a', '#808080', '#8a8a8a', '#808080'],
      'complementary': ['#808080', '#8a8a8a', '#808080', '#8a8a8a', '#808080'],
      'split-complementary': ['#595959', '#808080', '#8a8a8a', '#808080', '#a6a6a6'],
      'triadic': ['#808080', '#a6a6a6', '#808080', '#a6a6a6', '#808080'],
      'tetradic': ['#808080', '#8a8a8a', '#808080', '#8a8a8a', '#999999'],
      'monochromatic': ['#3d3434', '#635454', '#808080', '#ab9c9c', '#cbc2c2'],
      'tints': ['#4f4e4e', '#6a6a6a', '#808080', '#acacac', '#d6d6d6'],
    },
    '#D4A359': {
      'shades': ['#4d3614', '#9e6f29', '#D4A359', '#e5c79a', '#f5e9d6'],
      'tones': ['#aa9a83', '#bf9f6e', '#D4A359', '#e5a648', '#f5a938'],
      'harmonies': ['#d46559', '#d48459', '#D4A359', '#d4c259', '#c8d459'],
      'complementary': ['#D4A359', '#c8d459', '#59d465', '#59c8d4', '#598ad4'],
      'split-complementary': ['#2ea5b2', '#59c8d4', '#D4A359', '#6559d4', '#9d96e4'],
      'triadic': ['#a359d4', '#c596e4', '#D4A359', '#96e4c5', '#59d4a3'],
      'tetradic': ['#D4A359', '#59d465', '#598ad4', '#d459c8', '#bedf81'],
      'monochromatic': ['#82591c', '#ba812c', '#D4A359', '#e0c294', '#efe1cd'],
      'tints': ['#7d6138', '#ad864a', '#D4A359', '#e3c393', '#f1e2ca'],
    },
    '#2589BD': {
      'shades': ['#09222f', '#16506f', '#2589BD', '#66b6e1', '#bbdef2'],
      'tones': ['#52798e', '#3b80a5', '#2589BD', '#168bca', '#098fd7'],
      'harmonies': ['#25bba5', '#25acbb', '#2589BD', '#2561bb', '#253cbb'],
      'complementary': ['#2589BD', '#253cbb', '#a525bb', '#bb253c', '#bb5a25'],
      'split-complementary': ['#7b1827', '#bb253c', '#2589BD', '#bba525', '#dcc750'],
      'triadic': ['#87bb25', '#abdc50', '#2589BD', '#dc50ab', '#bb2587'],
      'tetradic': ['#2589BD', '#a525bb', '#bb5a25', '#3cbb25', '#4b3bd8'],
      'monochromatic': ['#0b3247', '#175d82', '#2589BD', '#50a8d7', '#8dc4e2'],
      'tints': ['#1c536f', '#21719a', '#2589BD', '#71b2d4', '#b9d9ea'],
    },
    '#FF0055': {
      'shades': ['#330011', '#990033', '#FF0055', '#ff6699', '#ffccdd'],
      'tones': ['#9f6075', '#bf406a', '#df2060', '#f00f5a', '#FF0055'],
      'harmonies': ['#ff00d4', '#ff0095', '#FF0055', '#ff0015', '#ff2b00'],
      'complementary': ['#FF0055', '#ff2b00', '#d4ff00', '#00ff2a', '#00ffaa'],
      'split-complementary': ['#00b31e', '#00ff2a', '#FF0055', '#00d5ff', '#4de1ff'],
      'triadic': ['#0055ff', '#4d88ff', '#FF0055', '#88ff4d', '#55ff00'],
      'tetradic': ['#FF0055', '#d4ff00', '#00ffaa', '#2b00ff', '#ff8833'],
      'monochromatic': ['#700025', '#b8003d', '#FF0055', '#fb4b86', '#fb93b6'],
      'tints': ['#940836', '#d00347', '#FF0055', '#ff5991', '#ffadc9'],
    },
    '#121110': {
      'shades': ['#050505', '#0e0d0c', '#121110', '#494541', '#7f7871'],
      'tones': ['#121211', '#131211', '#121110', '#16120d', '#1a120a'],
      'harmonies': ['#1e1a1a', '#131111', '#121110', '#131211', '#131311'],
      'complementary': ['#121110', '#131311', '#111311', '#111313', '#111213'],
      'split-complementary': ['#0c0e0e', '#111313', '#121110', '#111113', '#35353b'],
      'triadic': ['#121113', '#38353b', '#121110', '#353b38', '#111312'],
      'tetradic': ['#121110', '#111311', '#111213', '#131113', '#2d2e29'],
      'monochromatic': ['#171412', '#161413', '#121110', '#3a3631', '#605952'],
      'tints': ['#121110', '#1e1c1a', '#121110', '#656464', '#b3b3b3'],
    },
    '#F4F1EA': {
      'shades': ['#ae9865', '#d1c5a8', '#F4F1EA', '#f6f4ee', '#fdfdfc'],
      'tones': ['#f1f0ee', '#f3f1ed', '#F4F1EA', '#f8f3e8', '#fbf4e5'],
      'harmonies': ['#f4edeb', '#f4efeb', '#F4F1EA', '#f4f4eb', '#f3f4eb'],
      'complementary': ['#F4F1EA', '#f3f4eb', '#ebf4ed', '#ebf3f4', '#ebeef4'],
      'split-complementary': ['#b9d3da', '#ebf3f4', '#F4F1EA', '#edebf4', '#f0eef6'],
      'triadic': ['#f2ebf4', '#f4eef6', '#F4F1EA', '#eef6f4', '#ebf4f2'],
      'tetradic': ['#F4F1EA', '#ebf4ed', '#ebeef4', '#f4ebf3', '#f3f6ee'],
      'monochromatic': ['#c8b588', '#ddd3bb', '#F4F1EA', '#f4f1ec', '#f3f1ec'],
      'tints': ['#8e8c88', '#c7c4be', '#F4F1EA', '#f8f6f1', '#fbfbf8'],
    },
    '#0F6B66': {
      'shades': ['#041b1a', '#093e3c', '#0F6B66', '#1cc4bc', '#5ee8e1'],
      'tones': ['#285350', '#1c5f5b', '#0F6B66', '#09716c', '#047771'],
      'harmonies': ['#0f6b39', '#0f6b50', '#0F6B66', '#0f596b', '#0f426b'],
      'complementary': ['#0F6B66', '#0f426b', '#390f6b', '#6b0f42', '#6b0f14'],
      'split-complementary': ['#280619', '#6b0f42', '#0F6B66', '#6b390f', '#ae5c19'],
      'triadic': ['#6b670f', '#aea719', '#0F6B66', '#a719ae', '#670f6b'],
      'tetradic': ['#0F6B66', '#390f6b', '#6b0f14', '#426b0f', '#163d98'],
      'monochromatic': ['#042523', '#062d2b', '#0F6B66', '#1ca69f', '#33d7ce'],
      'tints': ['#10433f', '#105955', '#0F6B66', '#639f9c', '#b2d0ce'],
    },
    '#E5B24C': {
      'shades': ['#59400d', '#b3801a', '#E5B24C', '#f0d194', '#f9ecd2'],
      'tones': ['#bda575', '#d1ac61', '#E5B24C', '#f0b642', '#f9b939'],
      'harmonies': ['#e5664d', '#e58c4d', '#E5B24C', '#e5d94d', '#cce54d'],
      'complementary': ['#E5B24C', '#cce54d', '#4de566', '#4dcce5', '#4d80e5'],
      'split-complementary': ['#1dacc9', '#4dcce5', '#E5B24C', '#664de5', '#9f8fef'],
      'triadic': ['#b34de5', '#cf8fef', '#E5B24C', '#8fefcf', '#4de5b2'],
      'tetradic': ['#E5B24C', '#4de566', '#4d80e5', '#e54dcc', '#bcec79'],
      'monochromatic': ['#946810', '#d1941a', '#E5B24C', '#eccc8e', '#f5e7cc'],
      'tints': ['#866a31', '#bb9240', '#E5B24C', '#eecd8b', '#f7e6c6'],
    },
  };

  test('generatePalette achieves 100% bit-for-bit parity across all 9 modes x 10 colors', () {
    for (final entry in referencePalettes.entries) {
      final base = entry.key;
      for (final mode in HarmonyMode.values) {
        final expected = entry.value[mode.wireValue]!;
        final actual = ColorEngine.generatePalette(base, mode, null);
        expect(actual, equals(expected), reason: 'Mismatch for $base / ${mode.wireValue}');
      }
    }

    // Locked colors preservation parity
    expect(
      ColorEngine.generatePalette(
        '#D4A359',
        HarmonyMode.triadic,
        const ['#111111', null, null, '#EEEEEE', null],
      ),
      equals(['#111111', '#c596e4', '#D4A359', '#EEEEEE', '#59d4a3']),
    );
  });

  test('OKLab / OKLCH / HSL / CMYK / WCAG / readableFillPair parity', () {
    const oklchRef = <String, List<Object>>{
      '#000000': [0.0, 0.0, 0, '0% 0.000 0°'],
      '#FFFFFF': [1.0, 0.0, 0, '100% 0.000 0°'],
      '#808080': [0.6, 0.0, 0, '60% 0.000 0°'],
      '#D4A359': [0.746, 0.109, 76, '75% 0.109 76°'],
      '#2589BD': [0.599, 0.118, 237, '60% 0.118 237°'],
      '#FF0055': [0.635, 0.254, 15, '64% 0.254 15°'],
      '#121110': [0.178, 0.003, 68, '18% 0.003 68°'],
      '#F4F1EA': [0.959, 0.01, 87, '96% 0.010 87°'],
      '#0F6B66': [0.478, 0.079, 189, '48% 0.079 189°'],
      '#E5B24C': [0.792, 0.132, 82, '79% 0.132 82°'],
    };
    for (final entry in oklchRef.entries) {
      final res = ColorEngine.hexToOklch(entry.key);
      expect(res.l, equals(entry.value[0]), reason: 'L mismatch for ${entry.key}');
      expect(res.c, equals(entry.value[1]), reason: 'C mismatch for ${entry.key}');
      expect(res.h, equals(entry.value[2]), reason: 'h mismatch for ${entry.key}');
      expect(ColorEngine.formatOklch(entry.key), equals(entry.value[3]));
    }

    expect(
      [
        ColorEngine.oklchToHex(0.7, 0.35, 150),
        ColorEngine.oklchToHex(0.5, 0.4, 20),
        ColorEngine.oklchToHex(0.85, 0.2, 85),
        ColorEngine.oklchToHex(0.2, 0.15, 260),
      ],
      equals(['#00BE58', '#BB002F', '#FFC428', '#00113E']),
    );
    expect(
      [
        ColorEngine.interpolateOklabHex('#121110', '#D4A359', 0.5),
        ColorEngine.interpolateOklabHex('#2589BD', '#F4F1EA', 0.35),
      ],
      equals(['#6B5434', '#78AECE']),
    );

    const hslRef = <String, List<int>>{
      '#000000': [0, 0, 0],
      '#FFFFFF': [0, 0, 100],
      '#808080': [0, 0, 50],
      '#D4A359': [36, 59, 59],
      '#2589BD': [201, 67, 44],
      '#FF0055': [340, 100, 50],
      '#121110': [30, 6, 7],
      '#F4F1EA': [42, 31, 94],
      '#0F6B66': [177, 75, 24],
      '#E5B24C': [40, 75, 60],
    };
    for (final entry in hslRef.entries) {
      final h = ColorEngine.hexToHsl(entry.key);
      expect([h.h, h.s, h.l], equals(entry.value));
    }

    const cmykRef = <String, String>{
      '#000000': '0, 0, 0, 100',
      '#FFFFFF': '0, 0, 0, 0',
      '#808080': '0, 0, 0, 50',
      '#D4A359': '0, 23, 58, 17',
      '#2589BD': '80, 28, 0, 26',
      '#FF0055': '0, 100, 67, 0',
      '#121110': '0, 6, 11, 93',
      '#F4F1EA': '0, 1, 4, 4',
      '#0F6B66': '86, 0, 5, 58',
      '#E5B24C': '0, 22, 67, 10',
    };
    for (final entry in cmykRef.entries) {
      expect(ColorEngine.hexToCmykString(entry.key), equals(entry.value));
    }

    expect(ColorEngine.wcagContrast('#121110', '#F4F1EA'), closeTo(16.720993257964903, 1e-12));
    expect(ColorEngine.wcagContrast('#D4A359', '#121110'), closeTo(8.247435862410347, 1e-12));
    expect(ColorEngine.wcagContrast('#2589BD', '#F4F1EA'), closeTo(3.452837195408243, 1e-12));

    expect(ColorEngine.readableFillPair('#D4A359'), equals((bg: '#D4A359', fg: '#121110')));
    expect(ColorEngine.readableFillPair('#2589BD'), equals((bg: '#2589BD', fg: '#121110')));
    expect(ColorEngine.readableFillPair('#7A7670'), equals((bg: '#817d77', fg: '#121110')));
    expect(ColorEngine.readableFillPair('#000000'), equals((bg: '#000000', fg: '#F4F1EA')));
    expect(ColorEngine.readableFillPair('#FFFFFF'), equals((bg: '#FFFFFF', fg: '#121110')));
  });

  test('CVD simulation, tonal ramp, and slugifyName parity', () {
    const cvdRef = <String, List<String>>{
      '#000000': ['#000000', '#000000', '#000000', '#000000', '#000000'],
      '#FFFFFF': ['#FFFFFF', '#FFFFFF', '#FFFFFF', '#FFFFFF', '#FFFFFF'],
      '#808080': ['#808080', '#808080', '#808080', '#808080', '#808080'],
      '#D4A359': ['#D4A359', '#B6A452', '#C1B05B', '#E59692', '#ABABAB'],
      '#2589BD': ['#2589BD', '#7089BF', '#5C7BBC', '#00969B', '#818181'],
      '#FF0055': ['#FF0055', '#666355', '#9F914E', '#FF0032', '#818181'],
      '#121110': ['#121110', '#111110', '#121110', '#121111', '#111111'],
      '#F4F1EA': ['#F4F1EA', '#F3F1EA', '#F4F2EA', '#F6F0EF', '#F1F1F1'],
      '#0F6B66': ['#0F6B66', '#646566', '#585C67', '#006E69', '#606060'],
      '#E5B24C': ['#E5B24C', '#C7B240', '#D3BF50', '#F8A29C', '#BABABA'],
    };
    for (final entry in cvdRef.entries) {
      final actual = CvdType.values.map((t) => ColorEngine.simulateCvd(entry.key, t)).toList();
      expect(actual, equals(entry.value), reason: 'CVD mismatch for ${entry.key}');
    }

    expect(
      ColorEngine.generateTonalRamp('#D4A359', 9),
      equals(['#170A00', '#331F00', '#523500', '#744D00', '#966713', '#B3853E', '#CDA56A', '#E5C69A', '#FBE8CE']),
    );
    expect(
      ColorEngine.generateTonalRamp('#0F6B66', 5),
      equals(['#001110', '#004642', '#2E807B', '#7BBAB5', '#D6F2EF']),
    );

    const slugRef = <String, String>{
      'Arena & Silicio': 'arena-silicio',
      'Hormigón & Cobre': 'hormigon-cobre',
      'Risografía Editorial': 'risografia-editorial',
      'Obsidiana & Ámbar': 'obsidiana-ambar',
      'Botánica Mineral': 'botanica-mineral',
      'Terracota Río': 'terracota-rio',
      'Sin título': 'sin-titulo',
      '!!!': 'moodtone-palette',
    };
    for (final entry in slugRef.entries) {
      expect(ColorEngine.slugifyName(entry.key), equals(entry.value));
    }
  });

  test('ASE binary, text exporters, SVG card, and encodePaletteParam match byte-for-byte', () {
    const arena = PaletteModel(
      id: 'preset-arena-silicio',
      name: 'Arena & Silicio',
      mode: HarmonyMode.shades,
      baseColor: '#D4A359',
      colors: ['#121110', '#24201B', '#D4A359', '#2589BD', '#F4F1EA'],
      lockedColors: [null, null, '#D4A359', null, null],
    );
    const expectedAse = <int>[
      65, 83, 69, 70, 0, 1, 0, 0, 0, 0, 0, 5, 0, 1, 0, 0, 0, 38, 0, 9, 0, 83, 0,
      119, 0, 97, 0, 116, 0, 99, 0, 104, 0, 32, 0, 49, 0, 0, 82, 71, 66, 32, 61,
      144, 144, 145, 61, 136, 136, 137, 61, 128, 128, 129, 0, 0, 0, 1, 0, 0, 0,
      38, 0, 9, 0, 83, 0, 119, 0, 97, 0, 116, 0, 99, 0, 104, 0, 32, 0, 50, 0, 0,
      82, 71, 66, 32, 62, 16, 144, 145, 62, 0, 128, 129, 61, 216, 216, 217, 0,
      0, 0, 1, 0, 0, 0, 38, 0, 9, 0, 83, 0, 119, 0, 97, 0, 116, 0, 99, 0, 104,
      0, 32, 0, 51, 0, 0, 82, 71, 66, 32, 63, 84, 212, 213, 63, 35, 163, 164,
      62, 178, 178, 179, 0, 0, 0, 1, 0, 0, 0, 38, 0, 9, 0, 83, 0, 119, 0, 97,
      0, 116, 0, 99, 0, 104, 0, 32, 0, 52, 0, 0, 82, 71, 66, 32, 62, 20, 148,
      149, 63, 9, 137, 138, 63, 61, 189, 190, 0, 0, 0, 1, 0, 0, 0, 38, 0, 9, 0,
      83, 0, 119, 0, 97, 0, 116, 0, 99, 0, 104, 0, 32, 0, 53, 0, 0, 82, 71, 66,
      32, 63, 116, 244, 245, 63, 113, 241, 242, 63, 106, 234, 235, 0, 0,
    ];
    expect(PaletteExporters.buildAseBinary(arena.colors), equals(expectedAse));

    expect(
      PaletteExporters.buildCssTokens(arena.colors, arena.name),
      equals(
        '/* Arena & Silicio — Generated by Moodtone · BRUSAN */\n'
        ':root {\n'
        '  --color-1: #121110;\n'
        '  --color-2: #24201B;\n'
        '  --color-3: #D4A359;\n'
        '  --color-4: #2589BD;\n'
        '  --color-5: #F4F1EA;\n\n'
        '  --arena-silicio-1: oklch(18% 0.003 68);\n'
        '  --arena-silicio-2: oklch(25% 0.011 73);\n'
        '  --arena-silicio-3: oklch(75% 0.109 76);\n'
        '  --arena-silicio-4: oklch(60% 0.118 237);\n'
        '  --arena-silicio-5: oklch(96% 0.010 87);\n'
        '}',
      ),
    );
    expect(
      PaletteExporters.buildTailwindV4Tokens(arena.colors, arena.name),
      equals(
        '@theme {\n'
        '  --color-arena-silicio-1: #121110;\n'
        '  --color-arena-silicio-2: #24201b;\n'
        '  --color-arena-silicio-3: #d4a359;\n'
        '  --color-arena-silicio-4: #2589bd;\n'
        '  --color-arena-silicio-5: #f4f1ea;\n'
        '}\n',
      ),
    );
    expect(
      PaletteExporters.buildScssTokens(arena.colors, arena.name),
      equals(
        '// Arena & Silicio — Moodtone · BRUSAN\n'
        r'$arena-silicio-1: #121110;' '\n'
        r'$arena-silicio-2: #24201B;' '\n'
        r'$arena-silicio-3: #D4A359;' '\n'
        r'$arena-silicio-4: #2589BD;' '\n'
        r'$arena-silicio-5: #F4F1EA;' '\n\n'
        r'$arena-silicio: (' '\n'
        r"  '1': $arena-silicio-1," '\n'
        r"  '2': $arena-silicio-2," '\n'
        r"  '3': $arena-silicio-3," '\n'
        r"  '4': $arena-silicio-4," '\n'
        r"  '5': $arena-silicio-5," '\n'
        ');',
      ),
    );
    expect(
      PaletteExporters.buildW3cTokensJson(arena.colors, arena.name),
      contains('"l": 0.959,\n            "c": 0.01,\n            "h": 87'),
    );
    expect(
      PaletteExporters.buildSvgSwatchCard(arena),
      contains('<text x="64" y="120" fill="#F4F1EA" font-family="Outfit, sans-serif" font-size="42" font-weight="800" letter-spacing="-1">Arena &amp; Silicio</text>'),
    );

    expect(
      MoodinfiniteBridge.encodePaletteParam(arena),
      equals(
        'eyJuIjoiQXJlbmEgJiBTaWxpY2lvIiwibSI6InNoYWRlcyIsImIiOiIjRDRBMzU5IiwiYyI6WyIjMTIxMTEwIiwiIzI0MjAxQiIsIiNENEEzNTkiLCIjMjU4OUJEIiwiI0Y0RjFFQSJdLCJsIjpbbnVsbCxudWxsLCIjRDRBMzU5IixudWxsLG51bGxdfQ',
      ),
    );
    expect(
      MoodinfiniteBridge.encodePaletteParam(
        const PaletteModel(
          id: 'p2',
          name: '',
          mode: HarmonyMode.splitComplementary,
          baseColor: '#0F6B66',
          colors: ['#0F6B66', '#E85D4A', '#F2B84B', '#233240', '#F5EFE2'],
          lockedColors: [null, null, null, null, null],
        ),
      ),
      equals(
        'eyJtIjoic3BsaXQtY29tcGxlbWVudGFyeSIsImIiOiIjMEY2QjY2IiwiYyI6WyIjMEY2QjY2IiwiI0U4NUQ0QSIsIiNGMkI4NEIiLCIjMjMzMjQwIiwiI0Y1RUZFMiJdfQ',
      ),
    );
    expect(
      MoodinfiniteBridge.encodePaletteParam(
        const PaletteModel(
          id: 'p3',
          name: 'Hormigón & Cobre',
          mode: HarmonyMode.tones,
          baseColor: '#B8734A',
          colors: ['#1C1E1F', '#4A4E50', '#8C8F8B', '#B8734A', '#E2DDD5'],
          lockedColors: [null, null, null, null, null],
        ),
      ),
      equals(
        'eyJuIjoiSG9ybWlnw7NuICYgQ29icmUiLCJtIjoidG9uZXMiLCJiIjoiI0I4NzM0QSIsImMiOlsiIzFDMUUxRiIsIiM0QTRFNTAiLCIjOEM4RjhCIiwiI0I4NzM0QSIsIiNFMkRERDUiXX0',
      ),
    );
  });

  test('ImageQuantizer extractFromRgba matches JS extractSmartPaletteFromImageData', () {
    final rgba = Uint8List.fromList([
      212, 163, 89, 255, 212, 163, 89, 255, 37, 137, 189, 255, 37, 137, 189, 255,
      212, 163, 89, 255, 18, 17, 16, 255, 18, 17, 16, 255, 244, 241, 234, 255,
      200, 66, 43, 255, 200, 66, 43, 255, 15, 107, 102, 255, 15, 107, 102, 255,
      200, 66, 43, 255, 0, 0, 0, 0, 229, 178, 76, 255, 244, 241, 234, 255,
    ]);
    expect(
      ImageQuantizer.extractFromRgba(rgba, 4, 4, count: 5, mode: ExtractMode.vibrant),
      equals(const [
        SamplePin(hex: '#C8422B', x: 0.04, y: 0.6667),
        SamplePin(hex: '#D4A359', x: 0.04, y: 0.04),
        SamplePin(hex: '#2589BD', x: 0.6667, y: 0.04),
        SamplePin(hex: '#0F6B66', x: 0.6667, y: 0.6667),
        SamplePin(hex: '#F4F1EA', x: 0.96, y: 0.3333),
      ]),
    );
    expect(
      ImageQuantizer.extractFromRgba(rgba, 4, 4, count: 5, mode: ExtractMode.canonical),
      equals(const [
        SamplePin(hex: '#D0A060', x: 0.04, y: 0.04),
        SamplePin(hex: '#D04030', x: 0.04, y: 0.6667),
        SamplePin(hex: '#2090C0', x: 0.6667, y: 0.04),
        SamplePin(hex: '#101010', x: 0.3333, y: 0.3333),
        SamplePin(hex: '#F0F0F0', x: 0.96, y: 0.3333),
      ]),
    );
  });

  test('isBaseSwatchIndex parity across modes', () {
    expect(
      ColorEngine.isBaseSwatchIndex(
        PaletteModel(
          id: 't1',
          name: '',
          mode: HarmonyMode.shades,
          baseColor: '#000000',
          colors: ColorEngine.generatePalette('#000000', HarmonyMode.shades, null),
          lockedColors: const [],
        ),
        0,
      ),
      isTrue,
    );
    expect(
      ColorEngine.isBaseSwatchIndex(
        PaletteModel(
          id: 't2',
          name: '',
          mode: HarmonyMode.shades,
          baseColor: '#FFFFFF',
          colors: ColorEngine.generatePalette('#FFFFFF', HarmonyMode.shades, null),
          lockedColors: const [],
        ),
        4,
      ),
      isTrue,
    );
    expect(
      ColorEngine.isBaseSwatchIndex(
        PaletteModel(
          id: 't3',
          name: '',
          mode: HarmonyMode.complementary,
          baseColor: '#D4A359',
          colors: ColorEngine.generatePalette('#D4A359', HarmonyMode.complementary, null),
          lockedColors: const [],
        ),
        0,
      ),
      isTrue,
    );
    expect(
      ColorEngine.isBaseSwatchIndex(
        PaletteModel(
          id: 't4',
          name: '',
          mode: HarmonyMode.tetradic,
          baseColor: '#2589BD',
          colors: ColorEngine.generatePalette('#2589BD', HarmonyMode.tetradic, null),
          lockedColors: const [],
        ),
        0,
      ),
      isTrue,
    );
    expect(
      ColorEngine.isBaseSwatchIndex(
        PaletteModel(
          id: 't5',
          name: '',
          mode: HarmonyMode.triadic,
          baseColor: '#C8422B',
          colors: ColorEngine.generatePalette('#C8422B', HarmonyMode.triadic, null),
          lockedColors: const [],
        ),
        2,
      ),
      isTrue,
    );
  });
}
