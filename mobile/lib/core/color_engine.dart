import 'dart:math' as math;

import 'models.dart';

/// Canonical Moodtone color math engine with 100% parity against `js/color-engine.js`,
/// extended with APCA-W3 (0.0.98G-4g) perceptual contrast.
class ColorEngine {
  ColorEngine._();

  static const double readableContrast = 4.6;

  // APCA-W3 0.0.98G-4g constants
  static const double _apcaSrgbTrc = 2.4;
  static const double _apcaRco = 0.2126729;
  static const double _apcaGco = 0.7151522;
  static const double _apcaBco = 0.0721750;
  static const double _apcaBlkThrs = 0.022;
  static const double _apcaBlkClmp = 1.414;
  static const double _apcaNormBg = 0.56;
  static const double _apcaNormTxt = 0.57;
  static const double _apcaRevTxt = 0.62;
  static const double _apcaRevBg = 0.65;
  static const double _apcaScaleBoW = 1.14;
  static const double _apcaScaleWoB = 1.14;
  static const double _apcaLoBoWOffset = 0.027;
  static const double _apcaLoWoBOffset = 0.027;
  static const double _apcaLoClip = 0.1;
  static const double _apcaDeltaYmin = 0.0005;

  static const List<List<double>> _cvdProtanopia = [
    [0.152286, 1.052583, -0.204868],
    [0.114503, 0.786281, 0.099216],
    [-0.003882, -0.048116, 1.051998],
  ];

  static const List<List<double>> _cvdDeuteranopia = [
    [0.367322, 0.860646, -0.227968],
    [0.280085, 0.672501, 0.047413],
    [-0.011820, 0.042940, 0.968881],
  ];

  static const List<List<double>> _cvdTritanopia = [
    [1.255528, -0.076749, -0.178779],
    [-0.078411, 0.930809, 0.147602],
    [0.004733, 0.691367, 0.303900],
  ];

  static final RegExp _hex6Regex = RegExp(r'^[0-9a-fA-F]{6}$');
  static final RegExp _hexWithHashRegex = RegExp(r'^#?([a-fA-F0-9]{2})([a-fA-F0-9]{2})([a-fA-F0-9]{2})$');
  static final math.Random _rng = math.Random();

  /// Matches JavaScript `Math.round()` semantics (round half toward +Infinity).
  static int jsRound(double value) {
    if (value.isNaN || value.isInfinite) return 0;
    final floored = value.floor();
    return (value - floored) >= 0.5 ? floored + 1 : floored;
  }

  static double _cbrt(double x) {
    if (x == 0) return 0;
    return x < 0
        ? -math.pow(-x, 1.0 / 3.0).toDouble()
        : math.pow(x, 1.0 / 3.0).toDouble();
  }

  static List<int>? parseHexColor(String? hex) {
    if (hex == null || hex.isEmpty) return null;
    var h = hex.trim().replaceFirst('#', '');
    if (h.length == 3) {
      h = '${h[0]}${h[0]}${h[1]}${h[1]}${h[2]}${h[2]}';
    }
    if (!_hex6Regex.hasMatch(h)) return null;
    return [
      int.parse(h.substring(0, 2), radix: 16),
      int.parse(h.substring(2, 4), radix: 16),
      int.parse(h.substring(4, 6), radix: 16),
    ];
  }

  static String normalizeHex(String? hex, [String fallback = '#D4A359']) {
    final rgb = parseHexColor(hex);
    if (rgb == null) return fallback.toUpperCase();
    return hexFromRgb(rgb).toUpperCase();
  }

  /// Returns lowercase `#rrggbb` matching `js/color-engine.js`.
  static String hexFromRgb(List<num> rgb) {
    final buf = StringBuffer('#');
    for (final n in rgb) {
      final clamped = jsRound(n.toDouble()).clamp(0, 255);
      buf.write(clamped.toRadixString(16).padLeft(2, '0'));
    }
    return buf.toString();
  }

  static double wcagLinear(num channel) {
    final c = channel / 255.0;
    return c <= 0.03928 ? c / 12.92 : math.pow((c + 0.055) / 1.055, 2.4).toDouble();
  }

  static double linearToSrgb(double linear) {
    final c = linear.clamp(0.0, 1.0);
    return c <= 0.0031308
        ? 12.92 * c
        : 1.055 * math.pow(c, 1.0 / 2.4).toDouble() - 0.055;
  }

