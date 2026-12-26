import 'package:material_ui/material_ui.dart';

import '../core/color_engine.dart';
import '../l10n/app_strings.dart';
import '../platform/native_bridge.dart';
import '../state/palette_controller.dart';

// Local Arena & Silicio v1.2 tokens
const Color _asBg = Color(0xFF121110);
const Color _asSurface = Color(0xFF1E1B17);
const Color _asSurfaceAlt = Color(0xFF24201B);
const Color _asBorder = Color(0xFF2E2A24);
const Color _asInk = Color(0xFFF4F1EA);
const Color _asInkMuted = Color(0xFFB5AEA1);
const Color _asGold = Color(0xFFD4A359);
const Color _asCobalt = Color(0xFF2589BD);
const Color _asCobaltText = Color(0xFF6BBCE6);
const Color _asRose = Color(0xFFE8A0A0);

const String _fontDisplay = 'Outfit';
const String _fontBody = 'PlusJakartaSans';

enum _ContrastFilter { all, aa, aaa }

/// Interactive N×N WCAG 2.1 + APCA Lc contrast matrix and live typographic specimen.
class ContrastMatrixView extends StatefulWidget {
  const ContrastMatrixView({super.key, required this.controller});

  final PaletteController controller;

  @override
  State<ContrastMatrixView> createState() => _ContrastMatrixViewState();
}

class _ContrastMatrixViewState extends State<ContrastMatrixView> {
  _ContrastFilter _filter = _ContrastFilter.all;

  double get _minRatio => switch (_filter) {
        _ContrastFilter.all => 0.0,
        _ContrastFilter.aa => 4.5,
        _ContrastFilter.aaa => 7.0,
      };

  static Color _hexToColor(String hex) {
    final rgb = ColorEngine.parseHexColor(hex);
    if (rgb == null) return _asGold;
    return Color.fromARGB(255, rgb[0], rgb[1], rgb[2]);
  }

  List<String> _buildMatrixColors(List<String> paletteColors) {
    final seen = <String>{};
    final out = <String>[];
    for (final c in paletteColors) {
      final norm = ColorEngine.normalizeHex(c);
      if (seen.add(norm)) out.add(norm);
    }
    for (final anchor in const ['#121110', '#F4F1EA']) {
      if (seen.add(anchor)) out.add(anchor);
    }
    return out;
  }

  String _shortLabel(String hex, int idx, int paletteCount) {
    if (hex == '#121110' && idx >= paletteCount) return 'SIL';
    if (hex == '#F4F1EA' && idx >= paletteCount) return 'ARE';
    return 'C${idx + 1}';
  }

  ({Color fg, Color bg, Color border}) _tierStyle(String tier) {
    switch (tier) {
      case 'AAA':
        return (
          fg: _asBg,
          bg: _asGold,
          border: _asGold,
        );
      case 'AA':
        return (
          fg: _asCobaltText,
          bg: _asCobalt.withValues(alpha: 0.22),
          border: _asCobalt,
        );
      case 'AA Large':
        return (
          fg: _asGold,
          bg: _asGold.withValues(alpha: 0.14),
          border: _asGold.withValues(alpha: 0.55),
        );
      default:
        return (
          fg: _asRose,
          bg: _asRose.withValues(alpha: 0.14),
          border: _asRose.withValues(alpha: 0.65),
        );
    }
  }

