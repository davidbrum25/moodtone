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

class _PaletteRoles {
  const _PaletteRoles({
    required this.bg,
    required this.surface,
    required this.accent,
    required this.secondary,
    required this.ink,
  });

  final String bg;
  final String surface;
  final String accent;
  final String secondary;
  final String ink;
}

/// Editorial & UI live mockups with auto/rotatable palette roles and OKLab ribbon.
class PreviewMockupsView extends StatefulWidget {
  const PreviewMockupsView({super.key, required this.controller});

  final PaletteController controller;

  @override
  State<PreviewMockupsView> createState() => _PreviewMockupsViewState();
}

class _PreviewMockupsViewState extends State<PreviewMockupsView> {
  int _rotation = 0;

  static Color _hexToColor(String hex) {
    final rgb = ColorEngine.parseHexColor(hex);
    if (rgb == null) return _asGold;
    return Color.fromARGB(255, rgb[0], rgb[1], rgb[2]);
  }

  _PaletteRoles _resolveRoles(List<String> rawColors) {
    if (rawColors.isEmpty) {
      return const _PaletteRoles(
        bg: '#121110',
        surface: '#24201B',
        accent: '#D4A359',
        secondary: '#2589BD',
        ink: '#F4F1EA',
      );
    }

    final colors = rawColors.map(ColorEngine.normalizeHex).toList(growable: false);
    final n = colors.length;

    if (_rotation % n == 0) {
      // Auto semantic role assignment: darkest bg, highest-contrast ink,
      // nearest non-bg surface, highest-chroma accent, distinct secondary.
      final byLum = List<int>.generate(n, (i) => i)
        ..sort(
          (a, b) => ColorEngine.wcagLuminance(colors[a])
              .compareTo(ColorEngine.wcagLuminance(colors[b])),
        );
      final bgIdx = byLum.first;
      final bg = colors[bgIdx];

      // Pick ink with highest contrast vs bg
      var inkIdx = byLum.last;
      var bestRatio = ColorEngine.wcagContrast(bg, colors[inkIdx]);
      for (var i = 0; i < n; i++) {
        final r = ColorEngine.wcagContrast(bg, colors[i]);
        if (r > bestRatio) {
          bestRatio = r;
          inkIdx = i;
        }
      }
      final ink = bestRatio >= 3.0
          ? colors[inkIdx]
          : ColorEngine.normalizeHex(ColorEngine.contrastInk(bg));

      // Surface: prefer a different color close in luminance to bg
      var surfaceIdx = n > 2 ? byLum[1] : bgIdx;
      if (surfaceIdx == inkIdx && n > 2) {
        surfaceIdx = byLum.length > 2 ? byLum[2] : bgIdx;
      }
      final surface = n == 2
          ? ColorEngine.interpolateOklabHex(bg, colors[inkIdx], 0.14)
          : colors[surfaceIdx];

      // Accent: highest chroma not equal to bg/ink/surface
      final remaining = <int>[];
      for (var i = 0; i < n; i++) {
        if (i != bgIdx && i != inkIdx) remaining.add(i);
      }
      remaining.sort(
        (a, b) => ColorEngine.hexToOklch(colors[b])
            .c
            .compareTo(ColorEngine.hexToOklch(colors[a]).c),
      );
      final accentIdx = remaining.isNotEmpty
          ? remaining.first
          : (inkIdx != bgIdx ? inkIdx : 0);
      final secondaryIdx = remaining.length > 1
          ? remaining.firstWhere((i) => i != accentIdx && i != surfaceIdx,
              orElse: () => remaining[1])
          : (surfaceIdx != accentIdx ? surfaceIdx : inkIdx);

      return _PaletteRoles(
        bg: bg,
        surface: surface,
        accent: colors[accentIdx],
        secondary: colors[secondaryIdx],
        ink: ink,
      );
    }

    // Rotated mode: cycle bg cleanly, keep contrasting ink readable
    final offset = _rotation % n;
    final bg = colors[offset];
    final surface = colors[(offset + 1) % n];
    final accent = colors[(offset + 2) % n];
    final secondary = colors[(offset + 3) % n];
    String bestInk = colors[(offset + 4) % n];
    var bestInkRatio = ColorEngine.wcagContrast(bg, bestInk);
    for (final c in colors) {
      final r = ColorEngine.wcagContrast(bg, c);
      if (r > bestInkRatio) {
        bestInkRatio = r;
        bestInk = c;
      }
    }
    if (bestInkRatio < 3.0) {
      bestInk = ColorEngine.normalizeHex(ColorEngine.contrastInk(bg));
    }

    return _PaletteRoles(
      bg: bg,
      surface: surface,
      accent: accent,
      secondary: secondary,
      ink: bestInk,
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final s = widget.controller.strings;
        final colors = widget.controller.palette.colors;
        final roles = _resolveRoles(colors);

        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 108),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Role assignment strip + Auto / Rotate buttons
              _buildRolesCard(s, roles, colors.length),
              const SizedBox(height: 16),

              // 1. Póster Editorial BRUSAN
              _buildPosterMockup(s, roles),
              const SizedBox(height: 16),

              // 2. UI App Card / Dashboard
              _buildUiCardMockup(s, roles),
              const SizedBox(height: 16),

              // 3. Sistema de Marca (3 monograms + 60/30/10 bar)
              _buildBrandSystemMockup(s, roles),
              const SizedBox(height: 16),

              // OKLab Perceptual Gradient Ribbon
              _buildOklabRibbonCard(s, colors),
            ],
          ),
        );
      },
    );
  }

  Widget _buildRolesCard(AppStrings s, _PaletteRoles roles, int count) {
    final entries = <(String, String)>[
      (s.t('roleBg'), roles.bg),
      (s.t('roleSurface'), roles.surface),
      (s.t('roleAccent'), roles.accent),
      (s.t('roleSecondary'), roles.secondary),
      (s.t('roleInk'), roles.ink),
    ];

    return Container(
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
                child: Text(
                  s.isEs ? 'ROLES DE LA PALETA' : 'PALETTE ROLES',
                  style: const TextStyle(
                    fontFamily: _fontBody,
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.4,
                    color: _asInkMuted,
                  ),
                ),
              ),
              GestureDetector(
                onTap: () {
                  setState(() => _rotation = 0);
                  NativeBridge.instance.hapticLight();
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
                  decoration: BoxDecoration(
                    color: _rotation == 0 ? _asGold : _asSurfaceAlt,
                    borderRadius: BorderRadius.circular(9999),
                    border: Border.all(color: _rotation == 0 ? _asGold : _asBorder),
                  ),
                  child: Text(
                    'Auto',
                    style: TextStyle(
                      fontFamily: _fontBody,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: _rotation == 0 ? _asBg : _asInk,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              GestureDetector(
                onTap: () {
                  setState(() => _rotation = (_rotation + 1) % (count == 0 ? 1 : count));
                  NativeBridge.instance.hapticLight();
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
                  decoration: BoxDecoration(
                    color: _asBg,
                    borderRadius: BorderRadius.circular(9999),
                    border: Border.all(color: _asGold.withValues(alpha: 0.7)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.refresh_rounded, size: 13, color: _asGold),
                      const SizedBox(width: 4),
                      Text(
                        s.t('previewRotateRoles'),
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
          const SizedBox(height: 10),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (var i = 0; i < entries.length; i++)
                  Container(
                    margin: EdgeInsets.only(right: i == entries.length - 1 ? 0 : 8),
                    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
                    decoration: BoxDecoration(
                      color: _asBg,
                      border: Border.all(color: _asBorder),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 14,
                          height: 14,
                          decoration: BoxDecoration(
                            color: _hexToColor(entries[i].$2),
                            border: Border.all(
                              color: _asInk.withValues(alpha: 0.25),
                              width: 0.8,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              entries[i].$1,
                              style: const TextStyle(
                                fontFamily: _fontBody,
                                fontSize: 9.5,
                                fontWeight: FontWeight.w600,
                                color: _asInkMuted,
                              ),
                            ),
                            Text(
                              entries[i].$2,
                              style: const TextStyle(
                                fontFamily: _fontBody,
                                fontSize: 10.5,
                                fontWeight: FontWeight.w700,
                                color: _asInk,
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
        ],
      ),
    );
  }

  Widget _buildPosterMockup(AppStrings s, _PaletteRoles roles) {
    final bg = _hexToColor(roles.bg);
    final surface = _hexToColor(roles.surface);
    final accent = _hexToColor(roles.accent);
    final secondary = _hexToColor(roles.secondary);
    final ink = _hexToColor(roles.ink);

    return Container(
      decoration: BoxDecoration(
        color: bg,
        border: Border.all(color: _asBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Top editorial bar
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 10),
            child: Row(
              children: [
                Container(width: 11, height: 11, color: accent),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'BRUSAN · ${s.t('posterKicker')}',
                    style: TextStyle(
                      fontFamily: _fontBody,
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.8,
                      color: ink.withValues(alpha: 0.78),
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                Text(
                  'ED. 01',
                  style: TextStyle(
                    fontFamily: _fontBody,
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.2,
                    color: accent,
                  ),
                ),
              ],
            ),
          ),

          // Geometric monolith composition (0px)
          SizedBox(
            height: 92,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(flex: 5, child: Container(height: 82, color: surface)),
                  const SizedBox(width: 6),
                  Expanded(flex: 3, child: Container(height: 58, color: secondary)),
                  const SizedBox(width: 6),
                  Expanded(flex: 2, child: Container(height: 92, color: accent)),
                  const SizedBox(width: 6),
                  Expanded(
                    flex: 1,
                    child: Container(
                      height: 36,
                      color: ink.withValues(alpha: 0.85),
                    ),
                  ),
                ],
              ),
            ),
          ),

          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  s.t('posterTitle'),
                  style: TextStyle(
                    fontFamily: _fontDisplay,
                    fontSize: 28,
                    fontWeight: FontWeight.w900,
                    height: 1.04,
                    letterSpacing: -0.8,
                    color: ink,
                  ),
                ),
                const SizedBox(height: 12),
                Container(height: 1, color: ink.withValues(alpha: 0.16)),
                const SizedBox(height: 10),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Flexible(
                      child: Text(
                        s.t('posterMeta'),
                        style: TextStyle(
                          fontFamily: _fontBody,
                          fontSize: 9.5,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1.3,
                          color: ink.withValues(alpha: 0.68),
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    Text(
                      roles.accent,
                      style: TextStyle(
                        fontFamily: _fontBody,
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: ink.withValues(alpha: 0.82),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildUiCardMockup(AppStrings s, _PaletteRoles roles) {
    final bg = _hexToColor(roles.bg);
    final surface = _hexToColor(roles.surface);
    final accent = _hexToColor(roles.accent);
    final secondary = _hexToColor(roles.secondary);
    final candidateInkRatio = ColorEngine.wcagContrast(roles.ink, roles.surface);
    final inkHex = candidateInkRatio >= 3.0
        ? roles.ink
        : ColorEngine.normalizeHex(ColorEngine.contrastInk(roles.surface));
    final ink = _hexToColor(inkHex);
    final surfaceInkRatio = ColorEngine.wcagContrast(inkHex, roles.surface);
    final tier = ColorEngine.wcagTier(surfaceInkRatio).tier;
    final accentInk = _hexToColor(ColorEngine.contrastInk(roles.accent));
    final secInk = _hexToColor(ColorEngine.contrastInk(roles.secondary));

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: bg,
        border: Border.all(color: _asBorder),
      ),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: surface,
          border: Border.all(color: ink.withValues(alpha: 0.14)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    s.t('uiEyebrow'),
                    style: TextStyle(
                      fontFamily: _fontBody,
                      fontSize: 9.5,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.4,
                      color: ink.withValues(alpha: 0.7),
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: secondary,
                    borderRadius: BorderRadius.circular(9999),
                  ),
                  child: Text(
                    '+12.8%',
                    style: TextStyle(
                      fontFamily: _fontBody,
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      color: secInk,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(
                  child: Text(
                    s.t('uiTitle'),
                    style: TextStyle(
                      fontFamily: _fontDisplay,
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      color: ink,
                      height: 1.1,
                    ),
                  ),
                ),
                Text(
                  '94.2',
                  style: TextStyle(
                    fontFamily: _fontDisplay,
                    fontSize: 26,
                    fontWeight: FontWeight.w900,
                    color: accent,
                    height: 1.0,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              s.t('uiBody'),
              style: TextStyle(
                fontFamily: _fontBody,
                fontSize: 12.5,
                height: 1.42,
                color: ink.withValues(alpha: 0.85),
              ),
            ),
            const SizedBox(height: 12),
            // Fake 0px input
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
              decoration: BoxDecoration(
                color: bg.withValues(alpha: 0.35),
                border: Border.all(color: ink.withValues(alpha: 0.2)),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.search_rounded,
                    size: 14,
                    color: ink.withValues(alpha: 0.6),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    s.t('uiInputPlaceholder'),
                    style: TextStyle(
                      fontFamily: _fontBody,
                      fontSize: 12,
                      color: ink.withValues(alpha: 0.55),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
                  decoration: BoxDecoration(
                    color: accent,
                    borderRadius: BorderRadius.circular(9999),
                  ),
                  child: Text(
                    s.t('uiPrimaryCta'),
                    style: TextStyle(
                      fontFamily: _fontBody,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: accentInk,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                  decoration: BoxDecoration(
                    color: Colors.transparent,
                    borderRadius: BorderRadius.circular(9999),
                    border: Border.all(color: ink.withValues(alpha: 0.45)),
                  ),
                  child: Text(
                    s.t('uiSecondaryCta'),
                    style: TextStyle(
                      fontFamily: _fontBody,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: ink,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            // Readability check footer
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
              decoration: BoxDecoration(
                color: _asBg.withValues(alpha: 0.85),
                border: Border.all(
                  color: surfaceInkRatio >= 4.5 ? _asCobalt : _asRose,
                  width: 0.9,
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    surfaceInkRatio >= 4.5
                        ? Icons.check_circle_outline_rounded
                        : Icons.warning_amber_rounded,
                    size: 14,
                    color: surfaceInkRatio >= 4.5 ? _asCobaltText : _asRose,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      s.isEs
                          ? 'Tinta sobre superficie · ${surfaceInkRatio.toStringAsFixed(1)}:1 ($tier)'
                          : 'Ink on surface · ${surfaceInkRatio.toStringAsFixed(1)}:1 ($tier)',
                      style: TextStyle(
                        fontFamily: _fontBody,
                        fontSize: 10.5,
                        fontWeight: FontWeight.w600,
                        color: surfaceInkRatio >= 4.5 ? _asInk : _asRose,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBrandSystemMockup(AppStrings s, _PaletteRoles roles) {
    final tiles = <(String, String, String)>[
      ('Br.', roles.bg, roles.ink),
      ('01', roles.accent, ColorEngine.contrastInk(roles.accent)),
      ('M·', roles.secondary, ColorEngine.contrastInk(roles.secondary)),
    ];

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _asSurface,
        border: Border.all(color: _asBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            s.isEs ? 'SISTEMA DE MARCA · 60 / 30 / 10' : 'BRAND SYSTEM · 60 / 30 / 10',
            style: const TextStyle(
              fontFamily: _fontBody,
              fontSize: 10.5,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.4,
              color: _asInkMuted,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              for (var i = 0; i < tiles.length; i++) ...[
                Expanded(
                  child: AspectRatio(
                    aspectRatio: 1.0,
                    child: Container(
                      decoration: BoxDecoration(
                        color: _hexToColor(tiles[i].$2),
                        border: Border.all(
                          color: _asInk.withValues(alpha: 0.14),
                          width: 0.8,
                        ),
                      ),
                      child: Stack(
                        children: [
                          Positioned(
                            top: 8,
                            left: 8,
                            child: Text(
                              '0${i + 1}',
                              style: TextStyle(
                                fontFamily: _fontBody,
                                fontSize: 9,
                                fontWeight: FontWeight.w700,
                                color: _hexToColor(tiles[i].$3).withValues(alpha: 0.6),
                              ),
                            ),
                          ),
                          Center(
                            child: Text(
                              tiles[i].$1,
                              style: TextStyle(
                                fontFamily: _fontDisplay,
                                fontSize: 28,
                                fontWeight: FontWeight.w900,
                                letterSpacing: -1.0,
                                color: _hexToColor(tiles[i].$3),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                if (i < tiles.length - 1) const SizedBox(width: 8),
              ],
            ],
          ),
          const SizedBox(height: 14),
          // 60 / 30 / 10 proportion bar
          SizedBox(
            height: 22,
            child: Row(
              children: [
                Expanded(
                  flex: 6,
                  child: Container(
                    decoration: BoxDecoration(
                      color: _hexToColor(roles.bg),
                      border: Border.all(color: _asBorder, width: 0.6),
                    ),
                  ),
                ),
                Expanded(
                  flex: 3,
                  child: Container(
                    decoration: BoxDecoration(
                      color: _hexToColor(roles.secondary),
                      border: Border.all(color: _asBorder, width: 0.6),
                    ),
                  ),
                ),
                Expanded(
                  flex: 1,
                  child: Container(
                    decoration: BoxDecoration(
                      color: _hexToColor(roles.accent),
                      border: Border.all(color: _asBorder, width: 0.6),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(
                flex: 6,
                child: Text(
                  '60% · ${roles.bg}',
                  style: const TextStyle(
                    fontFamily: _fontBody,
                    fontSize: 9.5,
                    fontWeight: FontWeight.w600,
                    color: _asInkMuted,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Expanded(
                flex: 3,
                child: Text(
                  '30%',
                  style: const TextStyle(
                    fontFamily: _fontBody,
                    fontSize: 9.5,
                    fontWeight: FontWeight.w600,
                    color: _asInkMuted,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
              const Expanded(
                flex: 1,
                child: Text(
                  '10%',
                  style: TextStyle(
                    fontFamily: _fontBody,
                    fontSize: 9.5,
                    fontWeight: FontWeight.w700,
                    color: _asGold,
                  ),
                  textAlign: TextAlign.right,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildOklabRibbonCard(AppStrings s, List<String> colors) {
    final safeColors = colors.isEmpty ? const ['#121110', '#D4A359'] : colors;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _asSurface,
        border: Border.all(color: _asBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: Text(
                  s.t('ribbonLabel'),
                  style: const TextStyle(
                    fontFamily: _fontBody,
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.4,
                    color: _asInkMuted,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const Text(
                'OKLab',
                style: TextStyle(
                  fontFamily: _fontBody,
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  color: _asGold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            height: 44,
            decoration: BoxDecoration(
              border: Border.all(color: _asBorder),
            ),
            child: CustomPaint(
              painter: _OklabRibbonPainter(safeColors),
              size: const Size(double.infinity, 44),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                ColorEngine.normalizeHex(safeColors.first),
                style: const TextStyle(
                  fontFamily: _fontBody,
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                  color: _asInkMuted,
                ),
              ),
              Text(
                safeColors.length > 2
                    ? ColorEngine.normalizeHex(safeColors[safeColors.length ~/ 2])
                    : ColorEngine.interpolateOklabHex(safeColors.first, safeColors.last, 0.5),
                style: const TextStyle(
                  fontFamily: _fontBody,
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                  color: _asInkMuted,
                ),
              ),
              Text(
                ColorEngine.normalizeHex(safeColors.last),
                style: const TextStyle(
                  fontFamily: _fontBody,
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                  color: _asInkMuted,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Renders a perceptually smooth multi-stop OKLab ribbon via `ColorEngine.interpolateOklabHex`.
class _OklabRibbonPainter extends CustomPainter {
  _OklabRibbonPainter(this.hexColors);

  final List<String> hexColors;

  @override
  void paint(Canvas canvas, Size size) {
    if (hexColors.isEmpty || size.width <= 0 || size.height <= 0) return;
    if (hexColors.length == 1) {
      final rgb = ColorEngine.parseHexColor(hexColors.first) ?? const [212, 163, 89];
      canvas.drawRect(
        Offset.zero & size,
        Paint()..color = Color.fromARGB(255, rgb[0], rgb[1], rgb[2]),
      );
      return;
    }

    const totalSamples = 48;
    final segments = hexColors.length - 1;
    final colors = <Color>[];
    final stops = <double>[];

    for (var i = 0; i <= totalSamples; i++) {
      final globalT = i / totalSamples;
      final scaled = globalT * segments;
      final seg = scaled.floor().clamp(0, segments - 1);
      final localT = (scaled - seg).clamp(0.0, 1.0);
      final hex = ColorEngine.interpolateOklabHex(
        hexColors[seg],
        hexColors[seg + 1],
        localT,
      );
      final rgb = ColorEngine.parseHexColor(hex) ?? const [212, 163, 89];
      colors.add(Color.fromARGB(255, rgb[0], rgb[1], rgb[2]));
      stops.add(globalT);
    }

    final shader = LinearGradient(
      colors: colors,
      stops: stops,
    ).createShader(Offset.zero & size);

    canvas.drawRect(Offset.zero & size, Paint()..shader = shader);
  }

  @override
  bool shouldRepaint(covariant _OklabRibbonPainter oldDelegate) {
    if (oldDelegate.hexColors.length != hexColors.length) return true;
    for (var i = 0; i < hexColors.length; i++) {
      if (oldDelegate.hexColors[i] != hexColors[i]) return true;
    }
    return false;
  }
}
