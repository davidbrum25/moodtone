import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'color_engine.dart';
import 'models.dart';

/// Bidirectional bridge between Moodtone mobile and Moodinfinite / Moodtone web
/// matching `js/moodinfinite-bridge.js` wire formats 100%.
class MoodinfiniteBridge {
  MoodinfiniteBridge._();

  static const int defaultNodeWidth = 660;
  static const int defaultNodeHeight = 360;
  static const String moodinfiniteWebBase = 'https://brusan.ar/moodinfinite/';
  static const String moodtoneWebBase = 'https://brusan.ar/moodtone/';

  static final math.Random _rng = math.Random();
  static final RegExp _hexMatchRegex = RegExp(r'#(?:[0-9a-fA-F]{6}|[0-9a-fA-F]{3})\b');
  static final RegExp _base64CharsRegex = RegExp(r'^[A-Za-z0-9+/]*={0,2}$');

  static String _randSuffix(int length) {
    const chars = '0123456789abcdefghijklmnopqrstuvwxyz';
    final buf = StringBuffer();
    for (var i = 0; i < length; i++) {
      buf.write(chars[_rng.nextInt(chars.length)]);
    }
    return buf.toString();
  }

  /// Validates and normalizes a `PaletteModel` or raw JSON `Map`.
  static PaletteModel? sanitizePalettePayload(Object? raw) {
    if (raw == null) return null;
    Map<String, dynamic> map;
    if (raw is PaletteModel) {
      map = raw.toJson();
    } else if (raw is Map<String, dynamic>) {
      map = raw;
    } else if (raw is Map) {
      map = raw.map((k, v) => MapEntry(k.toString(), v));
    } else {
      return null;
    }

    final rawColors = map['colors'];
    if (rawColors is! List) return null;
    final colors = <String>[];
    for (final c in rawColors) {
      if (c is String && ColorEngine.parseHexColor(c) != null) {
        colors.add(ColorEngine.normalizeHex(c));
        if (colors.length == 12) break;
      }
    }
    if (colors.length < 2) return null;

    final mode = HarmonyMode.fromWire(map['mode'] is String ? map['mode'] as String : null);
    final rawBase = map['baseColor'];
    final baseColor = rawBase is String && ColorEngine.parseHexColor(rawBase) != null
        ? ColorEngine.normalizeHex(rawBase)
        : colors.first;

    final rawLocks = map['lockedColors'];
    final lockedColors = List<String?>.generate(colors.length, (i) {
      if (rawLocks is List && i < rawLocks.length) {
        final entry = rawLocks[i];
        if (entry is String && ColorEngine.parseHexColor(entry) != null) {
          return ColorEngine.normalizeHex(entry);
        }
      }
      return null;
    });

    final rawName = map['name'];
    final name = rawName is String && rawName.trim().isNotEmpty
        ? (rawName.trim().length > 80 ? rawName.trim().substring(0, 80) : rawName.trim())
        : '';

    final rawId = map['id'];
    final id = rawId is String && rawId.trim().isNotEmpty
        ? rawId.trim()
        : 'mt_${DateTime.now().millisecondsSinceEpoch}_${_randSuffix(4)}';

    return PaletteModel(
      id: id,
      name: name,
      mode: mode,
      baseColor: baseColor,
      colors: List<String>.unmodifiable(colors),
      lockedColors: List<String?>.unmodifiable(lockedColors),
      tag: map['tag'] is String ? map['tag'] as String : null,
    );
  }

  static Map<String, dynamic>? buildMoodinfiniteNodeItem(PaletteModel palette) {
    final safe = sanitizePalettePayload(palette);
    if (safe == null) return null;
    return <String, dynamic>{
      'id': 'moodtone_${DateTime.now().millisecondsSinceEpoch}_${_randSuffix(5)}',
      'type': 'moodtone',
      'x': 0,
      'y': 0,
      'width': defaultNodeWidth,
      'height': defaultNodeHeight,
      'rotation': 0,
      'isPinned': false,
      'opacity': 1,
      'scaleX': 1,
      'scaleY': 1,
      'mode': safe.mode.wireValue,
      'baseColor': safe.baseColor,
      'colors': safe.colors.toList(growable: false),
      'lockedColors': safe.lockedColors.toList(growable: false),
    };
  }

