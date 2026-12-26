import 'dart:async';

import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

import '../state/palette_controller.dart';
import '../theme/arena_silicio_theme.dart';

/// Visual variant for [BrusanPillButton].
enum BrusanButtonVariant { primary, secondary, cobalt, ghost, danger }

/// Strict 9999px pill action button following BRUSAN Arena & Silicio v1.2.
class BrusanPillButton extends StatelessWidget {
  const BrusanPillButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.trailingIcon,
    this.variant = BrusanButtonVariant.primary,
    this.height = 40,
    this.horizontalPadding = 16,
    this.compact = false,
    this.expand = false,
    this.semanticLabel,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final IconData? trailingIcon;
  final BrusanButtonVariant variant;
  final double height;
  final double horizontalPadding;
  final bool compact;
  final bool expand;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;

    Color bg;
    Color fg;
    BorderSide side;

    switch (variant) {
      case BrusanButtonVariant.primary:
        bg = enabled ? ArenaColors.gold : ArenaColors.surfaceAlt;
        fg = enabled ? ArenaColors.bg : ArenaColors.textMuted;
        side = BorderSide(
          color: enabled ? ArenaColors.gold : ArenaColors.hairline,
          width: 1,
        );
      case BrusanButtonVariant.secondary:
        bg = ArenaColors.surfaceAlt;
        fg = enabled ? ArenaColors.text : ArenaColors.textMuted;
        side = const BorderSide(color: ArenaColors.hairline, width: 1);
      case BrusanButtonVariant.cobalt:
        bg = enabled ? ArenaColors.cobalt : ArenaColors.surfaceAlt;
        fg = enabled ? ArenaColors.text : ArenaColors.textMuted;
        side = BorderSide(
          color: enabled ? ArenaColors.cobalt : ArenaColors.hairline,
          width: 1,
        );
      case BrusanButtonVariant.ghost:
        bg = Colors.transparent;
        fg = enabled ? ArenaColors.text : ArenaColors.textMuted;
        side = const BorderSide(color: Colors.transparent, width: 1);
      case BrusanButtonVariant.danger:
        bg = Colors.transparent;
        fg = enabled ? ArenaColors.error : ArenaColors.textMuted;
        side = BorderSide(
          color: enabled
              ? ArenaColors.error.withValues(alpha: 0.55)
              : ArenaColors.hairline,
          width: 1,
        );
    }

    final fontSize = compact ? 12.0 : 13.0;
    final iconSize = compact ? 15.0 : 17.0;

    final content = Row(
      mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (icon != null) ...[
          Icon(icon, size: iconSize, color: fg),
          SizedBox(width: compact ? 5 : 7),
        ],
        Flexible(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontFamily: ArenaTokens.fontHeading,
              fontWeight: variant == BrusanButtonVariant.primary
                  ? FontWeight.w800
                  : FontWeight.w700,
              fontSize: fontSize,
              letterSpacing: compact ? 0.3 : 0.45,
              color: fg,
            ),
          ),
        ),
        if (trailingIcon != null) ...[
          SizedBox(width: compact ? 3 : 5),
          Icon(trailingIcon, size: iconSize, color: fg),
        ],
      ],
    );

    final button = Material(
      color: bg,
      shape: StadiumBorder(side: side),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onPressed,
        customBorder: const StadiumBorder(),
        splashColor: fg.withValues(alpha: 0.16),
        highlightColor: fg.withValues(alpha: 0.08),
        child: Container(
          height: height,
          constraints: BoxConstraints(minHeight: height),
          padding: EdgeInsets.symmetric(
            horizontal: compact ? 12 : horizontalPadding,
          ),
          alignment: Alignment.center,
          child: content,
        ),
      ),
    );

    final wrapped = expand ? SizedBox(width: double.infinity, child: button) : button;
    if (semanticLabel == null) return wrapped;
    return Semantics(
      button: true,
      enabled: enabled,
      label: semanticLabel,
      child: wrapped,
    );
  }
}