  static double wcagLuminance(String? hex) {
    final rgb = parseHexColor(hex);
    if (rgb == null) return 0.0;
    return wcagLinear(rgb[0]) * 0.2126 +
        wcagLinear(rgb[1]) * 0.7152 +
        wcagLinear(rgb[2]) * 0.0722;
  }

  static double wcagContrast(String? a, String? b) {
    final la = wcagLuminance(a);
    final lb = wcagLuminance(b);
    final hi = math.max(la, lb);
    final lo = math.min(la, lb);
    return (hi + 0.05) / (lo + 0.05);
  }

  static WcagTierResult wcagTier(num ratio) {
    final r = ratio.toDouble();
    if (r >= 7.0) {
      return const WcagTierResult(tier: 'AAA', passNormal: true, passLarge: true);
    }
    if (r >= 4.5) {
      return const WcagTierResult(tier: 'AA', passNormal: true, passLarge: true);
    }
    if (r >= 3.0) {
      return const WcagTierResult(tier: 'AA Large', passNormal: false, passLarge: true);
    }
    return const WcagTierResult(tier: 'Fail', passNormal: false, passLarge: false);
  }

  /// SAPC / APCA-W3 0.0.98G-4g signed lightness contrast (`Lc`).
  /// Positive when dark text is on light background (BoW); negative for light text on dark background (WoB).
  static double apcaContrast(String textHex, String bgHex) {
    final txtRgb = parseHexColor(textHex);
    final bgRgb = parseHexColor(bgHex);
    if (txtRgb == null || bgRgb == null) return 0.0;

    var yTxt = _apcaRco * math.pow(txtRgb[0] / 255.0, _apcaSrgbTrc) +
        _apcaGco * math.pow(txtRgb[1] / 255.0, _apcaSrgbTrc) +
        _apcaBco * math.pow(txtRgb[2] / 255.0, _apcaSrgbTrc);
    var yBg = _apcaRco * math.pow(bgRgb[0] / 255.0, _apcaSrgbTrc) +
        _apcaGco * math.pow(bgRgb[1] / 255.0, _apcaSrgbTrc) +
        _apcaBco * math.pow(bgRgb[2] / 255.0, _apcaSrgbTrc);

    if (yTxt <= _apcaBlkThrs) {
      yTxt += math.pow(_apcaBlkThrs - yTxt, _apcaBlkClmp).toDouble();
    }
    if (yBg <= _apcaBlkThrs) {
      yBg += math.pow(_apcaBlkThrs - yBg, _apcaBlkClmp).toDouble();
    }

    if ((yBg - yTxt).abs() < _apcaDeltaYmin) return 0.0;

    double sapc;
    double output;
    if (yBg > yTxt) {
      sapc = (math.pow(yBg, _apcaNormBg).toDouble() -
              math.pow(yTxt, _apcaNormTxt).toDouble()) *
          _apcaScaleBoW;
      output = sapc < _apcaLoClip ? 0.0 : sapc - _apcaLoBoWOffset;
    } else {
      sapc = (math.pow(yBg, _apcaRevBg).toDouble() -
              math.pow(yTxt, _apcaRevTxt).toDouble()) *
          _apcaScaleWoB;
      output = sapc > -_apcaLoClip ? 0.0 : sapc + _apcaLoWoBOffset;
    }
    return output * 100.0;
  }

  static String mixHex(String a, String b, double t) {
    final colorA = parseHexColor(a);
    final colorB = parseHexColor(b);
    if (colorA == null || colorB == null) return a;
    return hexFromRgb([
      colorA[0] * (1.0 - t) + colorB[0] * t,
      colorA[1] * (1.0 - t) + colorB[1] * t,
      colorA[2] * (1.0 - t) + colorB[2] * t,
    ]);
  }