  static List<Map<String, dynamic>> buildMoodinfiniteSwatchBoxes(PaletteModel palette) {
    final safe = sanitizePalettePayload(palette);
    if (safe == null) return const [];
    const size = 80;
    const gap = 16;
    final total = safe.colors.length * size + math.max(0, safe.colors.length - 1) * gap;
    final startX = -ColorEngine.jsRound(total / 2.0);
    final stamp = DateTime.now().millisecondsSinceEpoch;
    return List<Map<String, dynamic>>.generate(safe.colors.length, (i) {
      return <String, dynamic>{
        'id': '$stamp-palette-swatch-$i',
        'type': 'box',
        'color': safe.colors[i],
        'x': startX + i * (size + gap),
        'y': -ColorEngine.jsRound(size / 2.0),
        'width': size,
        'height': size,
        'rotation': 0,
        'isPinned': false,
        'opacity': 1,
        'scaleX': 1,
        'scaleY': 1,
        'style': 'fill',
        'fromPalette': true,
      };
    });
  }

  static Map<String, dynamic>? buildMoodinfiniteClipboardPayload(
    PaletteModel palette, {
    String as = 'node',
  }) {
    final List<Map<String, dynamic>> items;
    if (as == 'swatches') {
      items = buildMoodinfiniteSwatchBoxes(palette);
    } else {
      final node = buildMoodinfiniteNodeItem(palette);
      items = node == null ? const [] : [node];
    }
    if (items.isEmpty) return null;
    return <String, dynamic>{
      'type': 'moodinfinite-items',
      'source': 'moodtone-app',
      'version': 1,
      'placeAtViewportCenter': true,
      'items': items,
    };
  }

  static Map<String, dynamic>? buildMoodtoneFilePayload(PaletteModel palette) {
    final safe = sanitizePalettePayload(palette);
    if (safe == null) return null;
    return <String, dynamic>{
      'type': 'moodtone-palette',
      'version': 1,
      'name': safe.name.isEmpty ? 'Moodtone Palette' : safe.name,
      'mode': safe.mode.wireValue,
      'baseColor': safe.baseColor,
      'colors': safe.colors.toList(growable: false),
      'lockedColors': safe.lockedColors.toList(growable: false),
      'exportedAt': DateTime.now().toUtc().toIso8601String(),
    };
  }

  static String _bytesToBase64Url(Uint8List bytes) {
    return base64Encode(bytes)
        .replaceAll('+', '-')
        .replaceAll('/', '_')
        .replaceAll(RegExp(r'=+$'), '');
  }

  static Uint8List? _base64UrlToBytes(String b64url) {
    final clean = b64url.replaceAll('-', '+').replaceAll('_', '/');
    if (!_base64CharsRegex.hasMatch(clean)) return null;
    final rem = clean.length % 4;
    final padded = rem == 0 ? clean : clean + ('=' * (4 - rem));
    try {
      return Uint8List.fromList(base64Decode(padded));
    } catch (_) {
      return null;
    }
  }

  /// Compact wire encoding matching JS `encodePaletteParam`:
  /// omits `n` if empty, omits `l` if no color is locked; base64url without padding.
  static String encodePaletteParam(PaletteModel palette) {
    final safe = sanitizePalettePayload(palette);
    if (safe == null) return '';
    final compact = <String, dynamic>{};
    if (safe.name.isNotEmpty) compact['n'] = safe.name;
    compact['m'] = safe.mode.wireValue;
    compact['b'] = safe.baseColor;
    compact['c'] = safe.colors;
    if (safe.lockedColors.any((l) => l != null && l.isNotEmpty)) {
      compact['l'] = safe.lockedColors;
    }
    final bytes = Uint8List.fromList(utf8.encode(jsonEncode(compact)));
    return _bytesToBase64Url(bytes);
  }

