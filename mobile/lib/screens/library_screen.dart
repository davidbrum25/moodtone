import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../core/color_engine.dart';
import '../core/models.dart';
import '../core/presets.dart';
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
const Color _asRose = Color(0xFFE8A0A0);

const String _fontDisplay = 'Outfit';
const String _fontBody = 'PlusJakartaSans';

/// Library screen: save active palette, search, saved palettes, 11 curated presets, and importer.
class LibraryScreen extends StatefulWidget {
  const LibraryScreen({super.key, required this.controller});

  final PaletteController controller;

  @override
  State<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends State<LibraryScreen> {
  final TextEditingController _saveNameCtrl = TextEditingController();
  final TextEditingController _searchCtrl = TextEditingController();
  final TextEditingController _importCtrl = TextEditingController();

  String _query = '';

  @override
  void initState() {
    super.initState();
    _saveNameCtrl.text = widget.controller.palette.name;
    _searchCtrl.addListener(() {
      if (mounted) {
        setState(() => _query = _searchCtrl.text.trim().toLowerCase());
      }
    });
  }

  @override
  void dispose() {
    _saveNameCtrl.dispose();
    _searchCtrl.dispose();
    _importCtrl.dispose();
    super.dispose();
  }

  static Color _hexToColor(String hex) {
    final rgb = ColorEngine.parseHexColor(hex);
    if (rgb == null) return _asGold;
    return Color.fromARGB(255, rgb[0], rgb[1], rgb[2]);
  }

  bool _matchesQuery(PaletteModel item) {
    if (_query.isEmpty) return true;
    if (item.name.toLowerCase().contains(_query)) return true;
    if ((item.tag ?? '').toLowerCase().contains(_query)) return true;
    if (item.mode.wireValue.toLowerCase().contains(_query)) return true;
    for (final c in item.colors) {
      if (c.toLowerCase().contains(_query)) return true;
    }
    return false;
  }

  Future<void> _saveCurrent() async {
    final name = _saveNameCtrl.text.trim();
    await widget.controller.saveToLibrary(name: name);
    FocusManager.instance.primaryFocus?.unfocus();
  }

  Future<void> _showRenameDialog(PaletteModel item, AppStrings s) async {
    final result = await showDialog<String>(
      context: context,
      builder: (ctx) => _RenamePaletteDialog(
        initialName: item.name,
        title: s.t('libraryRenameTitle'),
        hint: s.t('paletteNamePlaceholder'),
        cancelLabel: s.t('cancel'),
        saveLabel: s.t('saveBtn'),
      ),
    );
    if (result != null && result.trim().isNotEmpty) {
      await widget.controller.renameInLibrary(item.id, result);
    }
  }

  Future<void> _confirmDelete(PaletteModel item, AppStrings s) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: _asSurface,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.zero,
          side: BorderSide(color: _asBorder),
        ),
        title: Text(
          s.t('deleteBtn'),
          style: const TextStyle(
            fontFamily: _fontDisplay,
            fontSize: 18,
            fontWeight: FontWeight.w800,
            color: _asInk,
          ),
        ),
        content: Text(
          s.isEs
              ? '¿Eliminar "${item.name}" de tu biblioteca?'
              : 'Remove "${item.name}" from your library?',
          style: const TextStyle(
            fontFamily: _fontBody,
            fontSize: 13.5,
            color: _asInkMuted,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(
              s.t('cancel'),
              style: const TextStyle(
                fontFamily: _fontBody,
                color: _asInkMuted,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          GestureDetector(
            onTap: () => Navigator.of(ctx).pop(true),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
              decoration: BoxDecoration(
                color: _asRose,
                borderRadius: BorderRadius.circular(9999),
              ),
              child: Text(
                s.t('deleteBtn'),
                style: const TextStyle(
                  fontFamily: _fontBody,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: _asBg,
                ),
              ),
            ),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await widget.controller.deleteFromLibrary(item.id);
    }
  }

  Future<void> _pinSavedPalette(PaletteModel item, AppStrings s) async {
    final ok = await NativeBridge.instance.requestPinHomeWidget(item);
    widget.controller.showToast(
      s.t(ok ? 'toastWidgetPinned' : 'toastWidgetUnavailable'),
    );
    if (ok) {
      await NativeBridge.instance.hapticSuccess();
    }
  }

  Future<void> _pasteFromClipboard() async {
    final s = widget.controller.strings;
    try {
      final data = await Clipboard.getData(Clipboard.kTextPlain);
      final text = data?.text?.trim() ?? '';
      if (text.isEmpty) {
        widget.controller.showToast(s.t('toastCopyFail'));
        return;
      }
      _importCtrl.text = text;
      NativeBridge.instance.hapticLight();
    } catch (_) {
      widget.controller.showToast(s.t('toastCopyFail'));
    }
  }

  void _runImport() {
    final ok = widget.controller.importFromText(_importCtrl.text);
    if (ok) {
      _importCtrl.clear();
      FocusManager.instance.primaryFocus?.unfocus();
      widget.controller.setActiveTab(0);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final s = widget.controller.strings;
        final current = widget.controller.palette;
        final savedFiltered =
            widget.controller.library.where(_matchesQuery).toList(growable: false);
        final presetsFiltered =
            CURATED_PRESETS.where(_matchesQuery).toList(growable: false);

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
                      s.isEs ? 'ARCHIVO & COLECCIONES' : 'ARCHIVE & COLLECTIONS',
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
                  s.libraryTitle,
                  style: const TextStyle(
                    fontFamily: _fontDisplay,
                    fontSize: 26,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -0.6,
                    color: _asInk,
                  ),
                ),
                const SizedBox(height: 14),

                // Save current palette card (0px)
                _buildSaveCard(current, s),
                const SizedBox(height: 14),

                // Search bar (0px)
                _buildSearchBar(s),
                const SizedBox(height: 20),

                // Saved palettes section
                _SectionHeader(
                  title: s.librarySavedHeading,
                  count: savedFiltered.length,
                ),
                const SizedBox(height: 10),
                if (widget.controller.library.isEmpty)
                  _buildEmptySavedCard(s)
                else if (savedFiltered.isEmpty)
                  _buildNoResultsCard(s)
                else
                  for (final item in savedFiltered)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: _buildSavedRow(item, s),
                    ),
                const SizedBox(height: 18),

                // 11 Curated BRUSAN Collections
                _SectionHeader(
                  title: s.libraryPresetsHeading,
                  count: presetsFiltered.length,
                ),
                const SizedBox(height: 10),
                if (presetsFiltered.isEmpty)
                  _buildNoResultsCard(s)
                else
                  _buildPresetsGrid(presetsFiltered, s),
                const SizedBox(height: 22),

                // Importer panel
                _buildImportCard(s),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildSaveCard(PaletteModel current, AppStrings s) {
    return Container(
      decoration: BoxDecoration(
        color: _asSurface,
        border: Border.all(color: _asBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Top miniature strip of active palette
          SizedBox(
            height: 8,
            child: Row(
              children: [
                for (final hex in current.colors)
                  Expanded(child: Container(color: _hexToColor(hex))),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  s.isEs ? 'GUARDAR PALETA ACTUAL' : 'SAVE CURRENT PALETTE',
                  style: const TextStyle(
                    fontFamily: _fontBody,
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.4,
                    color: _asInkMuted,
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _saveNameCtrl,
                        style: const TextStyle(
                          fontFamily: _fontBody,
                          fontSize: 13.5,
                          color: _asInk,
                        ),
                        decoration: InputDecoration(
                          isDense: true,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 11,
                          ),
                          filled: true,
                          fillColor: _asBg,
                          hintText: s.t('librarySavePlaceholder'),
                          hintStyle: const TextStyle(
                            fontFamily: _fontBody,
                            fontSize: 13,
                            color: _asInkMuted,
                          ),
                          enabledBorder: const OutlineInputBorder(
                            borderRadius: BorderRadius.zero,
                            borderSide: BorderSide(color: _asBorder),
                          ),
                          focusedBorder: const OutlineInputBorder(
                            borderRadius: BorderRadius.zero,
                            borderSide: BorderSide(color: _asGold),
                          ),
                        ),
                        onSubmitted: (_) => _saveCurrent(),
                      ),
                    ),
                    const SizedBox(width: 10),
                    GestureDetector(
                      onTap: _saveCurrent,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 11,
                        ),
                        decoration: BoxDecoration(
                          color: _asGold,
                          borderRadius: BorderRadius.circular(9999),
                        ),
                        child: Text(
                          s.saveBtn,
                          style: const TextStyle(
                            fontFamily: _fontBody,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: _asBg,
                          ),
                        ),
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

  Widget _buildSearchBar(AppStrings s) {
    return TextField(
      controller: _searchCtrl,
      style: const TextStyle(
        fontFamily: _fontBody,
        fontSize: 13.5,
        color: _asInk,
      ),
      decoration: InputDecoration(
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        filled: true,
        fillColor: _asSurface,
        hintText: s.isEs
            ? 'Buscar por nombre, etiqueta o #HEX…'
            : 'Search by name, tag, or #HEX…',
        hintStyle: const TextStyle(
          fontFamily: _fontBody,
          fontSize: 13,
          color: _asInkMuted,
        ),
        prefixIcon: const Icon(Icons.search_rounded, size: 18, color: _asInkMuted),
        suffixIcon: _query.isNotEmpty
            ? IconButton(
                onPressed: () => _searchCtrl.clear(),
                icon: const Icon(Icons.close_rounded, size: 16, color: _asInkMuted),
              )
            : null,
        enabledBorder: const OutlineInputBorder(
          borderRadius: BorderRadius.zero,
          borderSide: BorderSide(color: _asBorder),
        ),
        focusedBorder: const OutlineInputBorder(
          borderRadius: BorderRadius.zero,
          borderSide: BorderSide(color: _asGold),
        ),
      ),
    );
  }

  Widget _buildEmptySavedCard(AppStrings s) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: _asSurface,
        border: Border.all(color: _asBorder),
      ),
      child: Row(
        children: [
          const Icon(Icons.bookmark_border_rounded, size: 20, color: _asGold),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              s.libraryEmpty,
              style: const TextStyle(
                fontFamily: _fontBody,
                fontSize: 12.5,
                color: _asInkMuted,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNoResultsCard(AppStrings s) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _asSurface,
        border: Border.all(color: _asBorder),
      ),
      child: Text(
        s.isEs
            ? 'Sin resultados para "$_query".'
            : 'No matches for "$_query".',
        style: const TextStyle(
          fontFamily: _fontBody,
          fontSize: 12.5,
          color: _asInkMuted,
        ),
      ),
    );
  }

  Widget _buildSavedRow(PaletteModel item, AppStrings s) {
    final isAndroid = NativeBridge.instance.isAndroid;
    return GestureDetector(
      onTap: () {
        widget.controller.loadFromLibrary(item);
        widget.controller.setActiveTab(0);
      },
      child: Container(
        decoration: BoxDecoration(
          color: _asSurface,
          border: Border.all(color: _asBorder),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Crisp 0px color strip
            SizedBox(
              height: 36,
              child: Row(
                children: [
                  for (final hex in item.colors)
                    Expanded(child: Container(color: _hexToColor(hex))),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 6, 10),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.name.isEmpty
                              ? s.t('paletteNamePlaceholder')
                              : item.name,
                          style: const TextStyle(
                            fontFamily: _fontDisplay,
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            color: _asInk,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 4),
                        Wrap(
                          spacing: 6,
                          runSpacing: 4,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 7,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: _asSurfaceAlt,
                                borderRadius: BorderRadius.circular(9999),
                                border: Border.all(color: _asBorder),
                              ),
                              child: Text(
                                s.modeLabel(item.mode),
                                style: const TextStyle(
                                  fontFamily: _fontBody,
                                  fontSize: 9.5,
                                  fontWeight: FontWeight.w700,
                                  color: _asGold,
                                ),
                              ),
                            ),
                            Text(
                              '${item.colors.length} ${s.isEs ? 'colores' : 'swatches'}',
                              style: const TextStyle(
                                fontFamily: _fontBody,
                                fontSize: 11,
                                color: _asInkMuted,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  // Compact inline actions menu
                  PopupMenuButton<String>(
                    color: _asSurfaceAlt,
                    shape: const RoundedRectangleBorder(
                      borderRadius: BorderRadius.zero,
                      side: BorderSide(color: _asBorder),
                    ),
                    icon: const Icon(
                      Icons.more_vert_rounded,
                      size: 19,
                      color: _asInkMuted,
                    ),
                    onSelected: (action) {
                      switch (action) {
                        case 'rename':
                          _showRenameDialog(item, s);
                        case 'duplicate':
                          widget.controller.duplicateInLibrary(item.id);
                        case 'pin':
                          _pinSavedPalette(item, s);
                        case 'delete':
                          _confirmDelete(item, s);
                      }
                    },
                    itemBuilder: (ctx) => [
                      PopupMenuItem(
                        value: 'rename',
                        child: Row(
                          children: [
                            const Icon(Icons.edit_outlined, size: 16, color: _asInk),
                            const SizedBox(width: 8),
                            Text(
                              s.t('renameBtn'),
                              style: const TextStyle(
                                fontFamily: _fontBody,
                                fontSize: 13,
                                color: _asInk,
                              ),
                            ),
                          ],
                        ),
                      ),
                      PopupMenuItem(
                        value: 'duplicate',
                        child: Row(
                          children: [
                            const Icon(Icons.copy_all_outlined, size: 16, color: _asInk),
                            const SizedBox(width: 8),
                            Text(
                              s.t('duplicateBtn'),
                              style: const TextStyle(
                                fontFamily: _fontBody,
                                fontSize: 13,
                                color: _asInk,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (isAndroid)
                        PopupMenuItem(
                          value: 'pin',
                          child: Row(
                            children: [
                              const Icon(Icons.widgets_outlined, size: 16, color: _asGold),
                              const SizedBox(width: 8),
                              Text(
                                s.isEs ? 'Anclar al widget' : 'Pin to widget',
                                style: const TextStyle(
                                  fontFamily: _fontBody,
                                  fontSize: 13,
                                  color: _asGold,
                                ),
                              ),
                            ],
                          ),
                        ),
                      PopupMenuItem(
                        value: 'delete',
                        child: Row(
                          children: [
                            const Icon(Icons.delete_outline_rounded, size: 16, color: _asRose),
                            const SizedBox(width: 8),
                            Text(
                              s.t('deleteBtn'),
                              style: const TextStyle(
                                fontFamily: _fontBody,
                                fontSize: 13,
                                color: _asRose,
                              ),
                            ),
                          ],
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
    );
  }

  Widget _buildPresetsGrid(List<PaletteModel> presets, AppStrings s) {
    return LayoutBuilder(
      builder: (context, constraints) {
        const spacing = 10.0;
        final twoCol = constraints.maxWidth >= 320;
        final cardWidth = twoCol
            ? (constraints.maxWidth - spacing) / 2
            : constraints.maxWidth;

        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: [
            for (final preset in presets)
              SizedBox(
                width: cardWidth,
                child: _buildPresetCard(preset, s),
              ),
          ],
        );
      },
    );
  }

  Widget _buildPresetCard(PaletteModel preset, AppStrings s) {
    final tag = preset.tag ?? 'BRUSAN';
    return Semantics(
      button: true,
      label: '${s.t('a11yPresetCard')} ${preset.name}',
      child: GestureDetector(
        onTap: () {
          widget.controller.loadFromLibrary(preset, isPreset: true);
          widget.controller.setActiveTab(0);
        },
        child: Container(
          decoration: BoxDecoration(
            color: _asSurface,
            border: Border.all(color: _asBorder),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Swatch strip (0px)
              SizedBox(
                height: 48,
                child: Row(
                  children: [
                    for (final hex in preset.colors)
                      Expanded(child: Container(color: _hexToColor(hex))),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: tag == 'BRUSAN' || tag == 'Móvil'
                            ? _asGold.withValues(alpha: 0.16)
                            : _asSurfaceAlt,
                        borderRadius: BorderRadius.circular(9999),
                        border: Border.all(
                          color: tag == 'BRUSAN' || tag == 'Móvil'
                              ? _asGold.withValues(alpha: 0.65)
                              : _asBorder,
                        ),
                      ),
                      child: Text(
                        tag.toUpperCase(),
                        style: TextStyle(
                          fontFamily: _fontBody,
                          fontSize: 8.5,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.9,
                          color: tag == 'BRUSAN' || tag == 'Móvil'
                              ? _asGold
                              : _asInkMuted,
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      preset.name,
                      style: const TextStyle(
                        fontFamily: _fontDisplay,
                        fontSize: 13.5,
                        fontWeight: FontWeight.w800,
                        height: 1.15,
                        color: _asInk,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${s.modeLabel(preset.mode)} · ${preset.colors.length}',
                      style: const TextStyle(
                        fontFamily: _fontBody,
                        fontSize: 10.5,
                        color: _asInkMuted,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildImportCard(AppStrings s) {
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
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(Icons.input_rounded, size: 16, color: _asGold),
              const SizedBox(width: 8),
              Text(
                s.importTitle.toUpperCase(),
                style: const TextStyle(
                  fontFamily: _fontBody,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.4,
                  color: _asGold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            s.t('importLead'),
            style: const TextStyle(
              fontFamily: _fontBody,
              fontSize: 12,
              height: 1.4,
              color: _asInkMuted,
            ),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _importCtrl,
            minLines: 3,
            maxLines: 5,
            style: const TextStyle(
              fontFamily: 'monospace',
              fontSize: 12,
              color: _asInk,
            ),
            decoration: InputDecoration(
              contentPadding: const EdgeInsets.all(12),
              filled: true,
              fillColor: const Color(0xFF0D0C0B),
              hintText: s.t('importPlaceholder'),
              hintStyle: const TextStyle(
                fontFamily: _fontBody,
                fontSize: 11.5,
                color: _asInkMuted,
              ),
              enabledBorder: const OutlineInputBorder(
                borderRadius: BorderRadius.zero,
                borderSide: BorderSide(color: _asBorder),
              ),
              focusedBorder: const OutlineInputBorder(
                borderRadius: BorderRadius.zero,
                borderSide: BorderSide(color: _asGold),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              GestureDetector(
                onTap: _pasteFromClipboard,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    color: _asBg,
                    borderRadius: BorderRadius.circular(9999),
                    border: Border.all(color: _asBorder),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.content_paste_rounded,
                        size: 14,
                        color: _asInk,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        s.t('importPasteClipboard'),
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
              GestureDetector(
                onTap: _runImport,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
                  decoration: BoxDecoration(
                    color: _asGold,
                    borderRadius: BorderRadius.circular(9999),
                  ),
                  child: Text(
                    s.importBtn,
                    style: const TextStyle(
                      fontFamily: _fontBody,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: _asBg,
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
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title, required this.count});

  final String title;
  final int count;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: const TextStyle(
              fontFamily: _fontBody,
              fontSize: 10.5,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.5,
              color: _asInkMuted,
            ),
            overflow: TextOverflow.ellipsis,
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
          decoration: BoxDecoration(
            color: _asSurface,
            borderRadius: BorderRadius.circular(9999),
            border: Border.all(color: _asBorder),
          ),
          child: Text(
            '$count',
            style: const TextStyle(
              fontFamily: _fontBody,
              fontSize: 10.5,
              fontWeight: FontWeight.w700,
              color: _asGold,
            ),
          ),
        ),
      ],
    );
  }
}

class _RenamePaletteDialog extends StatefulWidget {
  const _RenamePaletteDialog({
    required this.initialName,
    required this.title,
    required this.hint,
    required this.cancelLabel,
    required this.saveLabel,
  });

  final String initialName;
  final String title;
  final String hint;
  final String cancelLabel;
  final String saveLabel;

  @override
  State<_RenamePaletteDialog> createState() => _RenamePaletteDialogState();
}

class _RenamePaletteDialogState extends State<_RenamePaletteDialog> {
  late final TextEditingController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = TextEditingController(text: widget.initialName);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: _asSurface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.zero,
        side: BorderSide(color: _asBorder),
      ),
      title: Text(
        widget.title,
        style: const TextStyle(
          fontFamily: _fontDisplay,
          fontSize: 18,
          fontWeight: FontWeight.w800,
          color: _asInk,
        ),
      ),
      content: TextField(
        controller: _ctrl,
        autofocus: true,
        style: const TextStyle(
          fontFamily: _fontBody,
          fontSize: 14,
          color: _asInk,
        ),
        decoration: InputDecoration(
          filled: true,
          fillColor: _asBg,
          hintText: widget.hint,
          hintStyle: const TextStyle(color: _asInkMuted),
          enabledBorder: const OutlineInputBorder(
            borderRadius: BorderRadius.zero,
            borderSide: BorderSide(color: _asBorder),
          ),
          focusedBorder: const OutlineInputBorder(
            borderRadius: BorderRadius.zero,
            borderSide: BorderSide(color: _asGold),
          ),
        ),
        onSubmitted: (v) => Navigator.of(context).pop(v),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(
            widget.cancelLabel,
            style: const TextStyle(
              fontFamily: _fontBody,
              color: _asInkMuted,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        GestureDetector(
          onTap: () => Navigator.of(context).pop(_ctrl.text),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
            decoration: BoxDecoration(
              color: _asGold,
              borderRadius: BorderRadius.circular(9999),
            ),
            child: Text(
              widget.saveLabel,
              style: const TextStyle(
                fontFamily: _fontBody,
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: _asBg,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
