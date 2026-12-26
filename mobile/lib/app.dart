import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'platform/native_bridge.dart';
import 'screens/camera_screen.dart';
import 'screens/export_screen.dart';
import 'screens/inspect_screen.dart';
import 'screens/library_screen.dart';
import 'screens/studio_screen.dart';
import 'state/palette_controller.dart';
import 'theme/arena_silicio_theme.dart';
import 'widgets/brusan_components.dart';

/// Root Moodtone Flutter application with adaptive phone / foldable / tablet shell
/// and native intent wiring.
class MoodtoneApp extends StatefulWidget {
  const MoodtoneApp({
    super.key,
    this.controller,
    this.demoMode = false,
  });

  final PaletteController? controller;
  final bool demoMode;

  @override
  State<MoodtoneApp> createState() => _MoodtoneAppState();
}

class _MoodtoneAppState extends State<MoodtoneApp> {
  PaletteController? _ownedController;
  StreamSubscription<NativeIncomingEvent>? _intentSub;

  PaletteController get _ctrl => widget.controller ?? _ownedController!;

  @override
  void initState() {
    super.initState();
    if (widget.controller == null) {
      final owned = PaletteController();
      _ownedController = owned;
      unawaited(
        owned.init(
          deviceLocale: WidgetsBinding.instance.platformDispatcher.locale,
        ),
      );
    }
    if (!widget.demoMode) {
      _wireNativeIntents();
    }
  }

  void _wireNativeIntents() {
    unawaited(() async {
      try {
        final initial = await NativeBridge.instance.getInitialIntent();
        if (initial != null && mounted) {
          _handleIncomingEvent(initial);
        }
      } catch (_) {
        // Safe no-op in widget tests or non-Android runtimes.
      }
    }());

    try {
      _intentSub = NativeBridge.instance.incomingEvents.listen(
        (event) {
          if (mounted) _handleIncomingEvent(event);
        },
        onError: (Object _) {
          // Swallow platform channel errors gracefully.
        },
      );
    } catch (_) {
      // Safe no-op when EventChannel is absent.
    }
  }

  void _handleIncomingEvent(NativeIncomingEvent event) {
    switch (event.type) {
      case 'sharedImage':
        _ctrl.setPendingSharedImage(event.value);
        _ctrl.setActiveTab(1);
      case 'sharedText':
        final ok = _ctrl.importFromText(event.value);
        if (ok) _ctrl.setActiveTab(0);
      case 'deepLink':
        final uri = Uri.tryParse(event.value);
        if (uri != null) {
          final ok = _ctrl.importFromUri(uri);
          if (ok) _ctrl.setActiveTab(0);
        }
    }
  }

  @override
  void dispose() {
    _intentSub?.cancel();
    _ownedController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: ArenaTokens.overlayStyle,
      child: MaterialApp(
        title: 'Moodtone',
        debugShowCheckedModeBanner: false,
        theme: ArenaSilicioTheme.dark(),
        darkTheme: ArenaSilicioTheme.dark(),
        themeMode: ThemeMode.dark,
        home: _MoodtoneShell(
          controller: _ctrl,
          demoMode: widget.demoMode,
        ),
      ),
    );
  }
}

class _MoodtoneShell extends StatelessWidget {
  const _MoodtoneShell({
    required this.controller,
    required this.demoMode,
  });

  final PaletteController controller;
  final bool demoMode;