  static PaletteModel? decodePaletteParam(String? encoded) {
    if (encoded == null) return null;
    final trimmed = encoded.trim();
    if (trimmed.isEmpty || trimmed.length > 4096) return null;
    try {
      final bytes = _base64UrlToBytes(trimmed);
      if (bytes == null) return null;
      final decoded = jsonDecode(utf8.decode(bytes));
      if (decoded is! Map) return null;
      return sanitizePalettePayload(<String, dynamic>{
        'name': decoded['n'] ?? decoded['name'],
        'mode': decoded['m'] ?? decoded['mode'],
        'baseColor': decoded['b'] ?? decoded['baseColor'],
        'colors': decoded['c'] ?? decoded['colors'],
        'lockedColors': decoded['l'] ?? decoded['lockedColors'],
      });
    } catch (_) {
      return null;
    }
  }

  static String buildMoodinfiniteImportUrl(
    PaletteModel palette, {
    String as = 'node',
  }) {
    final encoded = encodePaletteParam(palette);
    return '$moodinfiniteWebBase?importMoodtone=${Uri.encodeQueryComponent(encoded)}&as=${Uri.encodeQueryComponent(as)}';
  }

  static String buildMoodtoneShareUrl(PaletteModel palette) {
    final encoded = encodePaletteParam(palette);
    return '$moodtoneWebBase#palette=${Uri.encodeQueryComponent(encoded)}';
  }

  static PaletteModel? parseDeepLinkUri(Uri uri) {
    final qImport = uri.queryParameters['importMoodtone'];
    if (qImport != null && qImport.isNotEmpty) {
      final parsed = decodePaletteParam(qImport);
      if (parsed != null) return parsed;
    }
    final qPalette = uri.queryParameters['palette'];
    if (qPalette != null && qPalette.isNotEmpty) {
      final parsed = decodePaletteParam(qPalette);
      if (parsed != null) return parsed;
    }
    final qData = uri.queryParameters['data'];
    if (qData != null && qData.isNotEmpty) {
      final parsed = decodePaletteParam(qData);
      if (parsed != null) return parsed;
    }

    final frag = uri.fragment.trim();
    if (frag.isNotEmpty) {
      if (frag.contains('palette=')) {
        final value = _extractParamValue(frag, 'palette');
        final parsed = decodePaletteParam(value);
        if (parsed != null) return parsed;
      }
      if (frag.contains('importMoodtone=')) {
        final value = _extractParamValue(frag, 'importMoodtone');
        final parsed = decodePaletteParam(value);
        if (parsed != null) return parsed;
      }
      // Fallback: raw encoded fragment
      final parsed = decodePaletteParam(frag);
      if (parsed != null) return parsed;
    }

    // Handle query-string style plain HEX list passed via ?colors=...
    final qColors = uri.queryParameters['colors'];
    if (qColors != null && qColors.isNotEmpty) {
      return parseIncomingPaletteText(qColors);
    }

    return null;
  }

  static String? _extractParamValue(String source, String key) {
    final reg = RegExp('(?:^|[?&#])$key=([^&#\\s]+)');
    final m = reg.firstMatch(source);
    if (m == null) return null;
    try {
      return Uri.decodeComponent(m.group(1)!);
    } catch (_) {
      return m.group(1);
    }
  }