  static String getContrastTextColor(String? hex) {
    if (hex == null || hex.isEmpty) return '#000000';
    var clean = hex.replaceAll('#', '').trim();
    if (clean.length == 3) {
      clean = '${clean[0]}${clean[0]}${clean[1]}${clean[1]}${clean[2]}${clean[2]}';
    }
    if (!_hex6Regex.hasMatch(clean)) return '#000000';
    final r = int.parse(clean.substring(0, 2), radix: 16) / 255.0;
    final g = int.parse(clean.substring(2, 4), radix: 16) / 255.0;
    final b = int.parse(clean.substring(4, 6), radix: 16) / 255.0;
    double toLinear(double c) =>
        c <= 0.03928 ? c / 12.92 : math.pow((c + 0.055) / 1.055, 2.4).toDouble();
    final l = 0.2126 * toLinear(r) + 0.7152 * toLinear(g) + 0.0722 * toLinear(b);
    final contrastWhite = 1.05 / (l + 0.05);
    final contrastBlack = (l + 0.05) / 0.05;
    return contrastBlack >= contrastWhite ? '#000000' : '#ffffff';
  }

  static String contrastInk(String? hex) {
    final lum = wcagLuminance(hex);
    final darkLum = wcagLuminance('#121110');
    final lightLum = wcagLuminance('#F4F1EA');
    double ratio(double a, double b) => (math.max(a, b) + 0.05) / (math.min(a, b) + 0.05);
    return ratio(lum, darkLum) >= ratio(lum, lightLum) ? '#121110' : '#F4F1EA';
  }

  static ({String bg, String fg}) readableFillPair(String? accent) {
    final source = parseHexColor(accent) != null ? accent! : '#D4A359';
    const dark = '#121110';
    const light = '#F4F1EA';
    final darkRatio = wcagContrast(dark, source);
    final lightRatio = wcagContrast(light, source);
    final preferDark = darkRatio >= lightRatio;
    final ink = preferDark ? dark : light;
    if ((preferDark ? darkRatio : lightRatio) >= readableContrast) {
      return (bg: source, fg: ink);
    }
    final toward = preferDark ? '#ffffff' : '#000000';
    var lo = 0.0;
    var hi = 1.0;
    var bg = source;
    for (var i = 0; i < 20; i++) {
      final mid = (lo + hi) / 2.0;
      final next = mixHex(source, toward, mid);
      if (wcagContrast(ink, next) >= readableContrast) {
        bg = next;
        hi = mid;
      } else {
        lo = mid;
      }
    }
    var guard = 0;
    while (wcagContrast(ink, bg) < 4.55 && guard < 8) {
      hi = math.min(1.0, hi + 0.02);
      bg = mixHex(source, toward, hi);
      guard += 1;
    }
    return (bg: bg, fg: ink);
  }

  static ({int h, int s, int l}) hexToHsl(String? hex) {
    if (hex == null) return (h: 0, s: 0, l: 0);
    final match = _hexWithHashRegex.firstMatch(hex.trim());
    if (match == null) return (h: 0, s: 0, l: 0);
    final r = int.parse(match.group(1)!, radix: 16) / 255.0;
    final g = int.parse(match.group(2)!, radix: 16) / 255.0;
    final b = int.parse(match.group(3)!, radix: 16) / 255.0;
    final max = math.max(r, math.max(g, b));
    final min = math.min(r, math.min(g, b));
    double h;
    double s;
    final l = (max + min) / 2.0;
    if (max == min) {
      h = 0.0;
      s = 0.0;
    } else {
      final d = max - min;
      s = l > 0.5 ? d / (2.0 - max - min) : d / (max + min);
      if (max == r) {
        h = (g - b) / d + (g < b ? 6.0 : 0.0);
      } else if (max == g) {
        h = (b - r) / d + 2.0;
      } else {
        h = (r - g) / d + 4.0;
      }
      h /= 6.0;
    }
    return (h: jsRound(h * 360.0), s: jsRound(s * 100.0), l: jsRound(l * 100.0));
  }

  static String hslToHex(num h, num s, num l) {
    final lNorm = l / 100.0;
    final a = (s * math.min(lNorm, 1.0 - lNorm)) / 100.0;
    String channel(int n) {
      final k = (n + h / 30.0).remainder(12.0);
      final color = lNorm - a * math.max(math.min(k - 3.0, 9.0 - k).clamp(-double.infinity, 1.0), -1.0);
      return jsRound(255.0 * color).clamp(0, 255).toRadixString(16).padLeft(2, '0');
    }

    return '#${channel(0)}${channel(8)}${channel(4)}';
  }

  static String hexToRgbString(String? hex) {
    final rgb = parseHexColor(hex);
    return rgb != null ? '${rgb[0]}, ${rgb[1]}, ${rgb[2]}' : '';
  }

