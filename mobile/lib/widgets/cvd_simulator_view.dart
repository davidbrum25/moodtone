import 'package:material_ui/material_ui.dart';

import '../core/color_engine.dart';
import '../core/models.dart';
import '../platform/native_bridge.dart';
import '../state/palette_controller.dart';

// Local Arena & Silicio v1.2 tokens
const Color _asBg = Color(0xFF121110);
const Color _asSurface = Color(0xFF1E1B17);
const Color _asBorder = Color(0xFF2E2A24);
const Color _asInk = Color(0xFFF4F1EA);
const Color _asInkMuted = Color(0xFFB5AEA1);
const Color _asGold = Color(0xFFD4A359);
const Color _asCobalt = Color(0xFF2589BD);
const Color _asCobaltText = Color(0xFF6BBCE6);
const Color _asRose = Color(0xFFE8A0A0);

const String _fontDisplay = 'Outfit';
const String _fontBody = 'PlusJakartaSans';

/// Color Vision Deficiency (Viénot 1999 + Achromatopsia) simulator and collision detector.
class CvdSimulatorView extends StatefulWidget {
  const CvdSimulatorView({super.key, required this.controller});

  final PaletteController controller;

  @override
  State<CvdSimulatorView> createState() => _CvdSimulatorViewState();
}

class _CvdSimulatorViewState extends State<CvdSimulatorView> {
  CvdType _selected = CvdType.protanopia;

  static const List<CvdType> _cvdOptions = [
    CvdType.protanopia,
    CvdType.deuteranopia,
    CvdType.tritanopia,
    CvdType.achromatopsia,
  ];

  static Color _hexToColor(String hex) {
    final rgb = ColorEngine.parseHexColor(hex);
    if (rgb == null) return _asGold;
    return Color.fromARGB(255, rgb[0], rgb[1], rgb[2]);
  }

  String _cvdSubtitle(CvdType type, bool isEs) {
    switch (type) {
      case CvdType.protanopia:
        return isEs
            ? 'Déficit en conos rojos (Viénot 1999).'
            : 'Red cone deficiency (Viénot 1999).';
      case CvdType.deuteranopia:
        return isEs
            ? 'Déficit en conos verdes (Viénot 1999).'
            : 'Green cone deficiency (Viénot 1999).';
      case CvdType.tritanopia:
        return isEs
            ? 'Déficit en conos azules (Viénot 1999).'
            : 'Blue cone deficiency (Viénot 1999).';
      case CvdType.achromatopsia:
        return isEs
            ? 'Percepción acromática basada en luminancia.'
            : 'Luminance-only achromatic perception.';
      case CvdType.normal:
        return isEs ? 'Visión tricromática estándar.' : 'Standard trichromatic vision.';
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final s = widget.controller.strings;
        final originals = widget.controller.palette.colors
            .map(ColorEngine.normalizeHex)
            .toList(growable: false);
        final simulated = originals
            .map((hex) => ColorEngine.simulateCvd(hex, _selected))
            .toList(growable: false);
        final collisions = ColorEngine.findCvdCollisions(originals, _selected);
        final collidingIndices = <int>{
          for (final pair in collisions) ...[pair.a, pair.b],
        };

        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 108),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // CVD Pill Selector
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (var i = 0; i < _cvdOptions.length; i++) ...[
                      GestureDetector(
                        onTap: () {
                          setState(() => _selected = _cvdOptions[i]);
                          NativeBridge.instance.hapticLight();
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: _selected == _cvdOptions[i]
                                ? _asGold
                                : _asSurface,
                            borderRadius: BorderRadius.circular(9999),
                            border: Border.all(
                              color: _selected == _cvdOptions[i]
                                  ? _asGold
                                  : _asBorder,
                            ),
                          ),
                          child: Text(
                            s.cvdLabel(_cvdOptions[i]),
                            style: TextStyle(
                              fontFamily: _fontBody,
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: _selected == _cvdOptions[i]
                                  ? _asBg
                                  : _asInk,
                            ),
                          ),
                        ),
                      ),
                      if (i < _cvdOptions.length - 1) const SizedBox(width: 8),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 8),
              Text(
                _cvdSubtitle(_selected, s.isEs),
                style: const TextStyle(
                  fontFamily: _fontBody,
                  fontSize: 11.5,
                  color: _asInkMuted,
                ),
              ),
              const SizedBox(height: 14),

