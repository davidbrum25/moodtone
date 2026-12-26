import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/color_engine.dart';
import '../core/models.dart';
import '../core/moodinfinite_bridge.dart';
import '../platform/native_bridge.dart';
import '../state/palette_controller.dart';
import '../theme/arena_silicio_theme.dart';
import '../widgets/brusan_components.dart';
import '../widgets/mode_picker_sheet.dart';
import '../widgets/settings_sheet.dart';
import '../widgets/swatch_tile.dart';
import '../widgets/tune_sheet.dart';

/// Primary interactive color studio screen for Moodtone mobile.
class StudioScreen extends StatefulWidget {
  const StudioScreen({
    super.key,
    required this.controller,
    this.isCompactPane = false,
  });

  final PaletteController controller;

  /// True when embedded as the left dual-pane studio strip on wide screens.
  final bool isCompactPane;

  @override
  State<StudioScreen> createState() => _StudioScreenState();
}

class _StudioScreenState extends State<StudioScreen> {
  PaletteController get _ctrl => widget.controller;

  Future<void> _copySwatchValue(int index, String hex) async {
    final norm = ColorEngine.normalizeHex(hex);
    final formatted = ColorEngine.formatColorValue(norm, _ctrl.displayFormat);
    try {
      await Clipboard.setData(ClipboardData(text: formatted));
      _ctrl.setFocusedIndex(index);
      _ctrl.showToast('${_ctrl.strings.t('toastCopiedHex')} $formatted');
      if (_ctrl.hapticsEnabled) {
        await NativeBridge.instance.hapticLight();
      }
    } catch (_) {
      _ctrl.showToast(_ctrl.strings.t('toastCopyFail'));
    }
  }

