import 'dart:typed_data';

/// Canonical harmony generation modes matching `js/color-engine.js`.
enum HarmonyMode {
  shades('shades'),
  tones('tones'),
  harmonies('harmonies'),
  complementary('complementary'),
  splitComplementary('split-complementary'),
  triadic('triadic'),
  tetradic('tetradic'),
  monochromatic('monochromatic'),
  tints('tints');

  const HarmonyMode(this.wireValue);

  final String wireValue;

  static HarmonyMode fromWire(String? value) {
    if (value == null || value.isEmpty) return HarmonyMode.shades;
    for (final mode in HarmonyMode.values) {
      if (mode.wireValue == value) return mode;
    }
    return HarmonyMode.shades;
  }
}

/// Color readout format shown on swatches and detail views.
enum ColorDisplayFormat {
  hex('hex'),
  oklch('oklch'),
  hsl('hsl'),
  rgb('rgb'),
  cmyk('cmyk');

  const ColorDisplayFormat(this.wireValue);

  final String wireValue;

  static ColorDisplayFormat fromWire(String? value) {
    for (final format in ColorDisplayFormat.values) {
      if (format.wireValue == value) return format;
    }
    return ColorDisplayFormat.oklch;
  }
}

/// Color Vision Deficiency simulation type (Viénot 1999 + achromatopsia).
enum CvdType {
  normal('normal'),
  protanopia('protanopia'),
  deuteranopia('deuteranopia'),
  tritanopia('tritanopia'),
  achromatopsia('achromatopsia');

  const CvdType(this.wireValue);

  final String wireValue;
}

/// Image palette extraction strategy.
enum ExtractMode {
  vibrant('vibrant'),
  canonical('canonical');

  const ExtractMode(this.wireValue);

  final String wireValue;
}

/// Immutable palette state model compatible with web & Moodinfinite JSON formats.
class PaletteModel {
  const PaletteModel({
    required this.id,
    required this.name,
    required this.mode,
    required this.baseColor,
    required this.colors,
    required this.lockedColors,
    this.tag,
    this.updatedAt,
  });

  final String id;
  final String name;
  final HarmonyMode mode;
  final String baseColor;
  final List<String> colors;
  final List<String?> lockedColors;
  final String? tag;
  final DateTime? updatedAt;

  PaletteModel copyWith({
    String? id,
    String? name,
    HarmonyMode? mode,
    String? baseColor,
    List<String>? colors,
    List<String?>? lockedColors,
    String? tag,
    bool clearTag = false,
    DateTime? updatedAt,
    bool clearUpdatedAt = false,
  }) {
    final nextColors = List<String>.unmodifiable(colors ?? this.colors);
    final rawLocks = lockedColors ?? this.lockedColors;
    final nextLocks = List<String?>.unmodifiable(
      List<String?>.generate(
        nextColors.length,
        (i) => i < rawLocks.length ? rawLocks[i] : null,
      ),
    );
    return PaletteModel(
      id: id ?? this.id,
      name: name ?? this.name,
      mode: mode ?? this.mode,
      baseColor: baseColor ?? this.baseColor,
      colors: nextColors,
      lockedColors: nextLocks,
      tag: clearTag ? null : (tag ?? this.tag),
      updatedAt: clearUpdatedAt ? null : (updatedAt ?? this.updatedAt),
    );
  }

  Map<String, dynamic> toJson() {
    final map = <String, dynamic>{
      'id': id,
      'name': name,
      'mode': mode.wireValue,
      'baseColor': baseColor,
      'colors': colors.toList(growable: false),
      'lockedColors': lockedColors.toList(growable: false),
    };
    if (tag != null) map['tag'] = tag;
    if (updatedAt != null) map['updatedAt'] = updatedAt!.toUtc().toIso8601String();
    return map;
  }

  factory PaletteModel.fromJson(Map<String, dynamic> json) {
    final rawColors = json['colors'];
    final colors = rawColors is List
        ? rawColors.whereType<String>().toList(growable: false)
        : const <String>[];
    final rawLocks = json['lockedColors'];
    final locks = List<String?>.generate(colors.length, (i) {
      if (rawLocks is List && i < rawLocks.length && rawLocks[i] is String) {
        final s = rawLocks[i] as String;
        return s.isEmpty ? null : s;
      }
      return null;
    });
    DateTime? parsedDate;
    final rawUpdated = json['updatedAt'];
    if (rawUpdated is String && rawUpdated.isNotEmpty) {
      parsedDate = DateTime.tryParse(rawUpdated);
    }
    return PaletteModel(
      id: json['id'] is String && (json['id'] as String).isNotEmpty
          ? json['id'] as String
          : 'palette-current',
      name: json['name'] is String ? json['name'] as String : '',
      mode: HarmonyMode.fromWire(json['mode'] as String?),
      baseColor: json['baseColor'] is String && (json['baseColor'] as String).isNotEmpty
          ? json['baseColor'] as String
          : (colors.isNotEmpty ? colors.first : '#D4A359'),
      colors: List<String>.unmodifiable(colors),
      lockedColors: List<String?>.unmodifiable(locks),
      tag: json['tag'] is String ? json['tag'] as String : null,
      updatedAt: parsedDate,
    );
  }
}

/// Interactive color sample pin over an extracted photo.
class SamplePin {
  const SamplePin({
    required this.hex,
    required this.x,
    required this.y,
  });

  final String hex;
  final double x;
  final double y;

  SamplePin copyWith({String? hex, double? x, double? y}) => SamplePin(
        hex: hex ?? this.hex,
        x: x ?? this.x,
        y: y ?? this.y,
      );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SamplePin && other.hex == hex && other.x == x && other.y == y;

  @override
  int get hashCode => Object.hash(hex, x, y);

  @override
  String toString() => 'SamplePin(hex: $hex, x: $x, y: $y)';
}

/// Pair of palette indices that collapse perceptually under CVD simulation.
class CvdCollision {
  const CvdCollision({
    required this.a,
    required this.b,
    required this.distance,
  });

  final int a;
  final int b;
  final double distance;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CvdCollision && other.a == a && other.b == b && other.distance == distance;

  @override
  int get hashCode => Object.hash(a, b, distance);
}

/// WCAG 2.2 contrast conformance summary for a ratio.
class WcagTierResult {
  const WcagTierResult({
    required this.tier,
    required this.passNormal,
    required this.passLarge,
  });

  final String tier;
  final bool passNormal;
  final bool passLarge;
}

/// Result of decoding, downscaling, and extracting pins from encoded image bytes.
class ExtractedPhotoResult {
  const ExtractedPhotoResult({
    required this.rgba,
    required this.width,
    required this.height,
    required this.displayPngBytes,
    required this.pins,
  });

  final Uint8List rgba;
  final int width;
  final int height;
  final Uint8List displayPngBytes;
  final List<SamplePin> pins;
}

/// Result of sampling a live camera frame (YUV420 or BGRA).
class LiveCameraSample {
  const LiveCameraSample({
    required this.centerHex,
    required this.paletteHexes,
  });

  final String centerHex;
  final List<String> paletteHexes;
}
