import 'dart:isolate';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:image/image.dart' as img;

import 'color_engine.dart';
import 'models.dart';

class _CanonicalBucket {
  _CanonicalBucket({
    required this.count,
    required this.hex,
    required this.x,
    required this.y,
    required this.order,
  });

  int count;
  final String hex;
  final double x;
  final double y;
  final int order;
}

class _VibrantBucket {
  _VibrantBucket({
    required this.count,
    required this.sumR,
    required this.sumG,
    required this.sumB,
    required this.x,
    required this.y,
    required this.order,
  });

  int count;
  int sumR;
  int sumG;
  int sumB;
  final double x;
  final double y;
  final int order;
}

class _Candidate {
  _Candidate({
    required this.hex,
    required this.lab,
    required this.score,
    required this.x,
    required this.y,
    required this.order,
  });

  final String hex;
  final ({double L, double a, double b}) lab;
  final double score;
  final double x;
  final double y;
  final int order;
}

/// Photo and live camera palette extraction engine.
class ImageQuantizer {
  ImageQuantizer._();

  static const int _maxDisplaySide = 720;

  /// Direct Dart port of `extractSmartPaletteFromImageData` in `js/color-engine.js`.
  static List<SamplePin> extractFromRgba(
    Uint8List rgba,
    int width,
    int height, {
    int count = 5,
    ExtractMode mode = ExtractMode.vibrant,
  }) {
    if (width <= 0 || height <= 0 || rgba.length < 4) return const [];
    final want = ColorEngine.jsRound(count.toDouble()).clamp(2, 8);
    final totalPixels = width * height;
    final step = math.max(1, math.sqrt(totalPixels / 1800.0).floor());
    final denomX = math.max(1, width - 1);
    final denomY = math.max(1, height - 1);

    if (mode == ExtractMode.canonical) {
      final buckets = <int, _CanonicalBucket>{};
      var order = 0;
      for (var y = 0; y < height; y += step) {
        for (var x = 0; x < width; x += step) {
          final i = (y * width + x) * 4;
          if (i + 3 >= rgba.length) continue;
          if (rgba[i + 3] < 128) continue;
          final r = math.min(255, ColorEngine.jsRound(rgba[i] / 16.0) * 16);
          final g = math.min(255, ColorEngine.jsRound(rgba[i + 1] / 16.0) * 16);
          final b = math.min(255, ColorEngine.jsRound(rgba[i + 2] / 16.0) * 16);
          final key = (r << 16) | (g << 8) | b;
          final prev = buckets[key];
          if (prev != null) {
            prev.count += 1;
          } else {
            buckets[key] = _CanonicalBucket(
              count: 1,
              hex: '#${key.toRadixString(16).padLeft(6, '0').toUpperCase()}',
              x: x / denomX,
              y: y / denomY,
              order: order++,
            );
          }
        }
      }
      final sorted = buckets.values.toList()
        ..sort((a, b) {
          final cmp = b.count.compareTo(a.count);
          return cmp != 0 ? cmp : a.order.compareTo(b.order);
        });
      return sorted.take(want).map((entry) {
        return SamplePin(
          hex: entry.hex,
          x: double.parse(entry.x.clamp(0.04, 0.96).toStringAsFixed(4)),
          y: double.parse(entry.y.clamp(0.04, 0.96).toStringAsFixed(4)),
        );
      }).toList(growable: false);
    }

    // Vibrant / perceptually diverse quantization using OKLab distance spacing
    final buckets = <int, _VibrantBucket>{};
    var order = 0;
    for (var y = 0; y < height; y += step) {
      for (var x = 0; x < width; x += step) {
        final i = (y * width + x) * 4;
        if (i + 3 >= rgba.length) continue;
        if (rgba[i + 3] < 128) continue;
        final r = rgba[i];
        final g = rgba[i + 1];
        final b = rgba[i + 2];
        final key = ((r >> 4) << 8) | ((g >> 4) << 4) | (b >> 4);
        final prev = buckets[key];
        if (prev != null) {
          prev.count += 1;
          prev.sumR += r;
          prev.sumG += g;
          prev.sumB += b;
        } else {
          buckets[key] = _VibrantBucket(
            count: 1,
            sumR: r,
            sumG: g,
            sumB: b,
            x: x / denomX,
            y: y / denomY,
            order: order++,
          );
        }
      }
    }

    final candidates = buckets.values.map((b) {
      final r = ColorEngine.jsRound(b.sumR / b.count);
      final g = ColorEngine.jsRound(b.sumG / b.count);
      final bl = ColorEngine.jsRound(b.sumB / b.count);
      final hex = ColorEngine.hexFromRgb([r, g, bl]).toUpperCase();
      final lab = ColorEngine.hexToOklab(hex);
      final chroma = math.sqrt(lab.a * lab.a + lab.b * lab.b);
      final score = b.count * (1.0 + chroma * 2.2);
      return _Candidate(
        hex: hex,
        lab: lab,
        score: score,
        x: b.x,
        y: b.y,
        order: b.order,
      );
    }).toList()
      ..sort((a, b) {
        final cmp = b.score.compareTo(a.score);
        return cmp != 0 ? cmp : a.order.compareTo(b.order);
      });

    final picked = <_Candidate>[];
    var minDist = 0.14;
    while (picked.length < want && minDist >= 0.02) {
      for (final cand in candidates) {
        if (picked.length >= want) break;
        if (picked.any((p) => p.hex == cand.hex)) continue;
        final farEnough = picked.every((p) {
          final dl = p.lab.L - cand.lab.L;
          final da = p.lab.a - cand.lab.a;
          final db = p.lab.b - cand.lab.b;
          return math.sqrt(dl * dl + da * da + db * db) >= minDist;
        });
        if (farEnough) picked.add(cand);
      }
      minDist -= 0.03;
    }

    if (picked.length < want) {
      for (final cand in candidates) {
        if (picked.length >= want) break;
        if (!picked.any((p) => p.hex == cand.hex)) picked.add(cand);
      }
    }

    return picked.map((entry) {
      return SamplePin(
        hex: entry.hex,
        x: double.parse(entry.x.clamp(0.04, 0.96).toStringAsFixed(4)),
        y: double.parse(entry.y.clamp(0.04, 0.96).toStringAsFixed(4)),
      );
    }).toList(growable: false);
  }