/// Crisp circular icon button (40×40 default touch target) with hairline border.
class BrusanIconCircle extends StatelessWidget {
  const BrusanIconCircle({
    super.key,
    required this.icon,
    required this.onPressed,
    this.tooltip,
    this.semanticLabel,
    this.size = 40,
    this.iconSize = 19,
    this.backgroundColor,
    this.borderColor,
    this.iconColor,
    this.active = false,
  });

  final IconData icon;
  final VoidCallback? onPressed;
  final String? tooltip;
  final String? semanticLabel;
  final double size;
  final double iconSize;
  final Color? backgroundColor;
  final Color? borderColor;
  final Color? iconColor;
  final bool active;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    final bg = backgroundColor ??
        (active ? ArenaColors.gold : ArenaColors.surfaceAlt);
    final fg = iconColor ??
        (active
            ? ArenaColors.bg
            : enabled
                ? ArenaColors.text
                : ArenaColors.textMuted);
    final border = borderColor ??
        (active ? ArenaColors.gold : ArenaColors.hairline);

    Widget circle = Material(
      color: bg,
      shape: CircleBorder(side: BorderSide(color: border, width: 1)),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onPressed,
        customBorder: const CircleBorder(),
        splashColor: fg.withValues(alpha: 0.16),
        highlightColor: fg.withValues(alpha: 0.08),
        child: SizedBox(
          width: size,
          height: size,
          child: Icon(icon, size: iconSize, color: fg),
        ),
      ),
    );

    if (tooltip != null && tooltip!.isNotEmpty) {
      circle = Tooltip(message: tooltip!, child: circle);
    }
    if (semanticLabel != null && semanticLabel!.isNotEmpty) {
      circle = Semantics(
        button: true,
        enabled: enabled,
        label: semanticLabel,
        child: circle,
      );
    }
    return circle;
  }
}

/// Architectural 0px bordered surface container.
class BrusanPanel extends StatelessWidget {
  const BrusanPanel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(14),
    this.backgroundColor = ArenaColors.surface,
    this.borderColor = ArenaColors.hairline,
    this.borderWidth = 1,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color backgroundColor;
  final Color borderColor;
  final double borderWidth;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.zero,
        border: Border.all(color: borderColor, width: borderWidth),
      ),
      child: child,
    );
  }
}

/// Editorial section heading with crisp 8×8 gold square marker and tracked eyebrow.
class BrusanSectionHeader extends StatelessWidget {
  const BrusanSectionHeader({
    super.key,
    required this.eyebrow,
    this.title,
    this.trailing,
    this.accentColor = ArenaColors.gold,
  });

  final String eyebrow;
  final String? title;
  final Widget? trailing;
  final Color accentColor;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 8,
                    height: 8,
                    color: accentColor,
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      eyebrow.toUpperCase(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontFamily: ArenaTokens.fontBody,
                        fontWeight: FontWeight.w700,
                        fontSize: 10.5,
                        letterSpacing: 1.8,
                        color: ArenaColors.textDim,
                      ),
                    ),
                  ),
                ],
              ),
              if (title != null && title!.isNotEmpty) ...[
                const SizedBox(height: 5),
                Text(
                  title!,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontFamily: ArenaTokens.fontHeading,
                    fontWeight: FontWeight.w800,
                    fontSize: 19,
                    height: 1.15,
                    color: ArenaColors.text,
                  ),
                ),
              ],
            ],
          ),
        ),
        if (trailing != null) ...[
          const SizedBox(width: 12),
          trailing!,
        ],
      ],
    );
  }
}

/// Crisp 0px architectural tag/badge (`★ BASE`, `LOCKED`, `5 / 12`, etc.).
class BrusanBadge extends StatelessWidget {
  const BrusanBadge({
    super.key,
    required this.label,
    this.backgroundColor = ArenaColors.surfaceAlt,
    this.foregroundColor = ArenaColors.text,
    this.borderColor,
    this.fontSize = 9.5,
    this.padding = const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
  });