  static String hexToCmykString(String? hex) {
    final rgb = parseHexColor(hex);
    if (rgb == null) return '';
    final r = rgb[0] / 255.0;
    final g = rgb[1] / 255.0;
    final b = rgb[2] / 255.0;
    final k = 1.0 - math.max(r, math.max(g, b));
    if (k == 1.0) return '0, 0, 0, 100';
    final c = jsRound(((1.0 - r - k) / (1.0 - k)) * 100.0);
    final m = jsRound(((1.0 - g - k) / (1.0 - k)) * 100.0);
    final y = jsRound(((1.0 - b - k) / (1.0 - k)) * 100.0);
    return '$c, $m, $y, ${jsRound(k * 100.0)}';
  }

  // OKLab / OKLCH (Björn Ottosson exact matrices)
  static ({double L, double a, double b}) linearRgbToOklab(double r, double g, double b) {
    final l = 0.4122214708 * r + 0.5363325363 * g + 0.0514459929 * b;
    final m = 0.2119034982 * r + 0.6806995451 * g + 0.1073969566 * b;
    final s = 0.0883024619 * r + 0.2817188376 * g + 0.6299787005 * b;

    final l_ = _cbrt(l);
    final m_ = _cbrt(m);
    final s_ = _cbrt(s);

    return (
      L: 0.2104542553 * l_ + 0.7936177850 * m_ - 0.0040720468 * s_,
      a: 1.9779984951 * l_ - 2.4285922050 * m_ + 0.4505937099 * s_,
      b: 0.0259040371 * l_ + 0.7827717662 * m_ - 0.8086757660 * s_,
    );
  }

  static List<double> oklabToLinearRgb(double L, double a, double b) {
    final l_ = L + 0.3963377774 * a + 0.2158037573 * b;
    final m_ = L - 0.1055613458 * a - 0.0638541728 * b;
    final s_ = L - 0.0894841775 * a - 1.2914855480 * b;

    final l = l_ * l_ * l_;
    final m = m_ * m_ * m_;
    final s = s_ * s_ * s_;

    return [
      4.0767416621 * l - 3.3077115913 * m + 0.2309699292 * s,
      -1.2684380046 * l + 2.6097574011 * m - 0.3413193965 * s,
      -0.0041960863 * l - 0.7034186147 * m + 1.7076147010 * s,
    ];
  }

  static ({double L, double a, double b}) hexToOklab(String? hex) {
    final rgb = parseHexColor(hex);
    if (rgb == null) return (L: 0.0, a: 0.0, b: 0.0);
    return linearRgbToOklab(wcagLinear(rgb[0]), wcagLinear(rgb[1]), wcagLinear(rgb[2]));
  }

  static String oklabToHex(double L, double a, double b) {
    final rgb = oklabToLinearRgb(L, a, b);
    return hexFromRgb([
      linearToSrgb(rgb[0]) * 255.0,
      linearToSrgb(rgb[1]) * 255.0,
      linearToSrgb(rgb[2]) * 255.0,
    ]).toUpperCase();
  }

  static ({double l, double c, int h}) hexToOklch(String? hex) {
    final lab = hexToOklab(hex);
    final c = math.sqrt(lab.a * lab.a + lab.b * lab.b);
    var h = (math.atan2(lab.b, lab.a) * 180.0) / math.pi;
    if (h < 0) h += 360.0;
    if (c < 0.0005) h = 0.0;
    return (
      l: double.parse(lab.L.clamp(0.0, 1.0).toStringAsFixed(3)),
      c: double.parse(c.toStringAsFixed(3)),
      h: jsRound(h) % 360,
    );
  }

  static String oklchToHex(num l, num c, num h) {
    final clampedL = l.toDouble().clamp(0.0, 1.0);
    final chroma = c.toDouble().clamp(0.0, 0.4);
    final rad = (h.toDouble() * math.pi) / 180.0;
    bool inGamut(List<double> v) =>
        v.every((ch) => ch >= -0.0005 && ch <= 1.0005);

    var rgb = oklabToLinearRgb(clampedL, chroma * math.cos(rad), chroma * math.sin(rad));
    if (!inGamut(rgb)) {
      var lo = 0.0;
      var hi = chroma;
      for (var i = 0; i < 16; i++) {
        final mid = (lo + hi) / 2.0;
        final test = oklabToLinearRgb(clampedL, mid * math.cos(rad), mid * math.sin(rad));
        if (inGamut(test)) {
          lo = mid;
          rgb = test;
        } else {
          hi = mid;
        }
      }
      rgb = oklabToLinearRgb(clampedL, lo * math.cos(rad), lo * math.sin(rad));
    }
    return hexFromRgb([
      linearToSrgb(rgb[0]) * 255.0,
      linearToSrgb(rgb[1]) * 255.0,
      linearToSrgb(rgb[2]) * 255.0,
    ]).toUpperCase();
  }

