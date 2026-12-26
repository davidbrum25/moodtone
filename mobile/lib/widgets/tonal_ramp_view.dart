import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../core/color_engine.dart';
import '../platform/native_bridge.dart';
import '../state/palette_controller.dart';

// Local Arena & Silicio v1.2 tokens
const Color _asBg = Color(0xFF121110);
const Color _asSurface = Color(0xFF1E1B17);
const Color _asBorder = Color(0xFF2E2A24);
const Color _asInk = Color(0xFFF4F1EA);
const Color _asInkMuted = Color(0xFFB5AEA1);
const Color _asGold = Color(0xFFD4A359);

const String _fontDisplay = 'Outfit';
const String _fontBody = 'PlusJakartaSans';

/// 9-step OKLCH tonal ramp (`100` to `900`) for any swatch in the active palette.
class TonalRampView extends StatefulWidget {
  const TonalRampView({super.key, required this.controller});

  final PaletteController controller;

  @override
  State<TonalRampView> createState() => _TonalRampViewState();
}

class _TonalRampViewState extends State<TonalRampView> {
  int _selectedIndex = 0;

  @override
  void initState() {
    super.initState();
    _selectedIndex = widget.controller.focusedIndex;
  }

  static Color _hexToColor(String hex) {
    final rgb = ColorEngine.parseHexColor(hex);
    if (rgb == null) return _asGold;
    return Color.fromARGB(255, rgb[0], rgb[1], rgb[2]);
  }

  Future<void> _copyHex(String hex) async {
    final s = widget.controller.strings;
    try {
      await Clipboard.setData(ClipboardData(text: hex));
      widget.controller.showToast('${s.t('toastCopiedHex')} $hex');
      NativeBridge.instance.hapticLight();
    } catch (_) {
      widget.controller.showToast(s.t('toastCopyFail'));
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final s = widget.controller.strings;
        final colors = widget.controller.palette.colors
            .map(ColorEngine.normalizeHex)
            .toList(growable: false);
        if (colors.isEmpty) return const SizedBox.shrink();

        final safeIdx = _selectedIndex.clamp(0, colors.length - 1);
        final sourceHex = colors[safeIdx];
        final sourceOklch = ColorEngine.hexToOklch(sourceHex);

        // `generateTonalRamp` outputs darkest (L=0.16) to lightest (L=0.94);
        // reverse so step 100 = lightest and step 900 = darkest per design-token convention.
        final ramp = ColorEngine.generateTonalRamp(sourceHex, 9).reversed.toList();

        // Highlight the step closest perceptually to the source swatch
        var closestIdx = 0;
        var minDist = double.infinity;
        for (var i = 0; i < ramp.length; i++) {
          final d = ColorEngine.oklabDistance(sourceHex, ramp[i]);
          if (d < minDist) {
            minDist = d;
            closestIdx = i;
          }
        }

        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 108),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                s.isEs ? 'ELEGÍ UN COLOR BASE' : 'SELECT A SWATCH',
                style: const TextStyle(
                  fontFamily: _fontBody,
                  fontSize: 10.5,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.4,
                  color: _asInkMuted,
                ),
              ),
              const SizedBox(height: 8),