  final String label;
  final Color backgroundColor;
  final Color foregroundColor;
  final Color? borderColor;
  final double fontSize;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.zero,
        border: Border.all(
          color: borderColor ?? foregroundColor.withValues(alpha: 0.25),
          width: 1,
        ),
      ),
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontFamily: ArenaTokens.fontHeading,
          fontWeight: FontWeight.w800,
          fontSize: fontSize,
          letterSpacing: 1.0,
          color: foregroundColor,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
    );
  }
}

/// Renders the bundled Moodtone isotipo SVG tinted to [color].
class BrusanIsotipo extends StatelessWidget {
  const BrusanIsotipo({
    super.key,
    this.size = 24,
    this.color = ArenaColors.gold,
  });

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return SvgPicture.asset(
      'assets/branding/moodtone_isotipo.svg',
      width: size,
      height: size,
      theme: SvgTheme(currentColor: color),
      semanticsLabel: 'Moodtone',
    );
  }
}

/// Floating bottom toast reacting cleanly to [PaletteController.toastNonce].
class BrusanToastOverlay extends StatefulWidget {
  const BrusanToastOverlay({
    super.key,
    required this.controller,
    this.bottomOffset = 76,
    this.duration = const Duration(milliseconds: 2400),
  });

  final PaletteController controller;
  final double bottomOffset;
  final Duration duration;

  @override
  State<BrusanToastOverlay> createState() => _BrusanToastOverlayState();
}

class _BrusanToastOverlayState extends State<BrusanToastOverlay> {
  Timer? _timer;
  int _lastNonce = 0;
  bool _visible = false;
  String _message = '';

  @override
  void initState() {
    super.initState();
    _lastNonce = widget.controller.toastNonce;
    widget.controller.addListener(_onControllerChanged);
  }

  @override
  void didUpdateWidget(covariant BrusanToastOverlay oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_onControllerChanged);
      _lastNonce = widget.controller.toastNonce;
      widget.controller.addListener(_onControllerChanged);
    }
  }

  void _onControllerChanged() {
    final nonce = widget.controller.toastNonce;
    final msg = widget.controller.toastMessage;
    if (nonce != _lastNonce && msg != null && msg.isNotEmpty) {
      _lastNonce = nonce;
      _timer?.cancel();
      if (mounted) {
        setState(() {
          _message = msg;
          _visible = true;
        });
      }
      _timer = Timer(widget.duration, _dismiss);
    } else if (msg == null && _visible) {
      _dismiss();
    }
  }

  void _dismiss() {
    _timer?.cancel();
    if (!mounted || !_visible) return;
    setState(() => _visible = false);
    widget.controller.clearToast();
  }

  @override
  void dispose() {
    _timer?.cancel();
    widget.controller.removeListener(_onControllerChanged);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Positioned(
      left: 16,
      right: 16,
      bottom: widget.bottomOffset + MediaQuery.paddingOf(context).bottom,
      child: IgnorePointer(
        ignoring: !_visible,
        child: Center(
          child: AnimatedOpacity(
            opacity: _visible ? 1 : 0,
            duration: const Duration(milliseconds: 180),
            curve: Curves.easeOut,
            child: AnimatedSlide(
              offset: _visible ? Offset.zero : const Offset(0, 0.25),
              duration: const Duration(milliseconds: 200),
              curve: Curves.easeOutCubic,
              child: GestureDetector(
                onTap: _dismiss,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 460),
                  child: Container(
                    decoration: BoxDecoration(
                      color: ArenaColors.surface,
                      borderRadius: BorderRadius.zero,
                      border: Border.all(color: ArenaColors.hairline, width: 1),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.45),
                          blurRadius: 16,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: IntrinsicHeight(
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Container(width: 3, color: ArenaColors.gold),
                          Flexible(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 11,
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Container(
                                    width: 6,
                                    height: 6,
                                    color: ArenaColors.gold,
                                  ),
                                  const SizedBox(width: 10),
                                  Flexible(
                                    child: Text(
                                      _message,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontFamily: ArenaTokens.fontBody,
                                        fontWeight: FontWeight.w600,
                                        fontSize: 12.5,
                                        color: ArenaColors.text,
                                      ),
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
              ),
            ),
          ),
        ),
      ),
    );
  }
}
