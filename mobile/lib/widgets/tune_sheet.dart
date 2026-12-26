import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../core/color_engine.dart';
import '../state/palette_controller.dart';
import '../theme/arena_silicio_theme.dart';
import 'brusan_components.dart';

enum _TuneColorSpace { oklch, hsl }

/// Precision 0px modal bottom sheet for editing a swatch or the base color
/// in OKLCH, HSL, HEX, or via an interactive 9-step OKLCH tonal ramp.
class TuneSheet extends StatefulWidget {
  const TuneSheet({
    super.key,
    required this.controller,
    required this.swatchIndex,
    this.editingBase = false,
  });

  final PaletteController controller;
  final int swatchIndex;
  final bool editingBase;

  static Future<void> show(
    BuildContext context,
    PaletteController controller, {
    required int swatchIndex,
    bool editingBase = false,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: ArenaColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.zero,
        side: BorderSide(color: ArenaColors.hairline, width: 1),
      ),
      builder: (_) => TuneSheet(
        controller: controller,
        swatchIndex: swatchIndex,
        editingBase: editingBase,
      ),
    );
  }

  @override
  State<TuneSheet> createState() => _TuneSheetState();
}

class _TuneSheetState extends State<TuneSheet> {
  late String _currentHex;
  late String _initialHex;
  late TextEditingController _hexCtrl;
  bool _hexInvalid = false;
  _TuneColorSpace _space = _TuneColorSpace.oklch;

  // Kept independently so dragging lightness/chroma doesn't reset hue to 0°
  late double _okL;
  late double _okC;
  late double _okH;
  late double _hslH;
  late double _hslS;
  late double _hslL;

  @override
  void initState() {
    super.initState();
    final palette = widget.controller.palette;
    if (widget.editingBase ||
        widget.swatchIndex < 0 ||
        widget.swatchIndex >= palette.colors.length) {
      _initialHex = ColorEngine.normalizeHex(palette.baseColor);
    } else {
      _initialHex = ColorEngine.normalizeHex(palette.colors[widget.swatchIndex]);
    }
    _currentHex = _initialHex;
    _hexCtrl = TextEditingController(text: _currentHex);
    _syncSpacesFromHex(_currentHex);
  }

  @override
  void dispose() {
    _hexCtrl.dispose();
    super.dispose();
  }

  void _syncSpacesFromHex(String hex) {
    final oklch = ColorEngine.hexToOklch(hex);
    final hsl = ColorEngine.hexToHsl(hex);
    _okL = oklch.l.clamp(0.0, 1.0);
    _okC = oklch.c.clamp(0.0, 0.37);
    if (oklch.c >= 0.002) {
      _okH = oklch.h.toDouble().clamp(0.0, 360.0);
    } else {
      _okH = oklch.h.toDouble();
    }
    _hslH = hsl.h.toDouble().clamp(0.0, 360.0);
    _hslS = hsl.s.toDouble().clamp(0.0, 100.0);
    _hslL = hsl.l.toDouble().clamp(0.0, 100.0);
  }

  void _applyHexLive(String hex, {bool updateTextField = true, bool syncSliders = false}) {
    final norm = ColorEngine.normalizeHex(hex);
    setState(() {
      _currentHex = norm;
      _hexInvalid = false;
      if (syncSliders) {
        _syncSpacesFromHex(norm);
      }
      if (updateTextField && _hexCtrl.text.toUpperCase() != norm) {
        _hexCtrl.value = TextEditingValue(
          text: norm,
          selection: TextSelection.collapsed(offset: norm.length),
        );
      }
    });

    if (!widget.editingBase) {
      widget.controller.updateSwatchColor(
        widget.swatchIndex,
        norm,
        recordHistory: false,
      );
    }
  }

  void _onOklchChanged({double? l, double? c, double? h}) {
    final nextL = (l ?? _okL).clamp(0.0, 1.0);
    final nextC = (c ?? _okC).clamp(0.0, 0.37);
    final nextH = (h ?? _okH).clamp(0.0, 360.0);
    _okL = nextL;
    _okC = nextC;
    _okH = nextH;
    final hex = ColorEngine.oklchToHex(nextL, nextC, nextH);
    final hsl = ColorEngine.hexToHsl(hex);
    _hslH = hsl.h.toDouble();
    _hslS = hsl.s.toDouble();
    _hslL = hsl.l.toDouble();
    _applyHexLive(hex);
  }