              // Horizontal swatch selector (0px tiles)
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (var i = 0; i < colors.length; i++) ...[
                      GestureDetector(
                        onTap: () {
                          setState(() => _selectedIndex = i);
                          NativeBridge.instance.hapticLight();
                        },
                        child: Container(
                          width: 78,
                          padding: const EdgeInsets.all(6),
                          decoration: BoxDecoration(
                            color: _asSurface,
                            border: Border.all(
                              color: i == safeIdx ? _asGold : _asBorder,
                              width: i == safeIdx ? 1.8 : 1.0,
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Container(
                                height: 34,
                                decoration: BoxDecoration(
                                  color: _hexToColor(colors[i]),
                                  border: Border.all(
                                    color: _asInk.withValues(alpha: 0.14),
                                    width: 0.6,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 5),
                              Text(
                                colors[i],
                                style: TextStyle(
                                  fontFamily: _fontBody,
                                  fontSize: 9.5,
                                  fontWeight: FontWeight.w700,
                                  color: i == safeIdx ? _asGold : _asInk,
                                ),
                                overflow: TextOverflow.ellipsis,
                                textAlign: TextAlign.center,
                              ),
                            ],
                          ),
                        ),
                      ),
                      if (i < colors.length - 1) const SizedBox(width: 8),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // Header & full 9-step strip summary
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: _asSurface,
                  border: Border.all(color: _asBorder),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 14,
                          height: 14,
                          decoration: BoxDecoration(
                            color: _hexToColor(sourceHex),
                            border: Border.all(color: _asInk.withValues(alpha: 0.25)),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            '$sourceHex · OKLCH ${ColorEngine.jsRound(sourceOklch.l * 100)}% ${sourceOklch.c.toStringAsFixed(3)} ${sourceOklch.h}°',
                            style: const TextStyle(
                              fontFamily: _fontBody,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: _asInk,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Container(
                      height: 30,
                      decoration: BoxDecoration(border: Border.all(color: _asBorder)),
                      child: Row(
                        children: [
                          for (final stepHex in ramp)
                            Expanded(child: Container(color: _hexToColor(stepHex))),
                        ],
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      s.isEs
                          ? 'Tocá cualquier paso (100–900) para copiar su HEX.'
                          : 'Tap any step (100–900) to copy its HEX code.',
                      style: const TextStyle(
                        fontFamily: _fontBody,
                        fontSize: 11,
                        color: _asInkMuted,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),

              // 9 vertical tonal step rows (0px)
              for (var i = 0; i < ramp.length; i++)
                _buildStepRow(
                  stopNumber: (i + 1) * 100,
                  hex: ramp[i],
                  isClosest: i == closestIdx,
                  isEs: s.isEs,
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildStepRow({
    required int stopNumber,
    required String hex,
    required bool isClosest,
    required bool isEs,
  }) {
    final color = _hexToColor(hex);
    final ink = _hexToColor(ColorEngine.contrastInk(hex));
    final oklch = ColorEngine.hexToOklch(hex);
    final ratioDark = ColorEngine.wcagContrast(hex, '#121110');
    final ratioLight = ColorEngine.wcagContrast(hex, '#F4F1EA');
    final lightPct = ColorEngine.jsRound(oklch.l * 100);

    return GestureDetector(
      onTap: () => _copyHex(hex),
      child: Container(
        height: 62,
        margin: const EdgeInsets.only(bottom: 4),
        padding: const EdgeInsets.symmetric(horizontal: 14),
        decoration: BoxDecoration(
          color: color,
          border: Border.all(
            color: isClosest ? _asGold : _asBg.withValues(alpha: 0.25),
            width: isClosest ? 2.0 : 0.8,
          ),
        ),
        child: Row(
          children: [
            // Stop number + HEX
            SizedBox(
              width: 50,
              child: Text(
                '$stopNumber',
                style: TextStyle(
                  fontFamily: _fontDisplay,
                  fontSize: 18,
                  fontWeight: FontWeight.w900,
                  color: ink,
                ),
              ),
            ),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          hex,
                          style: TextStyle(
                            fontFamily: _fontDisplay,
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                            color: ink,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (isClosest) ...[
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 1.5,
                          ),
                          decoration: BoxDecoration(
                            color: _asBg,
                            borderRadius: BorderRadius.circular(9999),
                          ),
                          child: const Text(
                            'REF',
                            style: TextStyle(
                              fontFamily: _fontBody,
                              fontSize: 8.5,
                              fontWeight: FontWeight.w700,
                              color: _asGold,
                              letterSpacing: 0.6,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'L $lightPct% · C ${oklch.c.toStringAsFixed(3)} · ${oklch.h}°',
                    style: TextStyle(
                      fontFamily: _fontBody,
                      fontSize: 10.5,
                      fontWeight: FontWeight.w600,
                      color: ink.withValues(alpha: 0.78),
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            // WCAG contrast vs Dark (#121110) and Light (#F4F1EA)
            Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  '${isEs ? 'Osc' : 'Dark'} ${ratioDark.toStringAsFixed(1)}',
                  style: TextStyle(
                    fontFamily: _fontBody,
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: ink.withValues(alpha: ratioDark >= 4.5 ? 0.95 : 0.62),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${isEs ? 'Cla' : 'Light'} ${ratioLight.toStringAsFixed(1)}',
                  style: TextStyle(
                    fontFamily: _fontBody,
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: ink.withValues(alpha: ratioLight >= 4.5 ? 0.95 : 0.62),
                  ),
                ),
              ],
            ),
            const SizedBox(width: 10),
            Icon(
              Icons.copy_rounded,
              size: 14,
              color: ink.withValues(alpha: 0.7),
            ),
          ],
        ),
      ),
    );
  }
}