  static String formatOklch(String? hex) {
    final oklch = hexToOklch(hex);
    return '${jsRound(oklch.l * 100.0)}% ${oklch.c.toStringAsFixed(3)} ${oklch.h}°';
  }

  static String formatColorValue(String? hex, ColorDisplayFormat format) {
    final norm = normalizeHex(hex);
    switch (format) {
      case ColorDisplayFormat.oklch:
        return formatOklch(norm);
      case ColorDisplayFormat.hsl:
        final h = hexToHsl(norm);
        return '${h.h}° ${h.s}% ${h.l}%';
      case ColorDisplayFormat.rgb:
        return hexToRgbString(norm);
      case ColorDisplayFormat.cmyk:
        return hexToCmykString(norm);
      case ColorDisplayFormat.hex:
        return norm;
    }
  }

  static String interpolateOklabHex(String hexA, String hexB, [double t = 0.5]) {
    final a = hexToOklab(hexA);
    final b = hexToOklab(hexB);
    return oklabToHex(
      a.L + (b.L - a.L) * t,
      a.a + (b.a - a.a) * t,
      a.b + (b.b - a.b) * t,
    );
  }

  static double oklabDistance(String hexA, String hexB) {
    final a = hexToOklab(hexA);
    final b = hexToOklab(hexB);
    final dl = a.L - b.L;
    final da = a.a - b.a;
    final db = a.b - b.b;
    return math.sqrt(dl * dl + da * da + db * db);
  }

  static List<String> generateTonalRamp(String hex, [int steps = 9]) {
    final oklch = hexToOklch(hex);
    final out = <String>[];
    final count = jsRound(steps.toDouble()).clamp(3, 13);
    const minL = 0.16;
    const maxL = 0.94;
    for (var i = 0; i < count; i++) {
      final t = count == 1 ? 0.5 : i / (count - 1);
      final l = minL + (maxL - minL) * t;
      final bell = math.sin(math.pi * (0.12 + t * 0.76));
      out.add(oklchToHex(l, math.max(0.0, oklch.c * bell), oklch.h));
    }
    return out;
  }

  static String simulateCvd(String? hex, CvdType type) {
    final norm = normalizeHex(hex);
    if (type == CvdType.normal) return norm;
    final rgb = parseHexColor(norm);
    if (rgb == null) return norm;
    final r = wcagLinear(rgb[0]);
    final g = wcagLinear(rgb[1]);
    final b = wcagLinear(rgb[2]);

    if (type == CvdType.achromatopsia) {
      final lum = 0.2126 * r + 0.7152 * g + 0.0722 * b;
      final v = linearToSrgb(lum) * 255.0;
      return hexFromRgb([v, v, v]).toUpperCase();
    }

    final m = switch (type) {
      CvdType.protanopia => _cvdProtanopia,
      CvdType.deuteranopia => _cvdDeuteranopia,
      CvdType.tritanopia => _cvdTritanopia,
      _ => null,
    };
    if (m == null) return norm;
    final nr = m[0][0] * r + m[0][1] * g + m[0][2] * b;
    final ng = m[1][0] * r + m[1][1] * g + m[1][2] * b;
    final nb = m[2][0] * r + m[2][1] * g + m[2][2] * b;
    return hexFromRgb([
      linearToSrgb(nr) * 255.0,
      linearToSrgb(ng) * 255.0,
      linearToSrgb(nb) * 255.0,
    ]).toUpperCase();
  }

