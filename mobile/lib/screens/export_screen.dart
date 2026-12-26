import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/color_engine.dart';
import '../core/exporters.dart';
import '../core/models.dart';
import '../core/moodinfinite_bridge.dart';
import '../l10n/app_strings.dart';
import '../platform/native_bridge.dart';
import '../state/palette_controller.dart';

// Local Arena & Silicio v1.2 tokens
const Color _asBg = Color(0xFF121110);
const Color _asSurface = Color(0xFF1E1B17);
const Color _asSurfaceAlt = Color(0xFF24201B);
const Color _asCodeBg = Color(0xFF0D0C0B);
const Color _asBorder = Color(0xFF2E2A24);
const Color _asInk = Color(0xFFF4F1EA);
const Color _asInkMuted = Color(0xFFB5AEA1);
const Color _asGold = Color(0xFFD4A359);
const Color _asCobalt = Color(0xFF2589BD);
const Color _asCobaltText = Color(0xFF6BBCE6);

const String _fontDisplay = 'Outfit';
const String _fontBody = 'PlusJakartaSans';

enum _CodeTab { css, tailwind, w3c, scss, dart }

/// Export screen with Moodinfinite Bridge, native PNG/SVG/ASE share sheets,
/// multi-format code tokens, and Android Home Screen widget pin action.
class ExportScreen extends StatefulWidget {
  const ExportScreen({super.key, required this.controller});

  final PaletteController controller;

  @override
  State<ExportScreen> createState() => _ExportScreenState();
}

class _ExportScreenState extends State<ExportScreen> {
  _CodeTab _codeTab = _CodeTab.css;
  String? _busyKey;

  static Color _hexToColor(String hex) {
    final rgb = ColorEngine.parseHexColor(hex);
    if (rgb == null) return _asGold;
    return Color.fromARGB(255, rgb[0], rgb[1], rgb[2]);
  }

  Rect? _shareOrigin(BuildContext ctx) {
    final box = ctx.findRenderObject() as RenderBox?;
    if (box == null || !box.hasSize) return null;
    return box.localToGlobal(Offset.zero) & box.size;
  }

  Future<File> _writeTempFile(String filename, List<int> bytes) async {
    final dir = await getTemporaryDirectory();
    final file = File('${dir.path}/$filename');
    return file.writeAsBytes(bytes, flush: true);
  }

  Future<void> _launchExternal(String url, AppStrings s) async {
    final uri = Uri.parse(url);
    try {
      final launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (launched) {
        widget.controller.showToast(s.t('toastSentUrl'));
        await NativeBridge.instance.hapticSuccess();
      } else {
        await Clipboard.setData(ClipboardData(text: url));
        widget.controller.showToast(
          s.isEs ? 'Enlace copiado al portapapeles.' : 'Link copied to clipboard.',
        );
      }
    } catch (_) {
      widget.controller.showToast(s.t('toastExportError'));
    }
  }

  Future<void> _copyText(String text, String toastMessage) async {
    try {
      await Clipboard.setData(ClipboardData(text: text));
      widget.controller.showToast(toastMessage);
      await NativeBridge.instance.hapticLight();
    } catch (_) {
      widget.controller.showToast(widget.controller.strings.t('toastCopyFail'));
    }
  }

