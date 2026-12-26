import 'package:material_ui/material_ui.dart';

import '../core/color_engine.dart';
import '../core/models.dart';
import '../l10n/app_strings.dart';
import '../theme/arena_silicio_theme.dart';
import 'brusan_components.dart';

/// Interactive architectural 0px swatch tile supporting both vertical phone
/// stack rows and tall horizontal wide-screen columns.
class SwatchTile extends StatelessWidget {
  const SwatchTile({
    super.key,
    required this.index,
    required this.hex,
    required this.format,
    required this.isLocked,
    required this.isBase,
    required this.isFocused,
    required this.canDelete,
    required this.strings,
    required this.onTap,
    required this.onLongPress,
    required this.onToggleLock,
    required this.onTune,
    this.onDelete,
    this.verticalMode = false,
    this.compact = false,
  });

  final int index;
  final String hex;
  final ColorDisplayFormat format;
  final bool isLocked;
  final bool isBase;
  final bool isFocused;
  final bool canDelete;
  final AppStrings strings;
  final VoidCallback onTap;
  final VoidCallback onLongPress;
  final VoidCallback onToggleLock;
  final VoidCallback onTune;
  final VoidCallback? onDelete;
  final bool verticalMode;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final normHex = ColorEngine.normalizeHex(hex);
    final fill = ArenaColors.fromHex(normHex);
    final ink = ArenaColors.inkFor(normHex);
    final dimInk = ink.withValues(alpha: 0.72);
    final hairline = ink.withValues(alpha: 0.14);

    final primaryReadout = ColorEngine.formatColorValue(normHex, format);
    final secondaryReadout = format == ColorDisplayFormat.hex
        ? ColorEngine.formatOklch(normHex)
        : normHex;

    final darkRatio = ColorEngine.wcagContrast(normHex, '#121110');
    final lightRatio = ColorEngine.wcagContrast(normHex, '#F4F1EA');
    final darkOk = darkRatio >= 4.5;
    final lightOk = lightRatio >= 4.5;

    final content = verticalMode
        ? _buildVerticalColumn(
            fill: fill,
            ink: ink,
            dimInk: dimInk,
            hairline: hairline,
            normHex: normHex,
            primaryReadout: primaryReadout,
            secondaryReadout: secondaryReadout,
            darkRatio: darkRatio,
            lightRatio: lightRatio,
            darkOk: darkOk,
            lightOk: lightOk,
          )
        : _buildHorizontalRow(
            fill: fill,
            ink: ink,
            dimInk: dimInk,
            hairline: hairline,
            normHex: normHex,
            primaryReadout: primaryReadout,
            secondaryReadout: secondaryReadout,
            darkRatio: darkRatio,
            lightRatio: lightRatio,
            darkOk: darkOk,
            lightOk: lightOk,
          );