  static List<CvdCollision> findCvdCollisions(
    List<String> colors,
    CvdType type, {
    double threshold = 0.06,
  }) {
    if (type == CvdType.normal) return const [];
    final sim = colors.map((c) => simulateCvd(c, type)).toList(growable: false);
    final pairs = <CvdCollision>[];
    for (var i = 0; i < sim.length; i++) {
      for (var j = i + 1; j < sim.length; j++) {
        final dist = oklabDistance(sim[i], sim[j]);
        if (dist < threshold) {
          pairs.add(CvdCollision(
            a: i,
            b: j,
            distance: double.parse(dist.toStringAsFixed(3)),
          ));
        }
      }
    }
    return pairs;
  }

  /// Exact Moodinfinite / Moodtone web palette generator (bit-for-bit parity).
  static List<String> generatePalette(
    String? baseHexInput,
    HarmonyMode mode,
    List<String?>? lockedColors,
  ) {
    String baseHex;
    if (baseHexInput == null || baseHexInput.trim().isEmpty) {
      baseHex = '#D4A359';
    } else {
      var cleanBase = baseHexInput.trim().replaceFirst(RegExp(r'^#'), '');
      if (cleanBase.length == 3) {
        cleanBase =
            '${cleanBase[0]}${cleanBase[0]}${cleanBase[1]}${cleanBase[1]}${cleanBase[2]}${cleanBase[2]}';
      }
      baseHex = _hex6Regex.hasMatch(cleanBase) ? '#$cleanBase' : '#D4A359';
    }

    final hsl = hexToHsl(baseHex);
    List<String> colors;

    switch (mode) {
      case HarmonyMode.shades:
        final l = hsl.l;
        if (l == 0) {
          colors = [
            baseHex,
            hslToHex(hsl.h, hsl.s, 12),
            hslToHex(hsl.h, hsl.s, 25),
            hslToHex(hsl.h, hsl.s, 50),
            hslToHex(hsl.h, hsl.s, 75),
          ];
        } else if (l == 100) {
          colors = [
            hslToHex(hsl.h, hsl.s, 25),
            hslToHex(hsl.h, hsl.s, 50),
            hslToHex(hsl.h, hsl.s, 75),
            hslToHex(hsl.h, hsl.s, 88),
            baseHex,
          ];
        } else {
          int l0, l1, l3, l4;
          if (l >= 45) {
            l1 = l - 20;
            l0 = l - 40;
          } else {
            l1 = math.max(5, jsRound(l * 0.6));
            l0 = math.max(0, jsRound(l * 0.25));
            if (l1 >= l) l1 = math.max(3, l - 1);
            if (l0 >= l1) l0 = math.max(0, l1 - 3);
          }
          if (l <= 55) {
            l3 = l + 20;
            l4 = l + 40;
          } else {
            l3 = math.min(95, jsRound(l + (100 - l) * 0.4));
            l4 = math.min(100, jsRound(l + (100 - l) * 0.75));
            if (l3 <= l) l3 = math.min(97, l + 1);
            if (l4 <= l3) l4 = math.min(100, l3 + 3);
          }
          colors = [
            hslToHex(hsl.h, hsl.s, l0),
            hslToHex(hsl.h, hsl.s, l1),
            baseHex,
            hslToHex(hsl.h, hsl.s, l3),
            hslToHex(hsl.h, hsl.s, l4),
          ];
        }
      case HarmonyMode.tones:
        final s = hsl.s;
        if (s == 0) {
          colors = [
            baseHex,
            hslToHex(hsl.h, 15, hsl.l),
            hslToHex(hsl.h, 30, hsl.l),
            hslToHex(hsl.h, 55, hsl.l),
            hslToHex(hsl.h, 80, hsl.l),
          ];
        } else if (s == 100) {
          colors = [
            hslToHex(hsl.h, 25, hsl.l),
            hslToHex(hsl.h, 50, hsl.l),
            hslToHex(hsl.h, 75, hsl.l),
            hslToHex(hsl.h, 88, hsl.l),
            baseHex,
          ];
        } else {
          int s0, s1, s3, s4;
          if (s >= 45) {
            s1 = s - 20;
            s0 = s - 40;
          } else {
            s1 = math.max(5, jsRound(s * 0.6));
            s0 = math.max(0, jsRound(s * 0.25));
            if (s1 >= s) s1 = math.max(3, s - 1);
            if (s0 >= s1) s0 = math.max(0, s1 - 3);
          }
          if (s <= 55) {
            s3 = s + 20;
            s4 = s + 40;
          } else {
            s3 = math.min(95, jsRound(s + (100 - s) * 0.4));
            s4 = math.min(100, jsRound(s + (100 - s) * 0.75));
            if (s3 <= s) s3 = math.min(97, s + 1);
            if (s4 <= s3) s4 = math.min(100, s3 + 3);
          }
          colors = [
            hslToHex(hsl.h, s0, hsl.l),
            hslToHex(hsl.h, s1, hsl.l),
            baseHex,
            hslToHex(hsl.h, s3, hsl.l),
            hslToHex(hsl.h, s4, hsl.l),
          ];
        }
      case HarmonyMode.harmonies:
        colors = [
          hslToHex((hsl.h - 30 + 360) % 360, hsl.s, hsl.l),
          hslToHex((hsl.h - 15 + 360) % 360, hsl.s, hsl.l),
          baseHex,
          hslToHex((hsl.h + 15) % 360, hsl.s, hsl.l),
          hslToHex((hsl.h + 30) % 360, hsl.s, hsl.l),
        ];
      case HarmonyMode.complementary:
        final comp = (hsl.h + 180) % 360;
        colors = [
          baseHex,
          hslToHex((hsl.h + 30) % 360, hsl.s, hsl.l),
          hslToHex((hsl.h + 90) % 360, hsl.s, hsl.l),
          hslToHex((hsl.h + 150) % 360, hsl.s, hsl.l),
          hslToHex(comp, hsl.s, hsl.l),
        ];
      case HarmonyMode.splitComplementary:
        final splitA = (hsl.h + 150) % 360;
        final splitB = (hsl.h + 210) % 360;
        colors = [
          hslToHex(splitA, hsl.s, math.max(5, hsl.l - 15)),
          hslToHex(splitA, hsl.s, hsl.l),
          baseHex,
          hslToHex(splitB, hsl.s, hsl.l),
          hslToHex(splitB, hsl.s, math.min(95, hsl.l + 15)),
        ];
      case HarmonyMode.triadic:
        final t1 = (hsl.h + 120) % 360;
        final t2 = (hsl.h + 240) % 360;
        colors = [
          hslToHex(t2, hsl.s, hsl.l),
          hslToHex(t2, hsl.s, math.min(95, hsl.l + 15)),
          baseHex,
          hslToHex(t1, hsl.s, math.min(95, hsl.l + 15)),
          hslToHex(t1, hsl.s, hsl.l),
        ];
      case HarmonyMode.tetradic:
        colors = [
          baseHex,
          hslToHex((hsl.h + 90) % 360, hsl.s, hsl.l),
          hslToHex((hsl.h + 180) % 360, hsl.s, hsl.l),
          hslToHex((hsl.h + 270) % 360, hsl.s, hsl.l),
          hslToHex((hsl.h + 45) % 360, hsl.s, math.min(95, hsl.l + 10)),
        ];
      case HarmonyMode.monochromatic:
        String step(int offset, [int sDelta = 0]) => hslToHex(
              hsl.h,
              (hsl.s + sDelta).clamp(8, 100),
              (hsl.l + offset).clamp(8, 94),
            );
        colors = [
          step(-28, 6),
          step(-14, 3),
          baseHex,
          step(14, -4),
          step(28, -8),
        ];
      case HarmonyMode.tints:
        colors = [
          mixHex(baseHex, '#121110', 0.45),
          mixHex(baseHex, '#121110', 0.2),
          baseHex,
          mixHex(baseHex, '#ffffff', 0.35),
          mixHex(baseHex, '#ffffff', 0.68),
        ];
    }

    // Duplicate-swatch nudge logic
    for (var i = 0; i < colors.length - 1; i++) {
      if (colors[i].toLowerCase() == colors[i + 1].toLowerCase()) {
        final targetIdx =
            colors[i].toLowerCase() == baseHex.toLowerCase() ? i + 1 : i;
        final parsed = hexToHsl(colors[targetIdx]);
        final nudgedL = parsed.l > 50
            ? math.max(0, parsed.l - 4)
            : math.min(100, parsed.l + 4);
        final nudged = hslToHex(parsed.h, parsed.s, nudgedL);
        final neighbor = targetIdx == i ? colors[i + 1] : colors[i];
        if (nudged.toLowerCase() != neighbor.toLowerCase()) {
          colors[targetIdx] = nudged;
        } else {
          final val = int.parse(colors[targetIdx].substring(1), radix: 16);
          final shifted = val > 0 ? val - 0x010101 : 0x010101;
          colors[targetIdx] = '#${shifted.toRadixString(16).padLeft(6, '0')}';
        }
      }
    }

    if (lockedColors != null && lockedColors.isNotEmpty) {
      for (var i = 0; i < lockedColors.length && i < colors.length; i++) {
        final lockedHex = lockedColors[i];
        if (lockedHex != null && lockedHex.isNotEmpty) {
          colors[i] = lockedHex;
        }
      }
    }

    return colors;
  }

