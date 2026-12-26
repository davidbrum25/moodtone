import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import '../core/color_engine.dart';

// Arena & Silicio v1.2 local visual tokens
const Color _kBg = Color(0xFF121110);
const Color _kSurface = Color(0xFF1E1B17);
const Color _kBorder = Color(0xFF2E2A24);
const Color _kInk = Color(0xFFF4F1EA);
const Color _kGold = Color(0xFFD4A359);

/// Precision nearest-neighbor pixel magnifying loupe displayed while dragging
/// a color sample pin across an image.
///
/// Uses a sharp `0px` architectural frame with a double hairline `#121110` +
/// `#F4F1EA` border, `#D4A359` crosshair reticle, and a floating pill readout
/// showing the exact sampled HEX value.
class MagnifierLoupe extends StatelessWidget {
  const MagnifierLoupe({
    super.key,
    required this.rgba,
    required this.imageWidth,
    required this.imageHeight,
    required this.normalizedX,
    required this.normalizedY,
    required this.hex,
    this.size = 112.0,
    this.pixelRadius = 6,
    this.showHexAbove = false,
    this.pinIndex,
  });

  final Uint8List rgba;
  final int imageWidth;
  final int imageHeight;
  final double normalizedX;
  final double normalizedY;
  final String hex;
  final double size;
  final int pixelRadius;
  final bool showHexAbove;
  final int? pinIndex;

  @override
  Widget build(BuildContext context) {
    final normHex = ColorEngine.normalizeHex(hex);
    final pill = _HexReadoutPill(hex: normHex, pinIndex: pinIndex);
    final frame = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: _kBg,
        border: Border.all(color: _kBg, width: 2),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.65),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Container(
        decoration: BoxDecoration(
          border: Border.all(color: _kInk, width: 1.5),
        ),
        child: CustomPaint(
          size: Size.square(size - 7),
          painter: _PixelZoomPainter(
            rgba: rgba,
            imageWidth: imageWidth,
            imageHeight: imageHeight,
            normalizedX: normalizedX,
            normalizedY: normalizedY,
            pixelRadius: pixelRadius,
          ),
        ),
      ),
    );

    return IgnorePointer(
      child: RepaintBoundary(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: showHexAbove
              ? [pill, const SizedBox(height: 6), frame]
              : [frame, const SizedBox(height: 6), pill],
        ),
      ),
    );
  }
}

class _HexReadoutPill extends StatelessWidget {
  const _HexReadoutPill({required this.hex, this.pinIndex});

  final String hex;
  final int? pinIndex;