  /// Decodes encoded photo bytes in a background isolate, bakes EXIF orientation,
  /// downscales the longest side to at most 720px, and returns RGBA + display PNG + pins.
  static Future<ExtractedPhotoResult> extractFromImageBytes(
    Uint8List encodedBytes, {
    int count = 5,
    ExtractMode mode = ExtractMode.vibrant,
  }) {
    return Isolate.run(() {
      final decoded = img.decodeImage(encodedBytes);
      if (decoded == null) {
        throw const FormatException('Could not decode image bytes.');
      }
      var oriented = img.bakeOrientation(decoded);
      if (oriented.width > _maxDisplaySide || oriented.height > _maxDisplaySide) {
        if (oriented.width >= oriented.height) {
          oriented = img.copyResize(oriented, width: _maxDisplaySide);
        } else {
          oriented = img.copyResize(oriented, height: _maxDisplaySide);
        }
      }
      final uint8Image = oriented.convert(format: img.Format.uint8, numChannels: 4);
      final w = uint8Image.width;
      final h = uint8Image.height;
      final rgba = Uint8List.fromList(
        uint8Image.getBytes(order: img.ChannelOrder.rgba),
      );
      final displayPng = Uint8List.fromList(img.encodePng(uint8Image));
      final pins = extractFromRgba(rgba, w, h, count: count, mode: mode);
      return ExtractedPhotoResult(
        rgba: rgba,
        width: w,
        height: h,
        displayPngBytes: displayPng,
        pins: pins,
      );
    });
  }

  /// Anti-noise averaged HEX sampling at normalized `(nx, ny)` coordinates.
  static String sampleHexAtNormalized(
    Uint8List rgba,
    int width,
    int height,
    double nx,
    double ny, {
    int radius = 3,
  }) {
    if (width <= 0 || height <= 0 || rgba.length < 4) return '#D4A359';
    final cx = ColorEngine.jsRound(nx.clamp(0.0, 1.0) * (width - 1));
    final cy = ColorEngine.jsRound(ny.clamp(0.0, 1.0) * (height - 1));
    final r = radius.clamp(0, 16);

    final x0 = (cx - r).clamp(0, width - 1);
    final x1 = (cx + r).clamp(0, width - 1);
    final y0 = (cy - r).clamp(0, height - 1);
    final y1 = (cy + r).clamp(0, height - 1);

    var sumR = 0;
    var sumG = 0;
    var sumB = 0;
    var hits = 0;

    var allSumR = 0;
    var allSumG = 0;
    var allSumB = 0;
    var allHits = 0;

    for (var y = y0; y <= y1; y++) {
      for (var x = x0; x <= x1; x++) {
        final i = (y * width + x) * 4;
        if (i + 3 >= rgba.length) continue;
        final pr = rgba[i];
        final pg = rgba[i + 1];
        final pb = rgba[i + 2];
        final pa = rgba[i + 3];
        allSumR += pr;
        allSumG += pg;
        allSumB += pb;
        allHits += 1;
        if (pa >= 128) {
          sumR += pr;
          sumG += pg;
          sumB += pb;
          hits += 1;
        }
      }
    }

    if (hits > 0) {
      return ColorEngine.hexFromRgb([sumR / hits, sumG / hits, sumB / hits])
          .toUpperCase();
    }
    if (allHits > 0) {
      return ColorEngine.hexFromRgb(
        [allSumR / allHits, allSumG / allHits, allSumB / allHits],
      ).toUpperCase();
    }
    return '#D4A359';
  }