  String _apcaHint(double absLc, AppStrings s) {
    if (absLc >= 75) {
      return s.isEs ? 'Cuerpo fino ≥60 · Ideal' : 'Fine body ≥60 · Ideal';
    }
    if (absLc >= 60) {
      return s.isEs ? 'Cuerpo ≥60' : 'Body ≥60';
    }
    if (absLc >= 45) {
      return s.isEs ? 'Titulares ≥45' : 'Large ≥45';
    }
    return s.isEs ? 'Bajo <45 · No texto' : 'Low <45 · Non-text';
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final s = widget.controller.strings;
        final paletteColors = widget.controller.palette.colors;
        final matrix = _buildMatrixColors(paletteColors);
        final paletteUniqueCount = paletteColors
            .map(ColorEngine.normalizeHex)
            .toSet()
            .length;
        final selectedFg = ColorEngine.normalizeHex(widget.controller.selectedPairFg);
        final selectedBg = ColorEngine.normalizeHex(widget.controller.selectedPairBg);

        var matchingPairs = 0;
        for (var r = 0; r < matrix.length; r++) {
          for (var c = 0; c < matrix.length; c++) {
            if (r == c) continue;
            if (ColorEngine.wcagContrast(matrix[r], matrix[c]) >= _minRatio) {
              matchingPairs++;
            }
          }
        }

        final selectedRatio = ColorEngine.wcagContrast(selectedFg, selectedBg);
        final selectedTier = ColorEngine.wcagTier(selectedRatio);
        final selectedApca = ColorEngine.apcaContrast(selectedFg, selectedBg);
        final absApca = selectedApca.abs();
        final tierColors = _tierStyle(selectedTier.tier);
        final polarity = selectedApca > 0
            ? 'BoW'
            : (selectedApca < 0 ? 'WoB' : '—');
        final polarityNote = selectedApca > 0
            ? (s.isEs ? 'Oscuro/Claro' : 'Dark/Light')
            : (selectedApca < 0
                ? (s.isEs ? 'Claro/Oscuro' : 'Light/Dark')
                : (s.isEs ? 'Sin contraste' : 'No contrast'));

        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 108),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Filter pills
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    _FilterPill(
                      label: s.isEs ? 'Todos' : 'All',
                      selected: _filter == _ContrastFilter.all,
                      onTap: () => setState(() => _filter = _ContrastFilter.all),
                    ),
                    const SizedBox(width: 8),
                    _FilterPill(
                      label: 'AA (≥4.5)',
                      selected: _filter == _ContrastFilter.aa,
                      onTap: () => setState(() => _filter = _ContrastFilter.aa),
                    ),
                    const SizedBox(width: 8),
                    _FilterPill(
                      label: 'AAA (≥7.0)',
                      selected: _filter == _ContrastFilter.aaa,
                      onTap: () => setState(() => _filter = _ContrastFilter.aaa),
                    ),
                    const SizedBox(width: 12),
                    Text(
                      '$matchingPairs ${s.isEs ? 'pares' : 'pairs'}',
                      style: const TextStyle(
                        fontFamily: _fontBody,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: _asInkMuted,
                        letterSpacing: 0.4,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // Live Typographic Specimen Card (0px)
              _buildSpecimenCard(
                s: s,
                fgHex: selectedFg,
                bgHex: selectedBg,
                ratio: selectedRatio,
                tier: selectedTier.tier,
                tierColors: tierColors,
                apca: selectedApca,
                absApca: absApca,
                polarity: polarity,
                polarityNote: polarityNote,
              ),
              const SizedBox(height: 16),

              // Grid header legend
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      s.isEs
                          ? 'MATRIZ N×N · TEXTO × FONDO'
                          : 'N×N MATRIX · FG × BG',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontFamily: _fontBody,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: _asInkMuted,
                        letterSpacing: 1.2,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    s.isEs ? 'Tocá una celda' : 'Tap any cell',
                    style: const TextStyle(
                      fontFamily: _fontBody,
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                      color: _asGold,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),

              if (matchingPairs == 0 && _filter != _ContrastFilter.all)
                Container(
                  padding: const EdgeInsets.all(14),
                  margin: const EdgeInsets.only(bottom: 10),
                  decoration: BoxDecoration(
                    color: _asRose.withValues(alpha: 0.12),
                    border: Border.all(color: _asRose.withValues(alpha: 0.65)),
                  ),
                  child: Text(
                    s.t('emptyContrastPass'),
                    style: const TextStyle(
                      fontFamily: _fontBody,
                      fontSize: 12.5,
                      color: _asRose,
                    ),
                  ),
                ),

              // Scrollable N×N Matrix (0px cells)
              Container(
                decoration: BoxDecoration(
                  color: _asSurface,
                  border: Border.all(color: _asBorder),
                ),
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.all(10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Column header row (BG)
                      Row(
                        children: [
                          SizedBox(
                            width: 68,
                            height: 36,
                            child: Align(
                              alignment: Alignment.centerLeft,
                              child: Text(
                                s.isEs ? 'FG ↓  BG →' : 'FG ↓  BG →',
                                style: const TextStyle(
                                  fontFamily: _fontBody,
                                  fontSize: 9.5,
                                  fontWeight: FontWeight.w700,
                                  color: _asInkMuted,
                                  letterSpacing: 0.6,
                                ),
                              ),
                            ),
                          ),
                          for (var c = 0; c < matrix.length; c++)
                            Container(
                              width: 64,
                              height: 36,
                              margin: const EdgeInsets.only(left: 2),
                              padding: const EdgeInsets.symmetric(horizontal: 4),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Container(
                                    width: 18,
                                    height: 8,
                                    decoration: BoxDecoration(
                                      color: _hexToColor(matrix[c]),
                                      border: Border.all(
                                        color: _asInk.withValues(alpha: 0.25),
                                        width: 0.8,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    _shortLabel(matrix[c], c, paletteUniqueCount),
                                    style: const TextStyle(
                                      fontFamily: _fontBody,
                                      fontSize: 10,
                                      fontWeight: FontWeight.w700,
                                      color: _asInk,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      // Matrix body rows (FG)
                      for (var r = 0; r < matrix.length; r++)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 2),
                          child: Row(
                            children: [
                              // Row header (FG)
                              SizedBox(
                                width: 68,
                                height: 50,
                                child: Row(
                                  children: [
                                    Container(
                                      width: 10,
                                      height: 34,
                                      decoration: BoxDecoration(
                                        color: _hexToColor(matrix[r]),
                                        border: Border.all(
                                          color: _asInk.withValues(alpha: 0.25),
                                          width: 0.8,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    Expanded(
                                      child: Column(
                                        mainAxisAlignment: MainAxisAlignment.center,
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            _shortLabel(matrix[r], r, paletteUniqueCount),
                                            style: const TextStyle(
                                              fontFamily: _fontBody,
                                              fontSize: 10,
                                              fontWeight: FontWeight.w700,
                                              color: _asInk,
                                            ),
                                          ),
                                          Text(
                                            matrix[r].substring(1),
                                            style: const TextStyle(
                                              fontFamily: _fontBody,
                                              fontSize: 8.5,
                                              fontWeight: FontWeight.w500,
                                              color: _asInkMuted,
                                            ),
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              for (var c = 0; c < matrix.length; c++)
                                _buildMatrixCell(
                                  fgHex: matrix[r],
                                  bgHex: matrix[c],
                                  isSame: r == c,
                                  isSelected:
                                      matrix[r] == selectedFg && matrix[c] == selectedBg,
                                  a11yLabel: s.t('a11yContrastCell'),
                                ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Text(
                s.t('contrastLead'),
                style: const TextStyle(
                  fontFamily: _fontBody,
                  fontSize: 11.5,
                  height: 1.45,
                  color: _asInkMuted,
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildMatrixCell({
    required String fgHex,
    required String bgHex,
    required bool isSame,
    required bool isSelected,
    required String a11yLabel,
  }) {
    if (isSame) {
      return Container(
        width: 64,
        height: 50,
        margin: const EdgeInsets.only(left: 2),
        color: _asBg,
        alignment: Alignment.center,
        child: Text(
          '—',
          style: TextStyle(
            fontFamily: _fontBody,
            fontSize: 13,
            color: _asInkMuted.withValues(alpha: 0.35),
          ),
        ),
      );
    }

    final ratio = ColorEngine.wcagContrast(fgHex, bgHex);
    final passes = ratio >= _minRatio;
    final fgColor = _hexToColor(fgHex);
    final bgColor = _hexToColor(bgHex);
    final labelInk = ratio >= 2.6
        ? fgColor
        : _hexToColor(ColorEngine.contrastInk(bgHex));
    final tierDotColor = ratio >= 7.0
        ? _asGold
        : (ratio >= 4.5 ? _asCobalt : (ratio >= 3.0 ? _asGold.withValues(alpha: 0.65) : _asRose));

    return Semantics(
      button: true,
      selected: isSelected,
      label: '$a11yLabel $fgHex / $bgHex · ${ratio.toStringAsFixed(1)}:1',
      child: GestureDetector(
        onTap: () {
          widget.controller.setSelectedPair(fgHex, bgHex);
          NativeBridge.instance.hapticLight();
        },
        child: Container(
          width: 64,
          height: 50,
          margin: const EdgeInsets.only(left: 2),
          decoration: BoxDecoration(
            color: passes ? bgColor : const Color(0xFF171512),
            border: Border.all(
              color: isSelected
                  ? _asGold
                  : (passes
                      ? _asInk.withValues(alpha: 0.1)
                      : _asBorder.withValues(alpha: 0.55)),
              width: isSelected ? 2.2 : 0.8,
            ),
          ),
          child: Opacity(
            opacity: passes ? 1.0 : 0.28,
            child: Stack(
              children: [
                // Tiny fg swatch preview in top-left corner
                Positioned(
                  top: 4,
                  left: 4,
                  child: Container(
                    width: 9,
                    height: 9,
                    decoration: BoxDecoration(
                      color: fgColor,
                      border: Border.all(
                        color: passes
                            ? _hexToColor(ColorEngine.contrastInk(bgHex))
                                .withValues(alpha: 0.35)
                            : _asBorder,
                        width: 0.6,
                      ),
                    ),
                  ),
                ),
                // Tier indicator dot in top-right corner
                Positioned(
                  top: 5,
                  right: 5,
                  child: Container(
                    width: 5,
                    height: 5,
                    decoration: BoxDecoration(
                      color: tierDotColor,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
                Center(
                  child: Padding(
                    padding: const EdgeInsets.only(top: 10),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          ratio.toStringAsFixed(1),
                          style: TextStyle(
                            fontFamily: _fontDisplay,
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                            height: 1.0,
                            color: passes ? labelInk : _asInkMuted,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          ratio >= 7.0
                              ? 'AAA'
                              : (ratio >= 4.5
                                  ? 'AA'
                                  : (ratio >= 3.0 ? 'LG' : 'FAIL')),
                          style: TextStyle(
                            fontFamily: _fontBody,
                            fontSize: 7.5,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.6,
                            color: passes
                                ? labelInk.withValues(alpha: 0.85)
                                : _asInkMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSpecimenCard({
    required AppStrings s,
    required String fgHex,
    required String bgHex,
    required double ratio,
    required String tier,
    required ({Color fg, Color bg, Color border}) tierColors,
    required double apca,
    required double absApca,
    required String polarity,
    required String polarityNote,
  }) {
    final fgColor = _hexToColor(fgHex);
    final bgColor = _hexToColor(bgHex);
    final apcaFormatted = apca == 0
        ? 'Lc 0.0'
        : 'Lc ${apca.toStringAsFixed(1)}';

    return Container(
      decoration: BoxDecoration(
        color: _asSurface,
        border: Border.all(color: _asBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Top pair bar + Invert button
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: const BoxDecoration(
              color: _asSurfaceAlt,
              border: Border(bottom: BorderSide(color: _asBorder)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Wrap(
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 6,
                    runSpacing: 4,
                    children: [
                      _MiniChip(hex: fgHex, label: 'FG'),
                      const Icon(
                        Icons.arrow_forward_rounded,
                        size: 13,
                        color: _asInkMuted,
                      ),
                      _MiniChip(hex: bgHex, label: 'BG'),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                GestureDetector(
                  onTap: () {
                    widget.controller.setSelectedPair(bgHex, fgHex);
                    NativeBridge.instance.hapticLight();
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                    decoration: BoxDecoration(
                      color: _asBg,
                      borderRadius: BorderRadius.circular(9999),
                      border: Border.all(color: _asGold.withValues(alpha: 0.7)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.swap_horiz_rounded,
                          size: 14,
                          color: _asGold,
                        ),
                        const SizedBox(width: 5),
                        Text(
                          s.isEs ? 'Invertir par' : 'Swap pair',
                          style: const TextStyle(
                            fontFamily: _fontBody,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: _asGold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Actual rendered typographic specimen (0px)
          Container(
            color: bgColor,
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  s.t('contrastSpecimenEyebrow'),
                  style: TextStyle(
                    fontFamily: _fontBody,
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.8,
                    color: fgColor.withValues(alpha: 0.8),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  s.t('contrastSpecimenTitle'),
                  style: TextStyle(
                    fontFamily: _fontDisplay,
                    fontSize: 23,
                    fontWeight: FontWeight.w800,
                    height: 1.12,
                    letterSpacing: -0.4,
                    color: fgColor,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  s.t('contrastSpecimenBody'),
                  style: TextStyle(
                    fontFamily: _fontBody,
                    fontSize: 13,
                    fontWeight: FontWeight.w400,
                    height: 1.45,
                    color: fgColor.withValues(alpha: 0.92),
                  ),
                ),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  decoration: BoxDecoration(
                    color: fgColor,
                    borderRadius: BorderRadius.circular(9999),
                  ),
                  child: Text(
                    s.t('contrastSpecimenBtn'),
                    style: TextStyle(
                      fontFamily: _fontBody,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: bgColor,
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Metrics strip: WCAG 2.1 + APCA Lc
          Container(
            decoration: const BoxDecoration(
              color: _asSurface,
              border: Border(top: BorderSide(color: _asBorder)),
            ),
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // WCAG 2.1
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'WCAG 2.1',
                            style: TextStyle(
                              fontFamily: _fontBody,
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 1.4,
                              color: _asInkMuted,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Wrap(
                            crossAxisAlignment: WrapCrossAlignment.center,
                            spacing: 8,
                            runSpacing: 4,
                            children: [
                              Text(
                                '${ratio.toStringAsFixed(1)}:1',
                                style: const TextStyle(
                                  fontFamily: _fontDisplay,
                                  fontSize: 22,
                                  fontWeight: FontWeight.w800,
                                  height: 1.0,
                                  color: _asInk,
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: tierColors.bg,
                                  borderRadius: BorderRadius.circular(9999),
                                  border: Border.all(color: tierColors.border),
                                ),
                                child: Text(
                                  tier,
                                  style: TextStyle(
                                    fontFamily: _fontBody,
                                    fontSize: 10,
                                    fontWeight: FontWeight.w700,
                                    color: tierColors.fg,
                                    letterSpacing: 0.4,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 5),
                          Text(
                            ratio >= 4.5
                                ? (s.isEs ? 'Texto normal y grande' : 'Normal & large text')
                                : (ratio >= 3.0
                                    ? (s.isEs ? 'Solo texto grande ≥18pt' : 'Large text ≥18pt only')
                                    : (s.isEs ? 'Insuficiente para texto' : 'Fails text contrast')),
                            style: const TextStyle(
                              fontFamily: _fontBody,
                              fontSize: 11,
                              color: _asInkMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  Container(width: 1, color: _asBorder),
                  // APCA Lc
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Text(
                                'APCA Lc',
                                style: TextStyle(
                                  fontFamily: _fontBody,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 1.4,
                                  color: _asInkMuted,
                                ),
                              ),
                              const SizedBox(width: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 1.5,
                                ),
                                decoration: BoxDecoration(
                                  color: _asSurfaceAlt,
                                  borderRadius: BorderRadius.circular(9999),
                                  border: Border.all(color: _asBorder),
                                ),
                                child: Text(
                                  polarity,
                                  style: const TextStyle(
                                    fontFamily: _fontBody,
                                    fontSize: 9,
                                    fontWeight: FontWeight.w700,
                                    color: _asGold,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            apcaFormatted,
                            style: TextStyle(
                              fontFamily: _fontDisplay,
                              fontSize: 22,
                              fontWeight: FontWeight.w800,
                              height: 1.0,
                              color: absApca >= 60
                                  ? _asInk
                                  : (absApca >= 45 ? _asGold : _asRose),
                            ),
                          ),
                          const SizedBox(height: 5),
                          Text(
                            '$polarityNote · ${_apcaHint(absApca, s)}',
                            style: const TextStyle(
                              fontFamily: _fontBody,
                              fontSize: 11,
                              color: _asInkMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FilterPill extends StatelessWidget {
  const _FilterPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? _asGold : _asSurface,
          borderRadius: BorderRadius.circular(9999),
          border: Border.all(color: selected ? _asGold : _asBorder),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontFamily: _fontBody,
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: selected ? _asBg : _asInk,
          ),
        ),
      ),
    );
  }
}

class _MiniChip extends StatelessWidget {
  const _MiniChip({required this.hex, required this.label});

  final String hex;
  final String label;

  @override
  Widget build(BuildContext context) {
    final rgb = ColorEngine.parseHexColor(hex);
    final c = rgb == null ? _asGold : Color.fromARGB(255, rgb[0], rgb[1], rgb[2]);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 14,
          height: 14,
          decoration: BoxDecoration(
            color: c,
            border: Border.all(color: _asInk.withValues(alpha: 0.3), width: 0.8),
          ),
        ),
        const SizedBox(width: 5),
        Text(
          '$label $hex',
          style: const TextStyle(
            fontFamily: _fontBody,
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: _asInk,
          ),
        ),
      ],
    );
  }
}