  @override
  Widget build(BuildContext context) {
    final parsed = ColorEngine.parseHexColor(hex);
    final swatchColor = parsed == null
        ? _kGold
        : Color.fromARGB(255, parsed[0], parsed[1], parsed[2]);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: _kSurface.withValues(alpha: 0.96),
        borderRadius: BorderRadius.circular(9999),
        border: Border.all(color: _kBorder, width: 1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.45),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 11,
            height: 11,
            decoration: BoxDecoration(
              color: swatchColor,
              border: Border.all(
                color: _kInk.withValues(alpha: 0.45),
                width: 0.75,
              ),
            ),
          ),
          const SizedBox(width: 6),
          if (pinIndex != null) ...[
            Text(
              '#$pinIndex',
              style: const TextStyle(
                fontFamily: 'Outfit',
                fontSize: 10,
                fontWeight: FontWeight.w800,
                color: _kGold,
                letterSpacing: 0.4,
              ),
            ),
            const SizedBox(width: 5),
          ],
          Text(
            hex,
            style: const TextStyle(
              fontFamily: 'Outfit',
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: _kInk,
              letterSpacing: 0.6,
              fontFeatures: [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}

class _PixelZoomPainter extends CustomPainter {
  const _PixelZoomPainter({
    required this.rgba,
    required this.imageWidth,
    required this.imageHeight,
    required this.normalizedX,
    required this.normalizedY,
    required this.pixelRadius,
  });

  final Uint8List rgba;
  final int imageWidth;
  final int imageHeight;
  final double normalizedX;
  final double normalizedY;
  final int pixelRadius;

  @override
  void paint(Canvas canvas, Size size) {
    if (imageWidth <= 0 || imageHeight <= 0 || rgba.length < 4) {
      canvas.drawRect(Offset.zero & size, Paint()..color = _kBg);
      return;
    }

    final radius = pixelRadius.clamp(2, 12);
    final gridCount = radius * 2 + 1;
    final cellW = size.width / gridCount;
    final cellH = size.height / gridCount;

    final cx = ColorEngine.jsRound(
      normalizedX.clamp(0.0, 1.0) * (imageWidth - 1),
    );
    final cy = ColorEngine.jsRound(
      normalizedY.clamp(0.0, 1.0) * (imageHeight - 1),
    );

    final pixelPaint = Paint()..isAntiAlias = false;

    for (var dy = -radius; dy <= radius; dy++) {
      for (var dx = -radius; dx <= radius; dx++) {
        final sx = cx + dx;
        final sy = cy + dy;
        final left = (dx + radius) * cellW;
        final top = (dy + radius) * cellH;
        // Slight +0.3 overlap avoids subpixel hairline seams between cells.
        final rect = Rect.fromLTWH(left, top, cellW + 0.3, cellH + 0.3);

        if (sx < 0 || sx >= imageWidth || sy < 0 || sy >= imageHeight) {
          final isEven = ((dx + dy) & 1) == 0;
          pixelPaint.color =
              isEven ? const Color(0xFF181613) : const Color(0xFF231F1B);
          canvas.drawRect(rect, pixelPaint);
          continue;
        }

        final idx = (sy * imageWidth + sx) * 4;
        if (idx + 3 >= rgba.length) {
          pixelPaint.color = _kBg;
        } else {
          final a = rgba[idx + 3];
          if (a < 255) {
            final isEven = ((dx + dy) & 1) == 0;
            pixelPaint.color =
                isEven ? const Color(0xFF2B2620) : const Color(0xFF1A1714);
            canvas.drawRect(rect, pixelPaint);
          }
          pixelPaint.color = Color.fromARGB(
            a,
            rgba[idx],
            rgba[idx + 1],
            rgba[idx + 2],
          );
        }
        canvas.drawRect(rect, pixelPaint);
      }
    }

    // Subtle pixel grid when cells are large enough to inspect clearly.
    if (cellW >= 6.0) {
      final gridPaint = Paint()
        ..color = Colors.black.withValues(alpha: 0.16)
        ..strokeWidth = 0.6;
      for (var i = 1; i < gridCount; i++) {
        final x = i * cellW;
        final y = i * cellH;
        canvas.drawLine(Offset(x, 0), Offset(x, size.height), gridPaint);
        canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
      }
    }

    // Gold crosshair ticks extending from frame edges toward the center pixel.
    final centerRect = Rect.fromLTWH(
      radius * cellW,
      radius * cellH,
      cellW,
      cellH,
    );
    final midX = centerRect.center.dx;
    final midY = centerRect.center.dy;
    final tickPaint = Paint()
      ..color = _kGold.withValues(alpha: 0.85)
      ..strokeWidth = 1.25;

    canvas.drawLine(Offset(midX, 0), Offset(midX, centerRect.top - 3), tickPaint);
    canvas.drawLine(
      Offset(midX, centerRect.bottom + 3),
      Offset(midX, size.height),
      tickPaint,
    );
    canvas.drawLine(Offset(0, midY), Offset(centerRect.left - 3, midY), tickPaint);
    canvas.drawLine(
      Offset(centerRect.right + 3, midY),
      Offset(size.width, midY),
      tickPaint,
    );

    // Double-bordered target pixel frame for unambiguous reading over any hue.
    canvas.drawRect(
      centerRect.inflate(1.2),
      Paint()
        ..color = _kBg.withValues(alpha: 0.9)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4,
    );
    canvas.drawRect(
      centerRect,
      Paint()
        ..color = _kGold
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6,
    );

    // Inner corner accents inside the frame corners.
    const cornerLen = 10.0;
    final cornerPaint = Paint()
      ..color = _kGold
      ..strokeWidth = 2.0
      ..style = PaintingStyle.stroke;
    // Top-left
    canvas.drawLine(const Offset(1, 1), const Offset(cornerLen, 1), cornerPaint);
    canvas.drawLine(const Offset(1, 1), const Offset(1, cornerLen), cornerPaint);
    // Top-right
    canvas.drawLine(
      Offset(size.width - cornerLen, 1),
      Offset(size.width - 1, 1),
      cornerPaint,
    );
    canvas.drawLine(
      Offset(size.width - 1, 1),
      Offset(size.width - 1, cornerLen),
      cornerPaint,
    );
    // Bottom-left
    canvas.drawLine(
      Offset(1, size.height - cornerLen),
      Offset(1, size.height - 1),
      cornerPaint,
    );
    canvas.drawLine(
      Offset(1, size.height - 1),
      Offset(cornerLen, size.height - 1),
      cornerPaint,
    );
    // Bottom-right
    canvas.drawLine(
      Offset(size.width - cornerLen, size.height - 1),
      Offset(size.width - 1, size.height - 1),
      cornerPaint,
    );
    canvas.drawLine(
      Offset(size.width - 1, size.height - cornerLen),
      Offset(size.width - 1, size.height - 1),
      cornerPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _PixelZoomPainter oldDelegate) {
    return oldDelegate.rgba != rgba ||
        oldDelegate.imageWidth != imageWidth ||
        oldDelegate.imageHeight != imageHeight ||
        oldDelegate.normalizedX != normalizedX ||
        oldDelegate.normalizedY != normalizedY ||
        oldDelegate.pixelRadius != pixelRadius;
  }
}