  static bool isBaseSwatchIndex(PaletteModel palette, int index) {
    final colors = palette.colors;
    final baseColor = palette.baseColor.toLowerCase();
    final firstMatch = colors.indexWhere((c) => c.toLowerCase() == baseColor);
    if (firstMatch != -1) return index == firstMatch;
    final bHsl = hexToHsl(baseColor);
    if (palette.mode == HarmonyMode.shades) {
      if (bHsl.l == 0) return index == 0;
      if (bHsl.l == 100) return index == colors.length - 1;
      return index == 2;
    }
    if (palette.mode == HarmonyMode.tones) {
      if (bHsl.s == 0) return index == 0;
      if (bHsl.s == 100) return index == colors.length - 1;
      return index == 2;
    }
    if (palette.mode == HarmonyMode.complementary ||
        palette.mode == HarmonyMode.tetradic) {
      return index == 0;
    }
    return index == 2;
  }

  static const Map<String, String> _diacritics = {
    'à': 'a', 'á': 'a', 'â': 'a', 'ã': 'a', 'ä': 'a', 'å': 'a', 'ā': 'a', 'ă': 'a', 'ą': 'a',
    'è': 'e', 'é': 'e', 'ê': 'e', 'ë': 'e', 'ē': 'e', 'ĕ': 'e', 'ė': 'e', 'ę': 'e', 'ě': 'e',
    'ì': 'i', 'í': 'i', 'î': 'i', 'ï': 'i', 'ĩ': 'i', 'ī': 'i', 'ĭ': 'i', 'į': 'i', 'ı': 'i',
    'ò': 'o', 'ó': 'o', 'ô': 'o', 'õ': 'o', 'ö': 'o', 'ø': 'o', 'ō': 'o', 'ŏ': 'o', 'ő': 'o',
    'ù': 'u', 'ú': 'u', 'û': 'u', 'ü': 'u', 'ũ': 'u', 'ū': 'u', 'ŭ': 'u', 'ů': 'u', 'ű': 'u', 'ų': 'u',
    'ñ': 'n', 'ń': 'n', 'ň': 'n', 'ņ': 'n',
    'ç': 'c', 'ć': 'c', 'ĉ': 'c', 'ċ': 'c', 'č': 'c',
    'ý': 'y', 'ÿ': 'y', 'ŷ': 'y',
    'ś': 's', 'ŝ': 's', 'ş': 's', 'š': 's',
    'ź': 'z', 'ż': 'z', 'ž': 'z',
    'ď': 'd', 'đ': 'd', 'ř': 'r', 'ť': 't', 'ĺ': 'l', 'ľ': 'l', 'ł': 'l',
  };

  static String slugifyName([String name = 'moodtone-palette']) {
    final source = name.isEmpty ? 'moodtone-palette' : name;
    final lower = source.toLowerCase();
    final folded = StringBuffer();
    for (final rune in lower.runes) {
      // Strip Unicode combining diacritical marks (U+0300..U+036F)
      if (rune >= 0x0300 && rune <= 0x036f) continue;
      final ch = String.fromCharCode(rune);
      folded.write(_diacritics[ch] ?? ch);
    }
    final slug = folded
        .toString()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '-')
        .replaceAll(RegExp(r'^-+|-+$'), '');
    return slug.isEmpty ? 'moodtone-palette' : slug;
  }

  /// Generates a balanced, pleasant random seed hex avoiding muddy blacks/whites.
  static String randomPleasantHex([math.Random? random]) {
    final r = random ?? _rng;
    final h = r.nextInt(360);
    final s = 42 + r.nextInt(46); // 42%..87%
    final l = 34 + r.nextInt(30); // 34%..63%
    return hslToHex(h, s, l).toUpperCase();
  }
}