    return Semantics(
      label:
          '${strings.t('a11ySwatch')} ${index + 1}: $normHex${isBase ? ', ${strings.baseBadge}' : ''}${isLocked ? ', ${strings.lockedTag}' : ''}',
      hint: strings.t('a11yCopyValue'),
      button: true,
      child: Material(
        color: fill,
        borderRadius: BorderRadius.zero,
        child: InkWell(
          onTap: onTap,
          onLongPress: onLongPress,
          splashColor: ink.withValues(alpha: 0.14),
          highlightColor: ink.withValues(alpha: 0.08),
          child: content,
        ),
      ),
    );
  }

  Widget _buildHorizontalRow({
    required Color fill,
    required Color ink,
    required Color dimInk,
    required Color hairline,
    required String normHex,
    required String primaryReadout,
    required String secondaryReadout,
    required double darkRatio,
    required double lightRatio,
    required bool darkOk,
    required bool lightOk,
  }) {
    final btnSize = compact ? 36.0 : 40.0;
    final iconSize = compact ? 17.0 : 18.0;

    return Container(
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(color: hairline, width: 1),
          left: isFocused
              ? BorderSide(color: ArenaColors.gold, width: 3)
              : BorderSide.none,
        ),
      ),
      padding: EdgeInsets.only(
        left: compact ? 12 : 16,
        right: compact ? 8 : 10,
        top: 8,
        bottom: 8,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // Drag handle
          ReorderableDragStartListener(
            index: index,
            child: Semantics(
              label: strings.t('a11yDragSwatch'),
              child: Padding(
                padding: const EdgeInsets.only(right: 8, top: 8, bottom: 8),
                child: Icon(
                  Icons.drag_indicator_rounded,
                  size: 20,
                  color: ink.withValues(alpha: 0.55),
                ),
              ),
            ),
          ),

          // Readout column
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                if (isBase || isLocked)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      children: [
                        if (isBase)
                          BrusanBadge(
                            label: strings.baseBadge,
                            backgroundColor: ink,
                            foregroundColor: fill,
                            borderColor: ink,
                            fontSize: 8.5,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                          ),
                        if (isLocked)
                          BrusanBadge(
                            label: strings.lockedTag,
                            backgroundColor: Colors.transparent,
                            foregroundColor: ink,
                            borderColor: ink.withValues(alpha: 0.45),
                            fontSize: 8.5,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 5,
                              vertical: 2,
                            ),
                          ),
                      ],
                    ),
                  ),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    primaryReadout,
                    maxLines: 1,
                    style: TextStyle(
                      fontFamily: ArenaTokens.fontHeading,
                      fontWeight: FontWeight.w900,
                      fontSize: format == ColorDisplayFormat.hex ? 24 : 18,
                      height: 1.08,
                      letterSpacing: format == ColorDisplayFormat.hex ? 0.5 : 0.1,
                      color: ink,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
                const SizedBox(height: 3),
                Wrap(
                  spacing: 8,
                  runSpacing: 2,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      secondaryReadout,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: ArenaTokens.fontBody,
                        fontWeight: FontWeight.w600,
                        fontSize: 11,
                        letterSpacing: 0.4,
                        color: dimInk,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                    _ContrastDots(
                      ink: ink,
                      darkRatio: darkRatio,
                      lightRatio: lightRatio,
                      darkOk: darkOk,
                      lightOk: lightOk,
                    ),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(width: 6),

          // Action circles (minimum 40px touch targets on regular screens)
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              BrusanIconCircle(
                icon: isLocked ? Icons.lock_rounded : Icons.lock_open_rounded,
                onPressed: onToggleLock,
                tooltip: isLocked ? strings.t('unlockBtn') : strings.t('lockBtn'),
                semanticLabel: strings.t('a11yLockSwatch'),
                size: btnSize,
                iconSize: iconSize,
                backgroundColor: isLocked ? ink : Colors.transparent,
                borderColor: isLocked ? ink : ink.withValues(alpha: 0.32),
                iconColor: isLocked ? fill : ink,
              ),
              const SizedBox(width: 6),
              BrusanIconCircle(
                icon: Icons.tune_rounded,
                onPressed: onTune,
                tooltip: strings.t('tuneBtn'),
                size: btnSize,
                iconSize: iconSize,
                backgroundColor: Colors.transparent,
                borderColor: ink.withValues(alpha: 0.32),
                iconColor: ink,
              ),
              if (canDelete && onDelete != null) ...[
                const SizedBox(width: 6),
                BrusanIconCircle(
                  icon: Icons.close_rounded,
                  onPressed: onDelete,
                  tooltip: strings.t('removeBtn'),
                  size: btnSize,
                  iconSize: iconSize,
                  backgroundColor: Colors.transparent,
                  borderColor: ink.withValues(alpha: 0.28),
                  iconColor: ink.withValues(alpha: 0.85),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildVerticalColumn({
    required Color fill,
    required Color ink,
    required Color dimInk,
    required Color hairline,
    required String normHex,
    required String primaryReadout,
    required String secondaryReadout,
    required double darkRatio,
    required double lightRatio,
    required bool darkOk,
    required bool lightOk,
  }) {
    return Container(
      decoration: BoxDecoration(
        border: Border(
          right: BorderSide(color: hairline, width: 1),
          bottom: isFocused
              ? const BorderSide(color: ArenaColors.gold, width: 3)
              : BorderSide.none,
        ),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // Drag handle at top
          ReorderableDragStartListener(
            index: index,
            child: Semantics(
              label: strings.t('a11yDragSwatch'),
              child: Padding(
                padding: const EdgeInsets.all(6),
                child: Icon(
                  Icons.drag_handle_rounded,
                  size: 20,
                  color: ink.withValues(alpha: 0.55),
                ),
              ),
            ),
          ),

          if (isBase) ...[
            const SizedBox(height: 6),
            BrusanBadge(
              label: strings.baseBadge,
              backgroundColor: ink,
              foregroundColor: fill,
              borderColor: ink,
              fontSize: 9,
            ),
          ],
          if (isLocked) ...[
            const SizedBox(height: 6),
            BrusanBadge(
              label: strings.lockedTag,
              backgroundColor: Colors.transparent,
              foregroundColor: ink,
              borderColor: ink.withValues(alpha: 0.45),
              fontSize: 8.5,
            ),
          ],

          const Spacer(),

          // Vertical action buttons cluster
          BrusanIconCircle(
            icon: isLocked ? Icons.lock_rounded : Icons.lock_open_rounded,
            onPressed: onToggleLock,
            tooltip: isLocked ? strings.t('unlockBtn') : strings.t('lockBtn'),
            semanticLabel: strings.t('a11yLockSwatch'),
            size: 40,
            iconSize: 18,
            backgroundColor: isLocked ? ink : Colors.transparent,
            borderColor: isLocked ? ink : ink.withValues(alpha: 0.34),
            iconColor: isLocked ? fill : ink,
          ),
          const SizedBox(height: 10),
          BrusanIconCircle(
            icon: Icons.tune_rounded,
            onPressed: onTune,
            tooltip: strings.t('tuneBtn'),
            size: 40,
            iconSize: 18,
            backgroundColor: Colors.transparent,
            borderColor: ink.withValues(alpha: 0.34),
            iconColor: ink,
          ),
          if (canDelete && onDelete != null) ...[
            const SizedBox(height: 10),
            BrusanIconCircle(
              icon: Icons.close_rounded,
              onPressed: onDelete,
              tooltip: strings.t('removeBtn'),
              size: 40,
              iconSize: 18,
              backgroundColor: Colors.transparent,
              borderColor: ink.withValues(alpha: 0.28),
              iconColor: ink.withValues(alpha: 0.85),
            ),
          ],

          const Spacer(),

          // Color readout anchored at bottom
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              primaryReadout,
              maxLines: 1,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: ArenaTokens.fontHeading,
                fontWeight: FontWeight.w900,
                fontSize: format == ColorDisplayFormat.hex ? 22 : 16,
                letterSpacing: format == ColorDisplayFormat.hex ? 0.6 : 0.1,
                color: ink,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
          const SizedBox(height: 5),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              secondaryReadout,
              maxLines: 1,
              style: TextStyle(
                fontFamily: ArenaTokens.fontBody,
                fontWeight: FontWeight.w600,
                fontSize: 11,
                letterSpacing: 0.4,
                color: dimInk,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
          const SizedBox(height: 8),
          _ContrastDots(
            ink: ink,
            darkRatio: darkRatio,
            lightRatio: lightRatio,
            darkOk: darkOk,
            lightOk: lightOk,
          ),
        ],
      ),
    );
  }
}

class _ContrastDots extends StatelessWidget {
  const _ContrastDots({
    required this.ink,
    required this.darkRatio,
    required this.lightRatio,
    required this.darkOk,
    required this.lightOk,
  });

  final Color ink;
  final double darkRatio;
  final double lightRatio;
  final bool darkOk;
  final bool lightOk;

  @override
  Widget build(BuildContext context) {
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _dotLabel(
            swatch: ArenaColors.bg,
            text: 'D ${darkRatio.toStringAsFixed(1)}',
            ok: darkOk,
          ),
          const SizedBox(width: 8),
          _dotLabel(
            swatch: ArenaColors.text,
            text: 'L ${lightRatio.toStringAsFixed(1)}',
            ok: lightOk,
          ),
        ],
      ),
    );
  }

  Widget _dotLabel({
    required Color swatch,
    required String text,
    required bool ok,
  }) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 7,
          height: 7,
          decoration: BoxDecoration(
            color: swatch,
            borderRadius: BorderRadius.zero,
            border: Border.all(color: ink.withValues(alpha: 0.55), width: 1),
          ),
        ),
        const SizedBox(width: 3),
        Text(
          text,
          style: TextStyle(
            fontFamily: ArenaTokens.fontBody,
            fontWeight: ok ? FontWeight.w700 : FontWeight.w500,
            fontSize: 10,
            color: ink.withValues(alpha: ok ? 0.88 : 0.48),
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }
}