  void _onHslChanged({double? h, double? s, double? l}) {
    final nextH = (h ?? _hslH).clamp(0.0, 360.0);
    final nextS = (s ?? _hslS).clamp(0.0, 100.0);
    final nextL = (l ?? _hslL).clamp(0.0, 100.0);
    _hslH = nextH;
    _hslS = nextS;
    _hslL = nextL;
    final hex = ColorEngine.hslToHex(nextH, nextS, nextL).toUpperCase();
    final oklch = ColorEngine.hexToOklch(hex);
    _okL = oklch.l.clamp(0.0, 1.0);
    _okC = oklch.c.clamp(0.0, 0.37);
    if (oklch.c >= 0.002) {
      _okH = oklch.h.toDouble();
    }
    _applyHexLive(hex);
  }

  void _onHexInputChanged(String raw) {
    final upper = raw.toUpperCase();
    if (upper != raw) {
      _hexCtrl.value = TextEditingValue(
        text: upper,
        selection: _hexCtrl.selection,
      );
    }
    final cleaned = upper.trim().replaceFirst('#', '');
    if (cleaned.length == 3 || cleaned.length == 6) {
      final parsed = ColorEngine.parseHexColor(cleaned);
      if (parsed != null) {
        final norm = ColorEngine.hexFromRgb(parsed).toUpperCase();
        _applyHexLive(norm, updateTextField: false, syncSliders: true);
        return;
      }
    }
    setState(() => _hexInvalid = cleaned.isNotEmpty);
  }

  void _commitAndClose() {
    if (widget.editingBase) {
      if (_currentHex != _initialHex) {
        widget.controller.setBaseColor(_currentHex, regenerate: true);
      }
    } else if (_currentHex != _initialHex) {
      // Record a single clean undo step for the entire tune session
      widget.controller.updateSwatchColor(
        widget.swatchIndex,
        _currentHex,
        recordHistory: true,
      );
    }
    Navigator.of(context).pop();
  }

  void _setAsBase() {
    widget.controller.setBaseColor(_currentHex, regenerate: true);
    Navigator.of(context).pop();
  }

  Future<void> _copyHex() async {
    await Clipboard.setData(ClipboardData(text: _currentHex));
    widget.controller.showToast(
      '${widget.controller.strings.t('toastCopiedHex')} $_currentHex',
    );
  }

  @override
  Widget build(BuildContext context) {
    final strings = widget.controller.strings;
    final viewInsetsBottom = MediaQuery.viewInsetsOf(context).bottom;
    final maxHeight = MediaQuery.sizeOf(context).height * 0.92;

    final fill = ArenaColors.fromHex(_currentHex);
    final ink = ArenaColors.inkFor(_currentHex);
    final darkRatio = ColorEngine.wcagContrast(_currentHex, '#121110');
    final lightRatio = ColorEngine.wcagContrast(_currentHex, '#F4F1EA');
    final apcaDark = ColorEngine.apcaContrast(_currentHex, '#121110');
    final apcaLight = ColorEngine.apcaContrast(_currentHex, '#F4F1EA');
    final ramp = ColorEngine.generateTonalRamp(_currentHex, 9);

    return SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.only(bottom: viewInsetsBottom),
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: maxHeight),
          child: SingleChildScrollView(
            padding: const EdgeInsets.only(bottom: 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 36,
                    height: 3,
                    margin: const EdgeInsets.only(top: 10, bottom: 10),
                    color: ArenaColors.hairline,
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 12, 12),
                  child: BrusanSectionHeader(
                    eyebrow: widget.editingBase
                        ? strings.baseColorLabel
                        : '${strings.t('tuneTitle')} · #${widget.swatchIndex + 1}',
                    title: _currentHex,
                    trailing: BrusanIconCircle(
                      icon: Icons.close_rounded,
                      onPressed: _commitAndClose,
                      tooltip: strings.close,
                      size: 36,
                      iconSize: 18,
                    ),
                  ),
                ),