  /// Fast live-camera sampling for Android `YUV_420_888` frames (planar or semi-planar).
  static LiveCameraSample sampleYuv420Frame({
    required Uint8List yPlane,
    required Uint8List uPlane,
    required Uint8List vPlane,
    required int width,
    required int height,
    required int yRowStride,
    required int uvRowStride,
    required int uvPixelStride,
    int sensorOrientation = 90,
  }) {
    if (width <= 0 || height <= 0 || yPlane.isEmpty || uPlane.isEmpty || vPlane.isEmpty) {
      return const LiveCameraSample(
        centerHex: '#D4A359',
        paletteHexes: ['#121110', '#24201B', '#D4A359', '#2589BD', '#F4F1EA'],
      );
    }

    final gridW = math.min(width, 40);
    final gridH = math.min(height, 40);
    final rgba = Uint8List(gridW * gridH * 4);

    // Map grid coordinates taking sensorOrientation into account so pins align sensibly
    final quarterTurns = ((sensorOrientation % 360) + 360) % 360;

    List<int> yuvToRgb(int px, int py) {
      final sx = px.clamp(0, width - 1);
      final sy = py.clamp(0, height - 1);
      final yIdx = sy * yRowStride + sx;
      final uvIdx = (sy >> 1) * uvRowStride + (sx >> 1) * uvPixelStride;
      final yVal = yIdx < yPlane.length ? (yPlane[yIdx] & 0xFF) : 0;
      final uVal = uvIdx < uPlane.length ? (uPlane[uvIdx] & 0xFF) - 128 : 0;
      final vVal = uvIdx < vPlane.length ? (vPlane[uvIdx] & 0xFF) - 128 : 0;
      final r = (yVal + 1.402 * vVal).round().clamp(0, 255);
      final g = (yVal - 0.344136 * uVal - 0.714136 * vVal).round().clamp(0, 255);
      final b = (yVal + 1.772 * uVal).round().clamp(0, 255);
      return [r, g, b];
    }

    for (var gy = 0; gy < gridH; gy++) {
      for (var gx = 0; gx < gridW; gx++) {
        final nx = gridW > 1 ? gx / (gridW - 1) : 0.5;
        final ny = gridH > 1 ? gy / (gridH - 1) : 0.5;
        double srcNx;
        double srcNy;
        if (quarterTurns == 90) {
          srcNx = ny;
          srcNy = 1.0 - nx;
        } else if (quarterTurns == 180) {
          srcNx = 1.0 - nx;
          srcNy = 1.0 - ny;
        } else if (quarterTurns == 270) {
          srcNx = 1.0 - ny;
          srcNy = nx;
        } else {
          srcNx = nx;
          srcNy = ny;
        }
        final rgb = yuvToRgb(
          (srcNx * (width - 1)).round(),
          (srcNy * (height - 1)).round(),
        );
        final outIdx = (gy * gridW + gx) * 4;
        rgba[outIdx] = rgb[0];
        rgba[outIdx + 1] = rgb[1];
        rgba[outIdx + 2] = rgb[2];
        rgba[outIdx + 3] = 255;
      }
    }

    // Center anti-noise patch directly from native resolution around frame center
    final cx = width ~/ 2;
    final cy = height ~/ 2;
    final patch = math.max(1, math.min(6, math.min(width, height) ~/ 20));
    var sumR = 0;
    var sumG = 0;
    var sumB = 0;
    var hits = 0;
    for (var dy = -patch; dy <= patch; dy++) {
      for (var dx = -patch; dx <= patch; dx++) {
        final rgb = yuvToRgb(cx + dx, cy + dy);
        sumR += rgb[0];
        sumG += rgb[1];
        sumB += rgb[2];
        hits += 1;
      }
    }
    final centerHex = hits > 0
        ? ColorEngine.hexFromRgb([sumR / hits, sumG / hits, sumB / hits]).toUpperCase()
        : '#D4A359';

    final pins = extractFromRgba(rgba, gridW, gridH, count: 5, mode: ExtractMode.vibrant);
    final paletteHexes = _ensureFiveColors(pins.map((p) => p.hex).toList(), centerHex);
    return LiveCameraSample(centerHex: centerHex, paletteHexes: paletteHexes);
  }