  static PaletteModel? parseIncomingPaletteText(String? text) {
    final raw = (text ?? '').trim();
    if (raw.isEmpty) return null;

    // 0. Check URLs / links containing ?importMoodtone=, #palette=, or moodtone://
    if (raw.contains('importMoodtone=') ||
        raw.contains('palette=') ||
        raw.startsWith('moodtone://')) {
      final uri = Uri.tryParse(raw);
      if (uri != null) {
        final fromUri = parseDeepLinkUri(uri);
        if (fromUri != null) return fromUri;
      }
      final importVal = _extractParamValue(raw, 'importMoodtone');
      if (importVal != null) {
        final parsed = decodePaletteParam(importVal);
        if (parsed != null) return parsed;
      }
      final palVal = _extractParamValue(raw, 'palette');
      if (palVal != null) {
        final parsed = decodePaletteParam(palVal);
        if (parsed != null) return parsed;
      }
    }

    // 1. JSON formats: Moodinfinite clipboard, .moodtone.json, legacy, raw array, W3C tokens
    if (raw.startsWith('{') || raw.startsWith('[')) {
      try {
        final data = jsonDecode(raw);
        if (data is Map) {
          if (data['type'] == 'moodinfinite-items' && data['items'] is List) {
            final items = data['items'] as List;
            for (final it in items) {
              if (it is Map && it['type'] == 'moodtone' && it['colors'] is List) {
                return sanitizePalettePayload(it);
              }
            }
            final swatchBoxes = <String>[];
            for (final it in items) {
              if (it is Map &&
                  it['type'] == 'box' &&
                  it['color'] is String &&
                  ColorEngine.parseHexColor(it['color'] as String) != null) {
                swatchBoxes.add(ColorEngine.normalizeHex(it['color'] as String));
              }
            }
            if (swatchBoxes.length >= 2) {
              return sanitizePalettePayload(<String, dynamic>{
                'name': 'Desde Moodinfinite',
                'mode': 'shades',
                'baseColor': swatchBoxes.first,
                'colors': swatchBoxes,
              });
            }
          }

          if (data['type'] == 'moodtone-palette') {
            return sanitizePalettePayload(data);
          }

          if (data['colors'] is List) {
            return sanitizePalettePayload(data);
          }

          // W3C Design Tokens recursive walk
          final tokenColors = <String>[];
          void walkTokens(Object? node) {
            if (node is! Map || tokenColors.length >= 12) return;
            if (node[r'$type'] == 'color' &&
                node[r'$value'] is String &&
                ColorEngine.parseHexColor(node[r'$value'] as String) != null) {
              tokenColors.add(ColorEngine.normalizeHex(node[r'$value'] as String));
              return;
            }
            for (final val in node.values) {
              if (val is Map) walkTokens(val);
            }
          }

          walkTokens(data);
          if (tokenColors.length >= 2) {
            final topKey = data.keys.isNotEmpty ? data.keys.first.toString() : '';
            return sanitizePalettePayload(<String, dynamic>{
              'name': topKey.isNotEmpty && topKey != 'palette' ? topKey : 'Design Tokens',
              'mode': 'shades',
              'baseColor': tokenColors.first,
              'colors': tokenColors,
            });
          }
        } else if (data is List) {
          final list = data
              .whereType<String>()
              .where((v) => ColorEngine.parseHexColor(v) != null)
              .toList(growable: false);
          if (list.length >= 2) {
            return sanitizePalettePayload(<String, dynamic>{
              'mode': 'shades',
              'baseColor': list.first,
              'colors': list,
            });
          }
        }
      } catch (_) {
        // Fall through to plain hex extraction
      }
    }

    // 2. Plain text HEX list or CSS custom properties
    final matches = _hexMatchRegex.allMatches(raw);
    final extracted = <String>[];
    for (final m in matches) {
      final token = m.group(0);
      if (token != null) {
        extracted.add(ColorEngine.normalizeHex(token));
        if (extracted.length == 12) break;
      }
    }
    if (extracted.length >= 2) {
      return sanitizePalettePayload(<String, dynamic>{
        'mode': 'shades',
        'baseColor': extracted.first,
        'colors': extracted,
      });
    }

    return null;
  }
}