                // Live full-width 0px color banner
                Container(
                  height: 112,
                  color: fill,
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            _currentHex,
                            style: TextStyle(
                              fontFamily: ArenaTokens.fontHeading,
                              fontWeight: FontWeight.w900,
                              fontSize: 28,
                              letterSpacing: 0.6,
                              color: ink,
                              fontFeatures: const [FontFeature.tabularFigures()],
                            ),
                          ),
                          BrusanBadge(
                            label: 'OKLCH ${ColorEngine.formatOklch(_currentHex)}',
                            backgroundColor: ink.withValues(alpha: 0.14),
                            foregroundColor: ink,
                            borderColor: ink.withValues(alpha: 0.30),
                            fontSize: 9.5,
                          ),
                        ],
                      ),
                      Wrap(
                        spacing: 10,
                        runSpacing: 4,
                        children: [
                          _BannerContrastChip(
                            label:
                                '#121110  ${darkRatio.toStringAsFixed(2)}:1  Lc ${apcaDark.round()}',
                            ink: ink,
                            swatch: ArenaColors.bg,
                          ),
                          _BannerContrastChip(
                            label:
                                '#F4F1EA  ${lightRatio.toStringAsFixed(2)}:1  Lc ${apcaLight.round()}',
                            ink: ink,
                            swatch: ArenaColors.text,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // HEX input + color space toggle pills
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _hexCtrl,
                              textCapitalization: TextCapitalization.characters,
                              maxLength: 7,
                              inputFormatters: [
                                FilteringTextInputFormatter.allow(
                                  RegExp(r'[#0-9a-fA-F]'),
                                ),
                              ],
                              onChanged: _onHexInputChanged,
                              style: const TextStyle(
                                fontFamily: ArenaTokens.fontHeading,
                                fontWeight: FontWeight.w800,
                                fontSize: 15,
                                letterSpacing: 1.0,
                                color: ArenaColors.text,
                                fontFeatures: [FontFeature.tabularFigures()],
                              ),
                              decoration: InputDecoration(
                                labelText: strings.t('tuneHex'),
                                counterText: '',
                                errorText: _hexInvalid
                                    ? (strings.isEs ? 'HEX inválido' : 'Invalid HEX')
                                    : null,
                                suffixIcon: IconButton(
                                  icon: const Icon(Icons.copy_rounded, size: 17),
                                  onPressed: _copyHex,
                                  tooltip: strings.copyBtn,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Padding(
                            padding: const EdgeInsets.only(top: 2),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                BrusanPillButton(
                                  label: 'OKLCH',
                                  compact: true,
                                  height: 40,
                                  variant: _space == _TuneColorSpace.oklch
                                      ? BrusanButtonVariant.primary
                                      : BrusanButtonVariant.secondary,
                                  onPressed: () => setState(
                                    () => _space = _TuneColorSpace.oklch,
                                  ),
                                ),
                                const SizedBox(width: 6),
                                BrusanPillButton(
                                  label: 'HSL',
                                  compact: true,
                                  height: 40,
                                  variant: _space == _TuneColorSpace.hsl
                                      ? BrusanButtonVariant.primary
                                      : BrusanButtonVariant.secondary,
                                  onPressed: () => setState(
                                    () => _space = _TuneColorSpace.hsl,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 18),

                      // Sliders
                      if (_space == _TuneColorSpace.oklch) ...[
                        _TuneSlider(
                          label: strings.t('tuneOklchL'),
                          valueText: '${(_okL * 100).round()}%',
                          value: _okL,
                          min: 0,
                          max: 1,
                          onChanged: (v) => _onOklchChanged(l: v),
                        ),
                        const SizedBox(height: 8),
                        _TuneSlider(
                          label: strings.t('tuneOklchC'),
                          valueText: _okC.toStringAsFixed(3),
                          value: _okC,
                          min: 0,
                          max: 0.37,
                          onChanged: (v) => _onOklchChanged(c: v),
                        ),
                        const SizedBox(height: 8),
                        _TuneSlider(
                          label: strings.t('tuneOklchH'),
                          valueText: '${_okH.round()}°',
                          value: _okH,
                          min: 0,
                          max: 360,
                          onChanged: (v) => _onOklchChanged(h: v),
                        ),
                      ] else ...[
                        _TuneSlider(
                          label: strings.t('tuneHue'),
                          valueText: '${_hslH.round()}°',
                          value: _hslH,
                          min: 0,
                          max: 360,
                          onChanged: (v) => _onHslChanged(h: v),
                        ),
                        const SizedBox(height: 8),
                        _TuneSlider(
                          label: strings.t('tuneSat'),
                          valueText: '${_hslS.round()}%',
                          value: _hslS,
                          min: 0,
                          max: 100,
                          onChanged: (v) => _onHslChanged(s: v),
                        ),
                        const SizedBox(height: 8),
                        _TuneSlider(
                          label: strings.t('tuneLight'),
                          valueText: '${_hslL.round()}%',
                          value: _hslL,
                          min: 0,
                          max: 100,
                          onChanged: (v) => _onHslChanged(l: v),
                        ),
                      ],

                      const SizedBox(height: 18),

                      // Interactive 9-step OKLCH tonal ramp
                      BrusanSectionHeader(
                        eyebrow: strings.tonalRampTitle,
                      ),
                      const SizedBox(height: 8),
                      SizedBox(
                        height: 46,
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: List.generate(ramp.length, (i) {
                            final stepHex = ramp[i].toUpperCase();
                            final active = stepHex == _currentHex;
                            final stepInk = ArenaColors.inkFor(stepHex);
                            return Expanded(
                              child: GestureDetector(
                                onTap: () => _applyHexLive(
                                  stepHex,
                                  syncSliders: true,
                                ),
                                child: Container(
                                  decoration: BoxDecoration(
                                    color: ArenaColors.fromHex(stepHex),
                                    borderRadius: BorderRadius.zero,
                                    border: active
                                        ? Border.all(
                                            color: ArenaColors.gold,
                                            width: 2,
                                          )
                                        : Border.all(
                                            color: ArenaColors.bg
                                                .withValues(alpha: 0.25),
                                            width: 0.5,
                                          ),
                                  ),
                                  alignment: Alignment.center,
                                  child: active
                                      ? Container(
                                          width: 6,
                                          height: 6,
                                          color: stepInk,
                                        )
                                      : null,
                                ),
                              ),
                            );
                          }),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        strings.t('tonalRampDesc'),
                        style: const TextStyle(
                          fontFamily: ArenaTokens.fontBody,
                          fontSize: 11.5,
                          color: ArenaColors.textDim,
                        ),
                      ),

                      const SizedBox(height: 20),

                      // Bottom action pills
                      Row(
                        children: [
                          if (!widget.editingBase)
                            Expanded(
                              child: BrusanPillButton(
                                label: strings.t('setBaseBtn'),
                                icon: Icons.star_border_rounded,
                                variant: BrusanButtonVariant.secondary,
                                compact: true,
                                expand: true,
                                onPressed: _setAsBase,
                              ),
                            ),
                          if (!widget.editingBase) const SizedBox(width: 8),
                          BrusanPillButton(
                            label: strings.copyBtn,
                            icon: Icons.copy_rounded,
                            variant: BrusanButtonVariant.secondary,
                            compact: true,
                            onPressed: _copyHex,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: BrusanPillButton(
                              label: strings.isEs ? 'Listo' : 'Done',
                              icon: Icons.check_rounded,
                              variant: BrusanButtonVariant.primary,
                              compact: true,
                              expand: true,
                              onPressed: _commitAndClose,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _TuneSlider extends StatelessWidget {
  const _TuneSlider({
    required this.label,
    required this.valueText,
    required this.value,
    required this.min,
    required this.max,
    required this.onChanged,
  });

  final String label;
  final String valueText;
  final double value;
  final double min;
  final double max;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              label,
              style: const TextStyle(
                fontFamily: ArenaTokens.fontBody,
                fontWeight: FontWeight.w600,
                fontSize: 12,
                color: ArenaColors.textDim,
              ),
            ),
            Text(
              valueText,
              style: const TextStyle(
                fontFamily: ArenaTokens.fontHeading,
                fontWeight: FontWeight.w800,
                fontSize: 13,
                color: ArenaColors.text,
                fontFeatures: [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
        Slider(
          value: value.clamp(min, max),
          min: min,
          max: max,
          onChanged: onChanged,
        ),
      ],
    );
  }
}

class _BannerContrastChip extends StatelessWidget {
  const _BannerContrastChip({
    required this.label,
    required this.ink,
    required this.swatch,
  });

  final String label;
  final Color ink;
  final Color swatch;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: ink.withValues(alpha: 0.12),
        borderRadius: BorderRadius.zero,
        border: Border.all(color: ink.withValues(alpha: 0.25), width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              color: swatch,
              border: Border.all(color: ink.withValues(alpha: 0.6), width: 1),
            ),
          ),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(
              fontFamily: ArenaTokens.fontBody,
              fontWeight: FontWeight.w700,
              fontSize: 10.5,
              color: ink,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}