              // Collision alert or confirmation banner
              if (collisions.isNotEmpty)
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: const Color(0xFF281919),
                    border: Border.all(color: _asRose.withValues(alpha: 0.78)),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 3,
                        height: 40,
                        margin: const EdgeInsets.only(right: 12, top: 2),
                        color: _asRose,
                      ),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                const Icon(
                                  Icons.warning_amber_rounded,
                                  size: 16,
                                  color: _asRose,
                                ),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Text(
                                    s.isEs
                                        ? '${collisions.length} ${collisions.length == 1 ? 'par indistinguible' : 'pares indistinguibles'}'
                                        : '${collisions.length} indistinguishable ${collisions.length == 1 ? 'pair' : 'pairs'}',
                                    style: const TextStyle(
                                      fontFamily: _fontDisplay,
                                      fontSize: 15,
                                      fontWeight: FontWeight.w800,
                                      color: _asRose,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              s.isEs
                                  ? 'Distancia perceptual OKLab ΔE < 0.06 bajo ${s.cvdLabel(_selected)}.'
                                  : 'OKLab perceptual distance ΔE < 0.06 under ${s.cvdLabel(_selected)}.',
                              style: const TextStyle(
                                fontFamily: _fontBody,
                                fontSize: 11.5,
                                color: _asInkMuted,
                              ),
                            ),
                            const SizedBox(height: 10),
                            Wrap(
                              spacing: 8,
                              runSpacing: 6,
                              children: [
                                for (final pair in collisions)
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 5,
                                    ),
                                    decoration: BoxDecoration(
                                      color: _asBg,
                                      border: Border.all(
                                        color: _asRose.withValues(alpha: 0.65),
                                      ),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Container(
                                          width: 11,
                                          height: 11,
                                          color: _hexToColor(originals[pair.a]),
                                        ),
                                        const SizedBox(width: 4),
                                        Text(
                                          '#${pair.a + 1}',
                                          style: const TextStyle(
                                            fontFamily: _fontBody,
                                            fontSize: 10.5,
                                            fontWeight: FontWeight.w700,
                                            color: _asInk,
                                          ),
                                        ),
                                        const Padding(
                                          padding: EdgeInsets.symmetric(horizontal: 4),
                                          child: Text(
                                            '↔',
                                            style: TextStyle(
                                              fontSize: 11,
                                              color: _asRose,
                                            ),
                                          ),
                                        ),
                                        Container(
                                          width: 11,
                                          height: 11,
                                          color: _hexToColor(originals[pair.b]),
                                        ),
                                        const SizedBox(width: 4),
                                        Text(
                                          '#${pair.b + 1}',
                                          style: const TextStyle(
                                            fontFamily: _fontBody,
                                            fontSize: 10.5,
                                            fontWeight: FontWeight.w700,
                                            color: _asInk,
                                          ),
                                        ),
                                        const SizedBox(width: 6),
                                        Text(
                                          'ΔE ${pair.distance.toStringAsFixed(3)}',
                                          style: const TextStyle(
                                            fontFamily: _fontBody,
                                            fontSize: 10,
                                            fontWeight: FontWeight.w700,
                                            color: _asRose,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                )
              else
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: const Color(0xFF152026),
                    border: Border.all(color: _asCobalt.withValues(alpha: 0.78)),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.verified_outlined,
                        size: 18,
                        color: _asCobaltText,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          s.t('cvdNoIssues'),
                          style: const TextStyle(
                            fontFamily: _fontBody,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            height: 1.38,
                            color: _asInk,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

              const SizedBox(height: 16),

              // Side-by-side Original vs Simulated summary strips (0px)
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
                        Expanded(
                          child: _StripPreview(
                            label: s.t('cvdOriginalLabel').toUpperCase(),
                            colors: originals,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _StripPreview(
                            label: s.t('cvdSimulatedLabel').toUpperCase(),
                            colors: simulated,
                            accentLabel: true,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Container(height: 1, color: _asBorder),
                    const SizedBox(height: 10),

                    // Column headers
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            s.t('cvdOriginalLabel').toUpperCase(),
                            style: const TextStyle(
                              fontFamily: _fontBody,
                              fontSize: 9.5,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 1.3,
                              color: _asInkMuted,
                            ),
                          ),
                        ),
                        const SizedBox(width: 18),
                        Expanded(
                          child: Text(
                            s.t('cvdSimulatedLabel').toUpperCase(),
                            style: const TextStyle(
                              fontFamily: _fontBody,
                              fontSize: 9.5,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 1.3,
                              color: _asGold,
                            ),
                          ),
                        ),
                        const SizedBox(width: 56),
                      ],
                    ),
                    const SizedBox(height: 8),

                    // Per-swatch rows
                    for (var i = 0; i < originals.length; i++)
                      _buildComparisonRow(
                        index: i,
                        origHex: originals[i],
                        simHex: simulated[i],
                        isColliding: collidingIndices.contains(i),
                      ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildComparisonRow({
    required int index,
    required String origHex,
    required String simHex,
    required bool isColliding,
  }) {
    final origColor = _hexToColor(origHex);
    final simColor = _hexToColor(simHex);
    final origInk = _hexToColor(ColorEngine.contrastInk(origHex));
    final simInk = _hexToColor(ColorEngine.contrastInk(simHex));
    final deltaE = ColorEngine.oklabDistance(origHex, simHex);

    return Container(
      margin: const EdgeInsets.only(bottom: 6),
      decoration: BoxDecoration(
        border: Border.all(
          color: isColliding ? _asRose.withValues(alpha: 0.85) : Colors.transparent,
          width: isColliding ? 1.2 : 0,
        ),
      ),
      child: Row(
        children: [
          // Original swatch block
          Expanded(
            child: Container(
              height: 44,
              color: origColor,
              padding: const EdgeInsets.symmetric(horizontal: 9),
              alignment: Alignment.centerLeft,
              child: Row(
                children: [
                  Text(
                    '#${index + 1}',
                    style: TextStyle(
                      fontFamily: _fontBody,
                      fontSize: 9.5,
                      fontWeight: FontWeight.w700,
                      color: origInk.withValues(alpha: 0.72),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      origHex,
                      style: TextStyle(
                        fontFamily: _fontDisplay,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: origInk,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(
            width: 18,
            child: Icon(
              Icons.arrow_forward_rounded,
              size: 12,
              color: _asInkMuted,
            ),
          ),
          // Simulated swatch block
          Expanded(
            child: Container(
              height: 44,
              color: simColor,
              padding: const EdgeInsets.symmetric(horizontal: 9),
              alignment: Alignment.centerLeft,
              child: Text(
                simHex,
                style: TextStyle(
                  fontFamily: _fontDisplay,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: simInk,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),
          // Delta E readout
          SizedBox(
            width: 56,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  'Δ${deltaE.toStringAsFixed(2)}',
                  style: TextStyle(
                    fontFamily: _fontBody,
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    color: isColliding ? _asRose : _asInkMuted,
                  ),
                ),
                if (isColliding)
                  const Text(
                    '!',
                    style: TextStyle(
                      fontFamily: _fontDisplay,
                      fontSize: 11,
                      fontWeight: FontWeight.w900,
                      color: _asRose,
                      height: 1.0,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StripPreview extends StatelessWidget {
  const _StripPreview({
    required this.label,
    required this.colors,
    this.accentLabel = false,
  });

  final String label;
  final List<String> colors;
  final bool accentLabel;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontFamily: _fontBody,
            fontSize: 9.5,
            fontWeight: FontWeight.w700,
            letterSpacing: 1.3,
            color: accentLabel ? _asGold : _asInkMuted,
          ),
        ),
        const SizedBox(height: 6),
        Container(
          height: 36,
          decoration: BoxDecoration(border: Border.all(color: _asBorder)),
          child: Row(
            children: [
              for (final hex in colors)
                Expanded(
                  child: Container(
                    color: () {
                      final rgb = ColorEngine.parseHexColor(hex);
                      if (rgb == null) return _asGold;
                      return Color.fromARGB(255, rgb[0], rgb[1], rgb[2]);
                    }(),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