  Future<void> _shareFile({
    required BuildContext btnContext,
    required String busyKey,
    required String filename,
    required String mimeType,
    required Future<List<int>> Function() buildBytes,
    required String subject,
  }) async {
    if (_busyKey != null) return;
    final s = widget.controller.strings;
    final origin = _shareOrigin(btnContext);
    setState(() => _busyKey = busyKey);
    try {
      final bytes = await buildBytes();
      final file = await _writeTempFile(filename, bytes);
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(file.path, mimeType: mimeType, name: filename)],
          subject: subject,
          sharePositionOrigin: origin,
        ),
      );
      widget.controller.showToast(s.t('toastExported'));
      await NativeBridge.instance.hapticSuccess();
    } catch (_) {
      widget.controller.showToast(s.t('toastExportError'));
    } finally {
      if (mounted) setState(() => _busyKey = null);
    }
  }

  Future<void> _shareMoodtoneLink(BuildContext btnContext, PaletteModel palette) async {
    final s = widget.controller.strings;
    final url = MoodinfiniteBridge.buildMoodtoneShareUrl(palette);
    final origin = _shareOrigin(btnContext);
    try {
      await SharePlus.instance.share(
        ShareParams(
          text: url,
          subject: palette.name.isEmpty ? 'Moodtone Palette' : palette.name,
          sharePositionOrigin: origin,
        ),
      );
      await NativeBridge.instance.hapticLight();
    } catch (_) {
      await _copyText(url, s.t('toastExported'));
    }
  }

  String _codeForTab(_CodeTab tab, PaletteModel palette) {
    final name = palette.name.isEmpty ? 'moodtone' : palette.name;
    switch (tab) {
      case _CodeTab.css:
        return PaletteExporters.buildCssTokens(palette.colors, name);
      case _CodeTab.tailwind:
        return PaletteExporters.buildTailwindV4Tokens(palette.colors, name);
      case _CodeTab.w3c:
        return PaletteExporters.buildW3cTokensJson(palette.colors, name);
      case _CodeTab.scss:
        return PaletteExporters.buildScssTokens(palette.colors, name);
      case _CodeTab.dart:
        return PaletteExporters.buildDartFlutterTokens(palette.colors, name);
    }
  }

  ({String label, String ext, String mime}) _metaForTab(_CodeTab tab) {
    switch (tab) {
      case _CodeTab.css:
        return (label: 'CSS', ext: 'css', mime: 'text/css');
      case _CodeTab.tailwind:
        return (label: 'Tailwind v4', ext: 'tailwind.css', mime: 'text/css');
      case _CodeTab.w3c:
        return (label: 'W3C JSON', ext: 'tokens.json', mime: 'application/json');
      case _CodeTab.scss:
        return (label: 'SCSS', ext: 'scss', mime: 'text/plain');
      case _CodeTab.dart:
        return (label: 'Flutter/Dart', ext: 'dart', mime: 'text/plain');
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final s = widget.controller.strings;
        final palette = widget.controller.palette;
        final slug = ColorEngine.slugifyName(palette.name);

        return ColoredBox(
          color: _asBg,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 108),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Header
                Row(
                  children: [
                    Container(width: 7, height: 7, color: _asGold),
                    const SizedBox(width: 8),
                    Text(
                      s.isEs ? 'SALIDA & ECOSISTEMA' : 'OUTPUT & ECOSYSTEM',
                      style: const TextStyle(
                        fontFamily: _fontBody,
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.6,
                        color: _asGold,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  s.t('exportTitle'),
                  style: const TextStyle(
                    fontFamily: _fontDisplay,
                    fontSize: 26,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -0.6,
                    color: _asInk,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  s.t('exportDesc'),
                  style: const TextStyle(
                    fontFamily: _fontBody,
                    fontSize: 12,
                    color: _asInkMuted,
                  ),
                ),
                const SizedBox(height: 14),

                // 1. Moodinfinite Bridge featured panel
                _buildMoodinfiniteCard(palette, slug, s),
                const SizedBox(height: 18),

                // 2. Visual Assets Export (Share Sheet Nativo)
                _buildVisualExportsCard(palette, slug, s),
                const SizedBox(height: 18),

                // 3. Code Tokens panel
                _buildCodeTokensCard(palette, slug, s),
                const SizedBox(height: 18),

                // 4. Android Home Screen Widget quick card
                _buildWidgetCard(palette, s),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildMoodinfiniteCard(
    PaletteModel palette,
    String slug,
    AppStrings s,
  ) {
    final subject = palette.name.isEmpty ? 'Moodtone Palette' : palette.name;
    return Container(
      decoration: const BoxDecoration(
        color: _asSurface,
        border: Border(
          top: BorderSide(color: _asGold, width: 2),
          left: BorderSide(color: _asBorder),
          right: BorderSide(color: _asBorder),
          bottom: BorderSide(color: _asBorder),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Active palette strip inside featured card
          SizedBox(
            height: 10,
            child: Row(
              children: [
                for (final hex in palette.colors)
                  Expanded(child: Container(color: _hexToColor(hex))),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    const Icon(Icons.hub_outlined, size: 16, color: _asGold),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        s.t('miSectionHeading'),
                        style: const TextStyle(
                          fontFamily: _fontBody,
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1.5,
                          color: _asGold,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: _asBg,
                        borderRadius: BorderRadius.circular(9999),
                        border: Border.all(color: _asBorder),
                      ),
                      child: Text(
                        '${palette.colors.length} · ${palette.mode.wireValue.toUpperCase()}',
                        style: const TextStyle(
                          fontFamily: _fontBody,
                          fontSize: 9,
                          fontWeight: FontWeight.w700,
                          color: _asInkMuted,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  s.isEs
                      ? 'Sincronizá esta paleta directo en tu lienzo Moodinfinite o compartí su archivo y enlace.'
                      : 'Send this palette directly into your Moodinfinite canvas or share its file and link.',
                  style: const TextStyle(
                    fontFamily: _fontBody,
                    fontSize: 12,
                    height: 1.4,
                    color: _asInkMuted,
                  ),
                ),
                const SizedBox(height: 12),

                // Primary Gold Pill: Abrir en Moodinfinite (Nodo)
                GestureDetector(
                  onTap: () => _launchExternal(
                    MoodinfiniteBridge.buildMoodinfiniteImportUrl(
                      palette,
                      as: 'node',
                    ),
                    s,
                  ),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: _asGold,
                      borderRadius: BorderRadius.circular(9999),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.open_in_new_rounded, size: 16, color: _asBg),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            s.isEs
                                ? 'Abrir en Moodinfinite (Nodo)'
                                : 'Open in Moodinfinite (Node)',
                            style: const TextStyle(
                              fontFamily: _fontBody,
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: _asBg,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 8),

                // Secondary Pill: Abrir como Swatches
                GestureDetector(
                  onTap: () => _launchExternal(
                    MoodinfiniteBridge.buildMoodinfiniteImportUrl(
                      palette,
                      as: 'swatches',
                    ),
                    s,
                  ),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 11,
                    ),
                    decoration: BoxDecoration(
                      color: _asBg,
                      borderRadius: BorderRadius.circular(9999),
                      border: Border.all(color: _asGold.withValues(alpha: 0.72)),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.grid_view_rounded, size: 15, color: _asGold),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            s.isEs ? 'Abrir como Swatches' : 'Open as Swatches',
                            style: const TextStyle(
                              fontFamily: _fontBody,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: _asGold,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),

                // Secondary bridge list actions (0px rows)
                Container(
                  decoration: BoxDecoration(
                    color: _asBg,
                    border: Border.all(color: _asBorder),
                  ),
                  child: Column(
                    children: [
                      _BridgeActionRow(
                        icon: Icons.data_object_rounded,
                        title: s.isEs
                            ? 'Copiar JSON para pegar'
                            : 'Copy JSON to paste',
                        subtitle: 'moodinfinite-items · Nodo Moodtone',
                        onTap: () {
                          final payload =
                              MoodinfiniteBridge.buildMoodinfiniteClipboardPayload(
                            palette,
                            as: 'node',
                          );
                          if (payload == null) return;
                          _copyText(
                            const JsonEncoder.withIndent('  ').convert(payload),
                            s.t('toastCopiedMiNode'),
                          );
                        },
                      ),
                      const Divider(height: 1, color: _asBorder),
                      Builder(
                        builder: (btnCtx) => _BridgeActionRow(
                          icon: Icons.description_outlined,
                          title: s.isEs
                              ? 'Compartir .moodtone.json'
                              : 'Share .moodtone.json',
                          subtitle: '$slug.moodtone.json',
                          busy: _busyKey == 'moodtone_json',
                          onTap: () => _shareFile(
                            btnContext: btnCtx,
                            busyKey: 'moodtone_json',
                            filename: '$slug.moodtone.json',
                            mimeType: 'application/json',
                            subject: subject,
                            buildBytes: () async {
                              final map = MoodinfiniteBridge.buildMoodtoneFilePayload(
                                palette,
                              );
                              final json = const JsonEncoder.withIndent('  ')
                                  .convert(map ?? palette.toJson());
                              return utf8.encode(json);
                            },
                          ),
                        ),
                      ),
                      const Divider(height: 1, color: _asBorder),
                      Builder(
                        builder: (btnCtx) => _BridgeActionRow(
                          icon: Icons.link_rounded,
                          title: s.isEs
                              ? 'Compartir enlace Moodtone'
                              : 'Share Moodtone link',
                          subtitle: 'brusan.ar/moodtone/#palette=…',
                          onTap: () => _shareMoodtoneLink(btnCtx, palette),
                        ),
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

  Widget _buildVisualExportsCard(
    PaletteModel palette,
    String slug,
    AppStrings s,
  ) {
    final subject = palette.name.isEmpty ? 'Moodtone Palette' : palette.name;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          s.isEs
              ? 'ARCHIVOS VISUALES & DISEÑO'
              : 'VISUAL & DESIGN ASSETS',
          style: const TextStyle(
            fontFamily: _fontBody,
            fontSize: 10.5,
            fontWeight: FontWeight.w700,
            letterSpacing: 1.5,
            color: _asInkMuted,
          ),
        ),
        const SizedBox(height: 8),
        Container(
          decoration: BoxDecoration(
            color: _asSurface,
            border: Border.all(color: _asBorder),
          ),
          child: Column(
            children: [
              Builder(
                builder: (btnCtx) => _ExportAssetRow(
                  badge: 'PNG',
                  title: s.t('exportPngSpecimen'),
                  subtitle: s.t('exportPngSpecimenSub'),
                  busy: _busyKey == 'png_specimen',
                  onTap: () => _shareFile(
                    btnContext: btnCtx,
                    busyKey: 'png_specimen',
                    filename: '$slug-specimen.png',
                    mimeType: 'image/png',
                    subject: subject,
                    buildBytes: () => PaletteExporters.renderSpecimenPng(
                      palette,
                      stripOnly: false,
                    ),
                  ),
                ),
              ),
              const Divider(height: 1, color: _asBorder),
              Builder(
                builder: (btnCtx) => _ExportAssetRow(
                  badge: 'PNG',
                  title: s.isEs
                      ? 'Franja PNG (1920×1080)'
                      : 'Strip PNG (1920×1080)',
                  subtitle: s.t('exportPngStripSub'),
                  busy: _busyKey == 'png_strip',
                  onTap: () => _shareFile(
                    btnContext: btnCtx,
                    busyKey: 'png_strip',
                    filename: '$slug-strip.png',
                    mimeType: 'image/png',
                    subject: subject,
                    buildBytes: () => PaletteExporters.renderSpecimenPng(
                      palette,
                      stripOnly: true,
                    ),
                  ),
                ),
              ),
              const Divider(height: 1, color: _asBorder),
              Builder(
                builder: (btnCtx) => _ExportAssetRow(
                  badge: 'SVG',
                  title: s.isEs
                      ? 'Tarjeta SVG (1600×900)'
                      : 'SVG Swatch Card (1600×900)',
                  subtitle: s.t('exportSvgSub'),
                  busy: _busyKey == 'svg',
                  onTap: () => _shareFile(
                    btnContext: btnCtx,
                    busyKey: 'svg',
                    filename: '$slug.svg',
                    mimeType: 'image/svg+xml',
                    subject: subject,
                    buildBytes: () async =>
                        utf8.encode(PaletteExporters.buildSvgSwatchCard(palette)),
                  ),
                ),
              ),
              const Divider(height: 1, color: _asBorder),
              Builder(
                builder: (btnCtx) => _ExportAssetRow(
                  badge: 'ASE',
                  title: s.t('exportAse'),
                  subtitle: s.t('exportAseSub'),
                  busy: _busyKey == 'ase',
                  onTap: () => _shareFile(
                    btnContext: btnCtx,
                    busyKey: 'ase',
                    filename: '$slug.ase',
                    mimeType: 'application/octet-stream',
                    subject: subject,
                    buildBytes: () async =>
                        PaletteExporters.buildAseBinary(palette.colors),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildCodeTokensCard(
    PaletteModel palette,
    String slug,
    AppStrings s,
  ) {
    final code = _codeForTab(_codeTab, palette);
    final meta = _metaForTab(_codeTab);
    final subject = palette.name.isEmpty ? 'Moodtone Palette' : palette.name;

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
            s.t('codeEyebrow'),
            style: const TextStyle(
              fontFamily: _fontBody,
              fontSize: 10.5,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.5,
              color: _asInkMuted,
            ),
          ),
          const SizedBox(height: 10),
          // Format pills
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final tab in _CodeTab.values) ...[
                  GestureDetector(
                    onTap: () {
                      setState(() => _codeTab = tab);
                      NativeBridge.instance.hapticLight();
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 7,
                      ),
                      decoration: BoxDecoration(
                        color: _codeTab == tab ? _asGold : _asBg,
                        borderRadius: BorderRadius.circular(9999),
                        border: Border.all(
                          color: _codeTab == tab ? _asGold : _asBorder,
                        ),
                      ),
                      child: Text(
                        _metaForTab(tab).label,
                        style: TextStyle(
                          fontFamily: _fontBody,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: _codeTab == tab ? _asBg : _asInk,
                        ),
                      ),
                    ),
                  ),
                  if (tab != _CodeTab.values.last) const SizedBox(width: 6),
                ],
              ],
            ),
          ),
          const SizedBox(height: 10),
          // Dark #0D0C0B monospace 0px viewer
          Container(
            constraints: const BoxConstraints(minHeight: 120, maxHeight: 260),
            decoration: BoxDecoration(
              color: _asCodeBg,
              border: Border.all(color: _asBorder),
            ),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(12),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: SelectableText(
                  code,
                  style: const TextStyle(
                    fontFamily: 'monospace',
                    fontSize: 11.5,
                    height: 1.5,
                    color: _asInk,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              GestureDetector(
                onTap: () => _copyText(code, s.t('toastCopiedCode')),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 9,
                  ),
                  decoration: BoxDecoration(
                    color: _asGold,
                    borderRadius: BorderRadius.circular(9999),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.copy_rounded, size: 14, color: _asBg),
                      const SizedBox(width: 6),
                      Text(
                        s.copyBtn,
                        style: const TextStyle(
                          fontFamily: _fontBody,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: _asBg,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Builder(
                builder: (btnCtx) => GestureDetector(
                  onTap: () => _shareFile(
                    btnContext: btnCtx,
                    busyKey: 'code_${meta.ext}',
                    filename: '$slug.${meta.ext}',
                    mimeType: meta.mime,
                    subject: subject,
                    buildBytes: () async => utf8.encode(code),
                  ),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 9,
                    ),
                    decoration: BoxDecoration(
                      color: _asBg,
                      borderRadius: BorderRadius.circular(9999),
                      border: Border.all(color: _asBorder),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (_busyKey == 'code_${meta.ext}')
                          const SizedBox(
                            width: 13,
                            height: 13,
                            child: CircularProgressIndicator(
                              strokeWidth: 1.8,
                              color: _asGold,
                            ),
                          )
                        else
                          const Icon(
                            Icons.ios_share_rounded,
                            size: 14,
                            color: _asInk,
                          ),
                        const SizedBox(width: 6),
                        Text(
                          s.t('shareFileBtn'),
                          style: const TextStyle(
                            fontFamily: _fontBody,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: _asInk,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildWidgetCard(PaletteModel palette, AppStrings s) {
    final isAndroid = NativeBridge.instance.isAndroid;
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
            children: [
              const Icon(Icons.widgets_outlined, size: 16, color: _asCobaltText),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  s.t('widgetSectionTitle').toUpperCase(),
                  style: const TextStyle(
                    fontFamily: _fontBody,
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.4,
                    color: _asInk,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: _asCobalt.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(9999),
                  border: Border.all(color: _asCobalt.withValues(alpha: 0.7)),
                ),
                child: Text(
                  isAndroid
                      ? 'ANDROID'
                      : (s.isEs ? 'SOLO ANDROID' : 'ANDROID ONLY'),
                  style: const TextStyle(
                    fontFamily: _fontBody,
                    fontSize: 8.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.8,
                    color: _asCobaltText,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          // Mini visual preview of the home-screen widget
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: _asBg,
              border: Border.all(color: _asBorder),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Container(width: 6, height: 6, color: _asGold),
                    const SizedBox(width: 5),
                    Expanded(
                      child: Text(
                        palette.name.isEmpty
                            ? 'Moodtone'
                            : palette.name,
                        style: const TextStyle(
                          fontFamily: _fontDisplay,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: _asInk,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const Text(
                      '4×1',
                      style: TextStyle(
                        fontFamily: _fontBody,
                        fontSize: 9,
                        color: _asInkMuted,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                SizedBox(
                  height: 28,
                  child: Row(
                    children: [
                      for (final hex in palette.colors.take(6))
                        Expanded(
                          child: Container(
                            margin: const EdgeInsets.only(right: 2),
                            color: _hexToColor(hex),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Text(
            s.t('widgetDesc'),
            style: const TextStyle(
              fontFamily: _fontBody,
              fontSize: 12,
              height: 1.4,
              color: _asInkMuted,
            ),
          ),
          if (isAndroid) ...[
            const SizedBox(height: 12),
            GestureDetector(
              onTap: () => widget.controller.pinToAndroidWidget(),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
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
                      size: 15,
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
        ],
      ),
    );
  }
}

class _BridgeActionRow extends StatelessWidget {
  const _BridgeActionRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.busy = false,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: busy ? null : onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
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
            if (busy)
              const SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: _asGold,
                ),
              )
            else
              const Icon(
                Icons.chevron_right_rounded,
                size: 18,
                color: _asInkMuted,
              ),
          ],
        ),
      ),
    );
  }
}

class _ExportAssetRow extends StatelessWidget {
  const _ExportAssetRow({
    required this.badge,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.busy = false,
  });

  final String badge;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: busy ? null : onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        child: Row(
          children: [
            Container(
              width: 42,
              height: 30,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: _asBg,
                border: Border.all(color: _asGold.withValues(alpha: 0.65)),
              ),
              child: Text(
                badge,
                style: const TextStyle(
                  fontFamily: _fontDisplay,
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  color: _asGold,
                ),
              ),
            ),
            const SizedBox(width: 12),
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
                  const SizedBox(height: 1),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontFamily: _fontBody,
                      fontSize: 10.5,
                      color: _asInkMuted,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            if (busy)
              const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: _asGold,
                ),
              )
            else
              const Icon(
                Icons.ios_share_rounded,
                size: 16,
                color: _asGold,
              ),
          ],
        ),
      ),
    );
  }
}
