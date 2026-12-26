import 'package:material_ui/material_ui.dart';

import '../core/color_engine.dart';
import '../core/models.dart';
import '../state/palette_controller.dart';
import '../theme/arena_silicio_theme.dart';
import 'brusan_components.dart';

/// Sharp 0px bottom sheet listing all 9 harmony modes with live 5-swatch previews.
class ModePickerSheet extends StatelessWidget {
  const ModePickerSheet({super.key, required this.controller});

  final PaletteController controller;

  static Future<void> show(
    BuildContext context,
    PaletteController controller,
  ) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: ArenaColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.zero,
        side: BorderSide(color: ArenaColors.hairline, width: 1),
      ),
      builder: (_) => ModePickerSheet(controller: controller),
    );
  }

  @override
  Widget build(BuildContext context) {
    final strings = controller.strings;
    final currentMode = controller.palette.mode;
    final baseHex = controller.palette.baseColor;
    final maxHeight = MediaQuery.sizeOf(context).height * 0.82;

    return SafeArea(
      top: false,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: maxHeight),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Crisp 0px handle bar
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
                eyebrow: strings.t('modeLabel'),
                title: strings.isEs
                    ? 'Elegí un modo armónico'
                    : 'Choose a harmony mode',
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
            Flexible(
              child: ListView.separated(
                shrinkWrap: true,
                padding: const EdgeInsets.all(14),
                itemCount: HarmonyMode.values.length,
                separatorBuilder: (_, _) => const SizedBox(height: 8),
                itemBuilder: (context, idx) {
                  final mode = HarmonyMode.values[idx];
                  final selected = mode == currentMode;
                  final preview = ColorEngine.generatePalette(
                    baseHex,
                    mode,
                    const [],
                  );

                  return Material(
                    color: selected ? ArenaColors.surfaceAlt : ArenaColors.bg,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.zero,
                      side: BorderSide(
                        color: selected
                            ? ArenaColors.gold
                            : ArenaColors.hairline,
                        width: selected ? 1.5 : 1,
                      ),
                    ),
                    child: InkWell(
                      onTap: () {
                        controller.setMode(mode);
                        Navigator.of(context).pop();
                      },
                      borderRadius: BorderRadius.zero,
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Row(
                          children: [
                            // Mini 5-swatch preview strip (0px edges)
                            SizedBox(
                              width: 90,
                              height: 34,
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: preview
                                    .take(5)
                                    .map(
                                      (hex) => Expanded(
                                        child: Container(
                                          color: ArenaColors.fromHex(hex),
                                        ),
                                      ),
                                    )
                                    .toList(),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    strings.modeLabel(mode),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontFamily: ArenaTokens.fontHeading,
                                      fontWeight: FontWeight.w800,
                                      fontSize: 14,
                                      color: selected
                                          ? ArenaColors.gold
                                          : ArenaColors.text,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    strings.modeDesc(mode),
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontFamily: ArenaTokens.fontBody,
                                      fontSize: 11.5,
                                      height: 1.3,
                                      color: ArenaColors.textDim,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 10),
                            Container(
                              width: 10,
                              height: 10,
                              decoration: BoxDecoration(
                                color: selected
                                    ? ArenaColors.gold
                                    : Colors.transparent,
                                borderRadius: BorderRadius.zero,
                                border: Border.all(
                                  color: selected
                                      ? ArenaColors.gold
                                      : ArenaColors.hairline,
                                  width: 1,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