  Widget _buildTabContent(int index) {
    switch (index) {
      case 0:
        return StudioScreen(controller: controller);
      case 1:
        return CameraScreen(
          controller: controller,
          demoMode: demoMode,
        );
      case 2:
        return InspectScreen(controller: controller);
      case 3:
        return LibraryScreen(controller: controller);
      case 4:
        return ExportScreen(controller: controller);
      default:
        return StudioScreen(controller: controller);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final strings = controller.strings;
        final activeTab = controller.activeTabIndex.clamp(0, 4);

        final destinations = <_NavItem>[
          _NavItem(
            label: strings.navStudio,
            icon: Icons.palette_outlined,
            activeIcon: Icons.palette_rounded,
          ),
          _NavItem(
            label: strings.navCapture,
            icon: Icons.camera_alt_outlined,
            activeIcon: Icons.camera_alt_rounded,
          ),
          _NavItem(
            label: strings.navInspect,
            icon: Icons.contrast_outlined,
            activeIcon: Icons.contrast_rounded,
          ),
          _NavItem(
            label: strings.navLibrary,
            icon: Icons.grid_view_outlined,
            activeIcon: Icons.grid_view_rounded,
          ),
          _NavItem(
            label: strings.navExport,
            icon: Icons.ios_share_outlined,
            activeIcon: Icons.file_upload_rounded,
          ),
        ];

        return LayoutBuilder(
          builder: (context, constraints) {
            final isWide = constraints.maxWidth >= 720;

            return Scaffold(
              backgroundColor: ArenaColors.bg,
              body: Stack(
                children: [
                  if (isWide)
                    Row(
                      children: [
                        _ArenaNavRail(
                          destinations: destinations,
                          selectedIndex: activeTab,
                          onSelect: controller.setActiveTab,
                        ),
                        const VerticalDivider(width: 1),
                        Expanded(
                          child: activeTab == 0
                              ? StudioScreen(controller: controller)
                              : Row(
                                  children: [
                                    Expanded(
                                      flex: 44,
                                      child: StudioScreen(
                                        controller: controller,
                                        isCompactPane: true,
                                      ),
                                    ),
                                    const VerticalDivider(width: 1),
                                    Expanded(
                                      flex: 56,
                                      child: _buildTabContent(activeTab),
                                    ),
                                  ],
                                ),
                        ),
                      ],
                    )
                  else
                    Column(
                      children: [
                        Expanded(child: _buildTabContent(activeTab)),
                        _ArenaBottomBar(
                          destinations: destinations,
                          selectedIndex: activeTab,
                          onSelect: controller.setActiveTab,
                        ),
                      ],
                    ),
                  BrusanToastOverlay(
                    controller: controller,
                    bottomOffset: isWide ? 24 : 74,
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}

class _NavItem {
  const _NavItem({
    required this.label,
    required this.icon,
    required this.activeIcon,
  });

  final String label;
  final IconData icon;
  final IconData activeIcon;
}

class _ArenaBottomBar extends StatelessWidget {
  const _ArenaBottomBar({
    required this.destinations,
    required this.selectedIndex,
    required this.onSelect,
  });

  final List<_NavItem> destinations;
  final int selectedIndex;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: ArenaColors.surface,
        border: Border(top: BorderSide(color: ArenaColors.hairline, width: 1)),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 60,
          child: Row(
            children: List.generate(destinations.length, (i) {
              final item = destinations[i];
              final selected = i == selectedIndex;
              final color = selected ? ArenaColors.gold : ArenaColors.textDim;

              return Expanded(
                child: Semantics(
                  selected: selected,
                  button: true,
                  label: item.label,
                  child: InkWell(
                    onTap: () => onSelect(i),
                    splashColor: ArenaColors.gold.withValues(alpha: 0.14),
                    highlightColor: ArenaColors.gold.withValues(alpha: 0.08),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        if (selected)
                          const Positioned(
                            top: 0,
                            left: 14,
                            right: 14,
                            child: SizedBox(
                              height: 2,
                              child: ColoredBox(color: ArenaColors.gold),
                            ),
                          ),
                        Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              selected ? item.activeIcon : item.icon,
                              size: 21,
                              color: color,
                            ),
                            const SizedBox(height: 3),
                            Text(
                              item.label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontFamily: selected
                                    ? ArenaTokens.fontHeading
                                    : ArenaTokens.fontBody,
                                fontWeight: selected
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                                fontSize: 10,
                                letterSpacing: selected ? 0.3 : 0.1,
                                color: color,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }),
          ),
        ),
      ),
    );
  }
}

class _ArenaNavRail extends StatelessWidget {
  const _ArenaNavRail({
    required this.destinations,
    required this.selectedIndex,
    required this.onSelect,
  });

  final List<_NavItem> destinations;
  final int selectedIndex;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: ArenaColors.surface,
      child: SafeArea(
        right: false,
        child: NavigationRail(
          selectedIndex: selectedIndex,
          onDestinationSelected: onSelect,
          labelType: NavigationRailLabelType.all,
          minWidth: 74,
          leading: const Padding(
            padding: EdgeInsets.symmetric(vertical: 14),
            child: BrusanIsotipo(size: 26, color: ArenaColors.gold),
          ),
          destinations: destinations
              .map(
                (item) => NavigationRailDestination(
                  icon: Icon(item.icon),
                  selectedIcon: Icon(item.activeIcon),
                  label: Text(
                    item.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              )
              .toList(),
        ),
      ),
    );
  }
}