  Future<void> _promptRename() async {
    final strings = _ctrl.strings;
    final textCtrl = TextEditingController(text: _ctrl.palette.name);
    final result = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(strings.paletteNameLabel),
        content: TextField(
          controller: textCtrl,
          autofocus: true,
          maxLength: 64,
          textInputAction: TextInputAction.done,
          onSubmitted: (v) => Navigator.of(ctx).pop(v),
          decoration: InputDecoration(
            hintText: strings.paletteNamePlaceholder,
            counterText: '',
          ),
        ),
        actions: [
          BrusanPillButton(
            label: strings.cancel,
            variant: BrusanButtonVariant.ghost,
            compact: true,
            onPressed: () => Navigator.of(ctx).pop(),
          ),
          BrusanPillButton(
            label: strings.saveBtn,
            variant: BrusanButtonVariant.primary,
            compact: true,
            onPressed: () => Navigator.of(ctx).pop(textCtrl.text),
          ),
        ],
      ),
    );
    textCtrl.dispose();
    if (result != null) {
      _ctrl.setName(result);
    }
  }

  void _openMoodinfiniteSheet() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: ArenaColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.zero,
        side: BorderSide(color: ArenaColors.hairline, width: 1),
      ),
      builder: (ctx) => _MoodinfiniteQuickSheet(controller: _ctrl),
    );
  }

  void _openTune(int index, {bool editingBase = false}) {
    TuneSheet.show(
      context,
      _ctrl,
      swatchIndex: index,
      editingBase: editingBase,
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _ctrl,
      builder: (context, _) {
        final strings = _ctrl.strings;
        final palette = _ctrl.palette;
        final displayName = palette.name.trim().isEmpty
            ? strings.paletteNamePlaceholder
            : palette.name.trim();
        final compact = widget.isCompactPane;

        return SafeArea(
          bottom: false,
          child: ColoredBox(
            color: ArenaColors.bg,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Top editorial bar
                _buildTopBar(
                  displayName: displayName,
                  compact: compact,
                ),

                // Control strip (0px surface)
                _buildControlStrip(
                  palette: palette,
                  compact: compact,
                ),

                // Main architectural swatch stage
                Expanded(
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final useVerticalColumns =
                          !compact && constraints.maxWidth >= 760;
                      return useVerticalColumns
                          ? _buildHorizontalStage(palette, constraints)
                          : _buildVerticalStage(palette, constraints, compact);
                    },
                  ),
                ),

                // Bottom info strip
                _buildBottomInfoStrip(palette, compact),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildTopBar({
    required String displayName,
    required bool compact,
  }) {
    final strings = _ctrl.strings;
    final btnSize = compact ? 34.0 : 38.0;
    final iconSize = compact ? 17.0 : 18.0;
    final gap = compact ? 4.0 : 6.0;

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 10 : 14,
        vertical: 10,
      ),
      decoration: const BoxDecoration(
        color: ArenaColors.bg,
        border: Border(bottom: BorderSide(color: ArenaColors.hairline, width: 1)),
      ),
      child: Row(
        children: [
          BrusanIsotipo(size: compact ? 22 : 25, color: ArenaColors.gold),
          const SizedBox(width: 10),
          Expanded(
            child: GestureDetector(
              onTap: _promptRename,
              behavior: HitTestBehavior.opaque,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'MOODTONE · ${strings.appTagline}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontFamily: ArenaTokens.fontBody,
                      fontWeight: FontWeight.w700,
                      fontSize: 9,
                      letterSpacing: 1.5,
                      color: ArenaColors.textDim,
                    ),
                  ),
                  const SizedBox(height: 1),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Flexible(
                        child: Text(
                          displayName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontFamily: ArenaTokens.fontHeading,
                            fontWeight: FontWeight.w800,
                            fontSize: compact ? 14.5 : 16,
                            height: 1.15,
                            color: ArenaColors.text,
                          ),
                        ),
                      ),
                      const SizedBox(width: 4),
                      const Icon(
                        Icons.edit_outlined,
                        size: 13,
                        color: ArenaColors.textMuted,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          SizedBox(width: gap),
          BrusanIconCircle(
            icon: Icons.undo_rounded,
            onPressed: _ctrl.canUndo ? _ctrl.undo : null,
            tooltip: strings.undoTitle,
            size: btnSize,
            iconSize: iconSize,
          ),
          SizedBox(width: gap),
          BrusanIconCircle(
            icon: Icons.redo_rounded,
            onPressed: _ctrl.canRedo ? _ctrl.redo : null,
            tooltip: strings.redoTitle,
            size: btnSize,
            iconSize: iconSize,
          ),
          SizedBox(width: gap),
          BrusanIconCircle(
            icon: Icons.hub_outlined,
            onPressed: _openMoodinfiniteSheet,
            tooltip: strings.moodinfiniteBtn,
            size: btnSize,
            iconSize: iconSize,
            iconColor: ArenaColors.cobalt,
            borderColor: ArenaColors.cobalt.withValues(alpha: 0.45),
          ),
          if (!compact) ...[
            SizedBox(width: gap),
            BrusanIconCircle(
              icon: Icons.settings_outlined,
              onPressed: () => SettingsSheet.show(context, _ctrl),
              tooltip: strings.settingsTitle,
              size: btnSize,
              iconSize: iconSize,
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildControlStrip({
    required PaletteModel palette,
    required bool compact,
  }) {
    final strings = _ctrl.strings;
    final baseHex = ColorEngine.normalizeHex(palette.baseColor);
    final baseInk = ArenaColors.inkFor(baseHex);

    return Container(
      decoration: const BoxDecoration(
        color: ArenaColors.surface,
        border: Border(bottom: BorderSide(color: ArenaColors.hairline, width: 1)),
      ),
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 10 : 14,
        vertical: 10,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          // Row 1: Base swatch + Mode pill + Gold Generate CTA
          Row(
            children: [
              // Base color trigger (0px sharp swatch)
              Tooltip(
                message: '${strings.baseColorLabel}: $baseHex',
                child: Semantics(
                  button: true,
                  label: '${strings.baseColorLabel} $baseHex',
                  child: Material(
                    color: ArenaColors.fromHex(baseHex),
                    borderRadius: BorderRadius.zero,
                    child: InkWell(
                      onTap: () => _openTune(0, editingBase: true),
                      child: Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.zero,
                          border: Border.all(
                            color: ArenaColors.text.withValues(alpha: 0.35),
                            width: 1,
                          ),
                        ),
                        alignment: Alignment.center,
                        child: Icon(
                          Icons.colorize_rounded,
                          size: 16,
                          color: baseInk,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),

              // Harmony Mode selector pill
              Expanded(
                child: BrusanPillButton(
                  label: strings.modeLabel(palette.mode),
                  trailingIcon: Icons.keyboard_arrow_down_rounded,
                  variant: BrusanButtonVariant.secondary,
                  compact: true,
                  height: 40,
                  expand: true,
                  onPressed: () => ModePickerSheet.show(context, _ctrl),
                ),
              ),
              const SizedBox(width: 8),

              // Primary Gold Generate pill
              BrusanPillButton(
                label: strings.generateBtn,
                icon: Icons.auto_awesome_rounded,
                variant: BrusanButtonVariant.primary,
                compact: compact,
                height: 40,
                horizontalPadding: 14,
                onPressed: _ctrl.generateRandom,
              ),
            ],
          ),
          const SizedBox(height: 8),

          // Row 2: Quick toolbar (scrollable so narrow/scaled text never overflows)
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                BrusanPillButton(
                  label: '+ ${strings.isEs ? 'Color' : 'Add'}',
                  variant: BrusanButtonVariant.secondary,
                  compact: true,
                  height: 32,
                  onPressed: _ctrl.addSwatch,
                ),
                const SizedBox(width: 6),
                BrusanPillButton(
                  label: strings.isEs ? 'Invertir' : 'Reverse',
                  icon: Icons.swap_vert_rounded,
                  variant: BrusanButtonVariant.secondary,
                  compact: true,
                  height: 32,
                  onPressed: _ctrl.reverseSwatches,
                ),
                const SizedBox(width: 6),
                BrusanPillButton(
                  label: _ctrl.allLocked
                      ? (strings.isEs ? 'Soltar' : 'Unlock')
                      : (strings.isEs ? 'Fijar todo' : 'Lock all'),
                  icon: _ctrl.allLocked
                      ? Icons.lock_rounded
                      : Icons.lock_open_rounded,
                  variant: _ctrl.allLocked
                      ? BrusanButtonVariant.cobalt
                      : BrusanButtonVariant.secondary,
                  compact: true,
                  height: 32,
                  onPressed: _ctrl.toggleLockAll,
                ),
                const SizedBox(width: 6),
                _FormatSwitcherPill(controller: _ctrl),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildVerticalStage(
    PaletteModel palette,
    BoxConstraints constraints,
    bool compact,
  ) {
    final count = palette.colors.length;
    final available = constraints.maxHeight.isFinite && constraints.maxHeight > 0
        ? constraints.maxHeight
        : 480.0;
    final tileHeight =
        count > 0 ? (available / count).clamp(84.0, 220.0) : 96.0;

    return ReorderableListView.builder(
      buildDefaultDragHandles: false,
      padding: EdgeInsets.zero,
      itemCount: count,
      onReorderItem: _ctrl.reorderSwatch,
      proxyDecorator: (child, index, animation) {
        return Material(
          color: Colors.transparent,
          elevation: 8,
          shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.zero,
            side: BorderSide(color: ArenaColors.gold, width: 1.5),
          ),
          child: child,
        );
      },
      itemBuilder: (context, index) {
        final hex = palette.colors[index];
        final isLocked = index < palette.lockedColors.length &&
            palette.lockedColors[index] != null &&
            palette.lockedColors[index]!.isNotEmpty;
        final isBase = ColorEngine.isBaseSwatchIndex(palette, index);
        final isFocused = index == _ctrl.focusedIndex;

        return SizedBox(
          key: ValueKey('v_swatch_$index'),
          height: tileHeight,
          width: double.infinity,
          child: SwatchTile(
            index: index,
            hex: hex,
            format: _ctrl.displayFormat,
            isLocked: isLocked,
            isBase: isBase,
            isFocused: isFocused,
            canDelete: count > PaletteController.minSwatches,
            strings: _ctrl.strings,
            compact: compact,
            verticalMode: false,
            onTap: () => _copySwatchValue(index, hex),
            onLongPress: () => _openTune(index),
            onToggleLock: () => _ctrl.toggleLock(index),
            onTune: () => _openTune(index),
            onDelete: count > PaletteController.minSwatches
                ? () => _ctrl.removeSwatch(index)
                : null,
          ),
        );
      },
    );
  }

  Widget _buildHorizontalStage(
    PaletteModel palette,
    BoxConstraints constraints,
  ) {
    final count = palette.colors.length;
    final availableW = constraints.maxWidth.isFinite && constraints.maxWidth > 0
        ? constraints.maxWidth
        : 900.0;
    final colWidth =
        count > 0 ? (availableW / count).clamp(150.0, 420.0) : 180.0;

    return ReorderableListView.builder(
      scrollDirection: Axis.horizontal,
      buildDefaultDragHandles: false,
      padding: EdgeInsets.zero,
      itemCount: count,
      onReorderItem: _ctrl.reorderSwatch,
      proxyDecorator: (child, index, animation) {
        return Material(
          color: Colors.transparent,
          elevation: 8,
          shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.zero,
            side: BorderSide(color: ArenaColors.gold, width: 1.5),
          ),
          child: child,
        );
      },
      itemBuilder: (context, index) {
        final hex = palette.colors[index];
        final isLocked = index < palette.lockedColors.length &&
            palette.lockedColors[index] != null &&
            palette.lockedColors[index]!.isNotEmpty;
        final isBase = ColorEngine.isBaseSwatchIndex(palette, index);
        final isFocused = index == _ctrl.focusedIndex;

        return SizedBox(
          key: ValueKey('h_swatch_$index'),
          width: colWidth,
          height: double.infinity,
          child: SwatchTile(
            index: index,
            hex: hex,
            format: _ctrl.displayFormat,
            isLocked: isLocked,
            isBase: isBase,
            isFocused: isFocused,
            canDelete: count > PaletteController.minSwatches,
            strings: _ctrl.strings,
            verticalMode: true,
            onTap: () => _copySwatchValue(index, hex),
            onLongPress: () => _openTune(index),
            onToggleLock: () => _ctrl.toggleLock(index),
            onTune: () => _openTune(index),
            onDelete: count > PaletteController.minSwatches
                ? () => _ctrl.removeSwatch(index)
                : null,
          ),
        );
      },
    );
  }

  Widget _buildBottomInfoStrip(PaletteModel palette, bool compact) {
    final strings = _ctrl.strings;
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 10 : 14,
        vertical: 7,
      ),
      decoration: const BoxDecoration(
        color: ArenaColors.surface,
        border: Border(top: BorderSide(color: ArenaColors.hairline, width: 1)),
      ),
      child: Row(
        children: [
          BrusanBadge(
            label: '${palette.colors.length} / ${PaletteController.maxSwatches}',
            backgroundColor: ArenaColors.bg,
            foregroundColor: ArenaColors.gold,
            borderColor: ArenaColors.hairline,
            fontSize: 9.5,
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
          ),
          const SizedBox(width: 8),
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              color: ArenaColors.fromHex(palette.baseColor),
              border: Border.all(
                color: ArenaColors.text.withValues(alpha: 0.3),
                width: 0.5,
              ),
            ),
          ),
          const SizedBox(width: 5),
          Text(
            ColorEngine.normalizeHex(palette.baseColor),
            style: const TextStyle(
              fontFamily: ArenaTokens.fontBody,
              fontWeight: FontWeight.w600,
              fontSize: 10.5,
              color: ArenaColors.textDim,
              fontFeatures: [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              strings.t('studioHint'),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.right,
              style: const TextStyle(
                fontFamily: ArenaTokens.fontBody,
                fontSize: 10.5,
                color: ArenaColors.textMuted,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FormatSwitcherPill extends StatelessWidget {
  const _FormatSwitcherPill({required this.controller});

  final PaletteController controller;

  @override
  Widget build(BuildContext context) {
    final current = controller.displayFormat;
    return PopupMenuButton<ColorDisplayFormat>(
      tooltip: controller.strings.t('readoutLabel'),
      initialValue: current,
      onSelected: (format) => controller.setDisplayFormat(format),
      itemBuilder: (context) => ColorDisplayFormat.values
          .map(
            (fmt) => PopupMenuItem<ColorDisplayFormat>(
              value: fmt,
              child: Row(
                children: [
                  Container(
                    width: 6,
                    height: 6,
                    color: fmt == current
                        ? ArenaColors.gold
                        : Colors.transparent,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    fmt.wireValue.toUpperCase(),
                    style: TextStyle(
                      fontFamily: ArenaTokens.fontHeading,
                      fontWeight: FontWeight.w700,
                      fontSize: 12.5,
                      letterSpacing: 0.8,
                      color: fmt == current
                          ? ArenaColors.gold
                          : ArenaColors.text,
                    ),
                  ),
                ],
              ),
            ),
          )
          .toList(),
      child: Container(
        height: 32,
        padding: const EdgeInsets.symmetric(horizontal: 11),
        decoration: BoxDecoration(
          color: ArenaColors.surfaceAlt,
          borderRadius: ArenaTokens.pillRadius,
          border: Border.all(
            color: ArenaColors.gold.withValues(alpha: 0.55),
            width: 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              current.wireValue.toUpperCase(),
              style: const TextStyle(
                fontFamily: ArenaTokens.fontHeading,
                fontWeight: FontWeight.w800,
                fontSize: 11.5,
                letterSpacing: 0.6,
                color: ArenaColors.gold,
              ),
            ),
            const SizedBox(width: 3),
            const Icon(
              Icons.keyboard_arrow_down_rounded,
              size: 15,
              color: ArenaColors.gold,
            ),
          ],
        ),
      ),
    );
  }
}

class _MoodinfiniteQuickSheet extends StatelessWidget {
  const _MoodinfiniteQuickSheet({required this.controller});

  final PaletteController controller;

  Future<void> _copyNode(BuildContext context) async {
    final payload = MoodinfiniteBridge.buildMoodinfiniteClipboardPayload(
      controller.palette,
      as: 'node',
    );
    if (payload == null) return;
    await Clipboard.setData(ClipboardData(text: jsonEncode(payload)));
    controller.showToast(controller.strings.t('toastCopiedMiNode'));
    if (context.mounted) Navigator.of(context).pop();
  }

  Future<void> _copyBoxes(BuildContext context) async {
    final payload = MoodinfiniteBridge.buildMoodinfiniteClipboardPayload(
      controller.palette,
      as: 'swatches',
    );
    if (payload == null) return;
    await Clipboard.setData(ClipboardData(text: jsonEncode(payload)));
    controller.showToast(controller.strings.t('toastCopiedMiBoxes'));
    if (context.mounted) Navigator.of(context).pop();
  }

  Future<void> _openInMoodinfinite(BuildContext context) async {
    final url = MoodinfiniteBridge.buildMoodinfiniteImportUrl(
      controller.palette,
      as: 'node',
    );
    final uri = Uri.tryParse(url);
    if (uri != null) {
      try {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
        controller.showToast(controller.strings.t('toastSentUrl'));
      } catch (_) {
        await Clipboard.setData(ClipboardData(text: url));
        controller.showToast(controller.strings.t('toastCopiedCode'));
      }
    }
    if (context.mounted) Navigator.of(context).pop();
  }

  Future<void> _shareJson(BuildContext context) async {
    final payload = MoodinfiniteBridge.buildMoodtoneFilePayload(
      controller.palette,
    );
    if (payload == null) return;
    final jsonStr = const JsonEncoder.withIndent('  ').convert(payload);
    final slug = ColorEngine.slugifyName(controller.palette.name);
    final filename = '$slug.moodtone.json';
    try {
      final dir = await getTemporaryDirectory();
      final file = File('${dir.path}/$filename');
      await file.writeAsString(jsonStr, flush: true);
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(file.path, mimeType: 'application/json')],
          subject: controller.palette.name.isEmpty
              ? 'Moodtone Palette'
              : controller.palette.name,
        ),
      );
      controller.showToast(controller.strings.t('toastExported'));
    } catch (_) {
      await Clipboard.setData(ClipboardData(text: jsonStr));
      controller.showToast(controller.strings.t('toastCopiedCode'));
    }
    if (context.mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final strings = controller.strings;
    return SafeArea(
      top: false,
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
                margin: const EdgeInsets.only(top: 10, bottom: 12),
                color: ArenaColors.hairline,
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 12, 12),
              child: BrusanSectionHeader(
                eyebrow: strings.t('miSectionHeading'),
                title: 'brusan.ar/moodinfinite',
                accentColor: ArenaColors.cobalt,
                trailing: BrusanIconCircle(
                  icon: Icons.close_rounded,
                  onPressed: () => Navigator.of(context).pop(),
                  tooltip: strings.close,
                  size: 36,
                  iconSize: 18,
                ),
              ),
            ),
            const Divider(height: 1),
            Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                children: [
                  _QuickActionTile(
                    icon: Icons.dashboard_customize_outlined,
                    title: strings.t('miCopyNode'),
                    subtitle: strings.t('miCopyNodeDesc'),
                    accent: ArenaColors.gold,
                    onTap: () => _copyNode(context),
                  ),
                  const SizedBox(height: 8),
                  _QuickActionTile(
                    icon: Icons.view_week_outlined,
                    title: strings.t('miCopyBoxes'),
                    subtitle: strings.t('miCopyBoxesDesc'),
                    accent: ArenaColors.text,
                    onTap: () => _copyBoxes(context),
                  ),
                  const SizedBox(height: 8),
                  _QuickActionTile(
                    icon: Icons.open_in_new_rounded,
                    title: strings.t('miSendLive'),
                    subtitle: strings.t('miSendLiveDesc'),
                    accent: ArenaColors.cobalt,
                    onTap: () => _openInMoodinfinite(context),
                  ),
                  const SizedBox(height: 8),
                  _QuickActionTile(
                    icon: Icons.share_outlined,
                    title: strings.t('exportMoodtone'),
                    subtitle: strings.t('exportMoodtoneSub'),
                    accent: ArenaColors.textDim,
                    onTap: () => _shareJson(context),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _QuickActionTile extends StatelessWidget {
  const _QuickActionTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.accent,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final Color accent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: ArenaColors.bg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.zero,
        side: BorderSide(color: ArenaColors.hairline, width: 1),
      ),
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: ArenaColors.surfaceAlt,
                  borderRadius: BorderRadius.zero,
                  border: Border.all(
                    color: accent.withValues(alpha: 0.45),
                    width: 1,
                  ),
                ),
                child: Icon(icon, size: 18, color: accent),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontFamily: ArenaTokens.fontHeading,
                        fontWeight: FontWeight.w700,
                        fontSize: 13.5,
                        color: ArenaColors.text,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontFamily: ArenaTokens.fontBody,
                        fontSize: 11.5,
                        color: ArenaColors.textDim,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.chevron_right_rounded,
                size: 18,
                color: ArenaColors.textMuted,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
