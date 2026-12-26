import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/models.dart';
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

const String _fontDisplay = 'Outfit';
const String _fontBody = 'PlusJakartaSans';

/// Crisp `0px` Arena & Silicio modal settings sheet.
class SettingsSheet extends StatelessWidget {
  const SettingsSheet({super.key, required this.controller});

  final PaletteController controller;

  static Future<void> show(
    BuildContext context,
    PaletteController controller,
  ) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withValues(alpha: 0.72),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero),
      builder: (_) => SettingsSheet(controller: controller),
    );
  }

  Future<void> _openUrl(String url, PaletteController ctrl) async {
    try {
      final launched = await launchUrl(
        Uri.parse(url),
        mode: LaunchMode.externalApplication,
      );
      if (!launched) {
        ctrl.showToast(ctrl.strings.t('toastExportError'));
      }
    } catch (_) {
      ctrl.showToast(ctrl.strings.t('toastExportError'));
    }
  }

  @override
  Widget build(BuildContext context) {
    final maxHeight = MediaQuery.sizeOf(context).height * 0.88;
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final s = controller.strings;
        final isAndroid = NativeBridge.instance.isAndroid;
        final deviceLocale = Localizations.maybeLocaleOf(context);

        return ConstrainedBox(
          constraints: BoxConstraints(maxHeight: maxHeight),
          child: Container(
            decoration: const BoxDecoration(
              color: _asBg,
              border: Border(
                top: BorderSide(color: _asGold, width: 2),
                left: BorderSide(color: _asBorder),
                right: BorderSide(color: _asBorder),
              ),
            ),
            child: SafeArea(
              top: false,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Top handle + header bar
                  const SizedBox(height: 10),
                  Center(
                    child: Container(
                      width: 36,
                      height: 3,
                      color: _asBorder,
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(18, 12, 10, 12),
                    child: Row(
                      children: [
                        SizedBox(
                          width: 22,
                          height: 22,
                          child: SvgPicture.asset(
                            'assets/branding/moodtone_isotipo.svg',
                            width: 22,
                            height: 22,
                            placeholderBuilder: (_) => Container(
                              width: 12,
                              height: 12,
                              color: _asGold,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            s.settingsTitle,
                            style: const TextStyle(
                              fontFamily: _fontDisplay,
                              fontSize: 22,
                              fontWeight: FontWeight.w900,
                              letterSpacing: -0.4,
                              color: _asInk,
                            ),
                          ),
                        ),
                        IconButton(
                          tooltip: s.close,
                          onPressed: () => Navigator.of(context).pop(),
                          icon: const Icon(
                            Icons.close_rounded,
                            size: 22,
                            color: _asInkMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Divider(height: 1, color: _asBorder),

                  // Scrollable settings body
                  Flexible(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(18, 16, 18, 22),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // Language selector: AUTO / ES / EN
                          _SectionLabel(label: s.t('settingsLanguage')),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              for (final entry in const [
                                ('auto', 'AUTO'),
                                ('es', 'ES'),
                                ('en', 'EN'),
                              ])
                                _OptionPill(
                                  label: entry.$2,
                                  selected: controller.langPref == entry.$1,
                                  onTap: () {
                                    controller.setLangPref(
                                      entry.$1,
                                      deviceLocale: deviceLocale,
                                    );
                                    NativeBridge.instance.hapticLight();
                                  },
                                ),
                            ],
                          ),
                          const SizedBox(height: 20),

                          // Default format: HEX / OKLCH / HSL / RGB / CMYK
                          _SectionLabel(label: s.t('settingsFormat')),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              for (final format in ColorDisplayFormat.values)
                                _OptionPill(
                                  label: format.wireValue.toUpperCase(),
                                  selected: controller.displayFormat == format,
                                  onTap: () {
                                    controller.setDisplayFormat(format);
                                    NativeBridge.instance.hapticLight();
                                  },
                                ),
                            ],
                          ),
                          const SizedBox(height: 20),

                          // Haptics toggle
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 10,
                            ),
                            decoration: BoxDecoration(
                              color: _asSurface,
                              border: Border.all(color: _asBorder),
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        s.t('settingsHaptics'),
                                        style: const TextStyle(
                                          fontFamily: _fontBody,
                                          fontSize: 13.5,
                                          fontWeight: FontWeight.w700,
                                          color: _asInk,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        s.t('settingsHapticsDesc'),
                                        style: const TextStyle(
                                          fontFamily: _fontBody,
                                          fontSize: 11,
                                          color: _asInkMuted,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Switch(
                                  value: controller.hapticsEnabled,
                                  activeThumbColor: _asBg,
                                  activeTrackColor: _asGold,
                                  inactiveThumbColor: _asInkMuted,
                                  inactiveTrackColor: _asBg,
                                  onChanged: (value) {
                                    controller.setHapticsEnabled(value);
                                    if (value) {
                                      NativeBridge.instance.hapticLight();
                                    }
                                  },
                                ),
                              ],
                            ),
                          ),

                          // Android native home widget (only when Android)
                          if (isAndroid) ...[
                            const SizedBox(height: 18),
                            _SectionLabel(
                              label: s.isEs
                                  ? 'WIDGET NATIVO DE ANDROID'
                                  : 'ANDROID HOME WIDGET',
                            ),
                            const SizedBox(height: 8),
                            GestureDetector(
                              onTap: () => controller.pinToAndroidWidget(),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 12,
                                ),
                                decoration: BoxDecoration(
                                  color: _asSurfaceAlt,
                                  borderRadius: BorderRadius.circular(9999),
                                  border: Border.all(color: _asCobalt),
                                ),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    const Icon(
                                      Icons.push_pin_outlined,
                                      size: 16,
                                      color: _asCobaltText,
                                    ),
                                    const SizedBox(width: 8),
                                    Flexible(
                                      child: Text(
                                        s.isEs
                                            ? 'Anclar paleta al escritorio'
                                            : 'Pin palette to home screen',
                                        style: const TextStyle(
                                          fontFamily: _fontBody,
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w700,
                                          color: _asCobaltText,
                                        ),
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],

                          const SizedBox(height: 20),

                          // Privacy & Support
                          _SectionLabel(
                            label: s.isEs
                                ? 'PRIVACIDAD & SOPORTE'
                                : 'PRIVACY & SUPPORT',
                          ),
                          const SizedBox(height: 8),
                          Container(
                            decoration: BoxDecoration(
                              color: _asSurface,
                              border: Border.all(color: _asBorder),
                            ),
                            child: Column(
                              children: [
                                _LinkRow(
                                  icon: Icons.privacy_tip_outlined,
                                  title: s.isEs
                                      ? 'Política de Privacidad'
                                      : 'Privacy Policy',
                                  subtitle: 'brusan.ar/moodtone/privacy/',
                                  onTap: () => _openUrl(
                                    'https://brusan.ar/moodtone/privacy/',
                                    controller,
                                  ),
                                ),
                                const Divider(height: 1, color: _asBorder),
                                _LinkRow(
                                  icon: Icons.mail_outline_rounded,
                                  title: s.isEs
                                      ? 'Soporte: info.brusan@gmail.com'
                                      : 'Support: info.brusan@gmail.com',
                                  subtitle: 'mailto:info.brusan@gmail.com',
                                  onTap: () => _openUrl(
                                    'mailto:info.brusan@gmail.com',
                                    controller,
                                  ),
                                ),
                                const Divider(height: 1, color: _asBorder),
                                _LinkRow(
                                  icon: Icons.language_rounded,
                                  title: s.isEs
                                      ? 'Abrir Web Studio'
                                      : 'Open Web Studio',
                                  subtitle: 'brusan.ar/moodtone/',
                                  onTap: () => _openUrl(
                                    'https://brusan.ar/moodtone/',
                                    controller,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 20),

                          // Footer
                          Container(
                            padding: const EdgeInsets.only(top: 14),
                            decoration: const BoxDecoration(
                              border: Border(top: BorderSide(color: _asBorder)),
                            ),
                            child: Text(
                              s.isEs
                                  ? 'Moodtone · v1.0.0 · ar.brusan.moodtone · 100% gratis, sin anuncios ni tracking'
                                  : 'Moodtone · v1.0.0 · ar.brusan.moodtone · 100% free, no ads or tracking',
                              style: const TextStyle(
                                fontFamily: _fontBody,
                                fontSize: 11,
                                height: 1.45,
                                color: _asInkMuted,
                              ),
                              textAlign: TextAlign.center,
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
        );
      },
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Text(
      label.toUpperCase(),
      style: const TextStyle(
        fontFamily: _fontBody,
        fontSize: 10.5,
        fontWeight: FontWeight.w700,
        letterSpacing: 1.4,
        color: _asInkMuted,
      ),
    );
  }
}

class _OptionPill extends StatelessWidget {
  const _OptionPill({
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
        padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 8),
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

class _LinkRow extends StatelessWidget {
  const _LinkRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: [
            Icon(icon, size: 17, color: _asGold),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontFamily: _fontBody,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: _asInk,
                    ),
                  ),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontFamily: _fontBody,
                      fontSize: 10.5,
                      color: _asInkMuted,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.open_in_new_rounded,
              size: 14,
              color: _asInkMuted,
            ),
          ],
        ),
      ),
    );
  }
}