  /// Fast live-camera sampling for iOS `BGRA8888` frames.
  static LiveCameraSample sampleBgraFrame({
    required Uint8List bytes,
    required int width,
    required int height,
    required int bytesPerRow,
    int sensorOrientation = 0,
  }) {
    if (width <= 0 || height <= 0 || bytes.length < 4) {
      return const LiveCameraSample(
        centerHex: '#D4A359',
        paletteHexes: ['#121110', '#24201B', '#D4A359', '#2589BD', '#F4F1EA'],
      );
    }

    final gridW = math.min(width, 40);
    final gridH = math.min(height, 40);
    final rgba = Uint8List(gridW * gridH * 4);
    final quarterTurns = ((sensorOrientation % 360) + 360) % 360;

    List<int> bgraToRgb(int px, int py) {
      final sx = px.clamp(0, width - 1);
      final sy = py.clamp(0, height - 1);
      final idx = sy * bytesPerRow + sx * 4;
      if (idx + 2 >= bytes.length) return const [0, 0, 0];
      return [bytes[idx + 2], bytes[idx + 1], bytes[idx]];
    }

    for (var gy = 0; gy < gridH; gy++) {
      for (var gx = 0; gx < gridW; gx++) {
        final nx = gridW > 1 ? gx / (gridW - 1) : 0.5;
        final ny = gridH > 1 ? gy / (gridH - 1) : 0.5;
        double srcNx;
        double srcNy;
        if (quarterTurns == 90) {
          srcNx = ny;
          srcNy = 1.0 - nx;
        } else if (quarterTurns == 180) {
          srcNx = 1.0 - nx;
          srcNy = 1.0 - ny;
        } else if (quarterTurns == 270) {
          srcNx = 1.0 - ny;
          srcNy = nx;
        } else {
          srcNx = nx;
          srcNy = ny;
        }
        final rgb = bgraToRgb(
          (srcNx * (width - 1)).round(),
          (srcNy * (height - 1)).round(),
        );
        final outIdx = (gy * gridW + gx) * 4;
        rgba[outIdx] = rgb[0];
        rgba[outIdx + 1] = rgb[1];
        rgba[outIdx + 2] = rgb[2];
        rgba[outIdx + 3] = 255;
      }
    }

    final cx = width ~/ 2;
    final cy = height ~/ 2;
    final patch = math.max(1, math.min(6, math.min(width, height) ~/ 20));
    var sumR = 0;
    var sumG = 0;
    var sumB = 0;
    var hits = 0;
    for (var dy = -patch; dy <= patch; dy++) {
      for (var dx = -patch; dx <= patch; dx++) {
        final rgb = bgraToRgb(cx + dx, cy + dy);
        sumR += rgb[0];
        sumG += rgb[1];
        sumB += rgb[2];
        hits += 1;
      }
    }
    final centerHex = hits > 0
        ? ColorEngine.hexFromRgb([sumR / hits, sumG / hits, sumB / hits]).toUpperCase()
        : '#D4A359';

    final pins = extractFromRgba(rgba, gridW, gridH, count: 5, mode: ExtractMode.vibrant);
    final paletteHexes = _ensureFiveColors(pins.map((p) => p.hex).toList(), centerHex);
    return LiveCameraSample(centerHex: centerHex, paletteHexes: paletteHexes);
  }

  static List<String> _ensureFiveColors(List<String> extracted, String fallbackHex) {
    final result = List<String>.from(extracted);
    if (result.length >= 5) return result.take(5).toList(growable: false);
    final fallbackHarmony = ColorEngine.generatePalette(
      fallbackHex,
      HarmonyMode.shades,
      null,
    ).map((c) => ColorEngine.normalizeHex(c)).toList();
    for (final c in fallbackHarmony) {
      if (result.length >= 5) break;
      if (!result.contains(c)) result.add(c);
    }
    while (result.length < 5) {
      result.add(ColorEngine.normalizeHex(fallbackHex));
    }
    return result.take(5).toList(growable: false);
  }
}
