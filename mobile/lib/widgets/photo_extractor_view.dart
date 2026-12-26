import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../core/color_engine.dart';
import '../core/image_quantizer.dart';
import '../core/models.dart';
import '../l10n/app_strings.dart';
import '../state/palette_controller.dart';
import 'magnifier_loupe.dart';

// Arena & Silicio v1.2 local visual tokens
const Color _kBg = Color(0xFF121110);
const Color _kSurface = Color(0xFF1E1B17);
const Color _kSurfaceAlt = Color(0xFF24201B);
const Color _kBorder = Color(0xFF2E2A24);
const Color _kInk = Color(0xFFF4F1EA);
const Color _kInkMuted = Color(0xFFA8A095);
const Color _kGold = Color(0xFFD4A359);
const Color _kCobalt = Color(0xFF2589BD);
const Color _kRose = Color(0xFFE8A0A0);

const String _kSampleAsset = 'assets/branding/sample_studio.png';

/// Interactive photo palette extractor with exact `BoxFit.contain` pin mapping,
/// nearest-neighbor magnifying loupe, OKLab/Canonical quantization switching,
/// and direct harmony generation from any sampled or dominant photo color.
class PhotoExtractorView extends StatefulWidget {
  const PhotoExtractorView({
    super.key,
    required this.controller,
    this.initialImageBytes,
    this.initialImagePath,
    this.showSharedBanner = false,
    this.demoMode = false,
    this.onRequestLiveCamera,
    this.onOpenStudio,
  });

  final PaletteController controller;
  final Uint8List? initialImageBytes;
  final String? initialImagePath;
  final bool showSharedBanner;
  final bool demoMode;
  final VoidCallback? onRequestLiveCamera;
  final VoidCallback? onOpenStudio;

  @override
  State<PhotoExtractorView> createState() => _PhotoExtractorViewState();
}

class _PhotoExtractorViewState extends State<PhotoExtractorView> {
  final ImagePicker _picker = ImagePicker();
  final GlobalKey _stageKey = GlobalKey();

  ExtractedPhotoResult? _result;
  List<SamplePin> _pins = const [];
  int _count = 5;
  ExtractMode _mode = ExtractMode.vibrant;
  int _activeIndex = 0;
  int? _draggingIndex;

  bool _loading = true;
  bool _sharedBannerVisible = false;
  String? _errorMessage;
  int _loadToken = 0;

  @override
  void initState() {
    super.initState();
    _sharedBannerVisible = widget.showSharedBanner;
    _loadInitialSource();
  }

  @override
  void didUpdateWidget(covariant PhotoExtractorView oldWidget) {
    super.didUpdateWidget(oldWidget);
    final bytesChanged =
        oldWidget.initialImageBytes != widget.initialImageBytes &&
        widget.initialImageBytes != null;
    final pathChanged =
        oldWidget.initialImagePath != widget.initialImagePath &&
        widget.initialImagePath != null &&
        widget.initialImagePath!.isNotEmpty;

    if (widget.showSharedBanner && !oldWidget.showSharedBanner) {
      _sharedBannerVisible = true;
    }

    if (bytesChanged || pathChanged) {
      _loadInitialSource();
    }
  }

  Future<void> _loadInitialSource() async {
    if (widget.initialImageBytes != null &&
        widget.initialImageBytes!.isNotEmpty) {
      await _decodeBytes(widget.initialImageBytes!);
      return;
    }

    final path = widget.initialImagePath;
    if (path != null && path.isNotEmpty) {
      await _decodePath(path);
      return;
    }

    await _loadSampleAsset();
  }

  Future<void> _loadSampleAsset() async {
    final token = ++_loadToken;
    if (mounted) {
      setState(() {
        _loading = true;
        _errorMessage = null;
      });
    }
    try {
      final data = await rootBundle.load(_kSampleAsset);
      if (token != _loadToken || !mounted) return;
      final bytes = data.buffer.asUint8List(
        data.offsetInBytes,
        data.lengthInBytes,
      );
      await _decodeBytes(bytes, presetToken: token);
    } catch (_) {
      if (token != _loadToken || !mounted) return;
      setState(() {
        _loading = false;
        _errorMessage = widget.controller.strings.t('toastImageError');
      });
    }
  }

  Future<void> _decodePath(String path) async {
    final token = ++_loadToken;
    if (mounted) {
      setState(() {
        _loading = true;
        _errorMessage = null;
      });
    }
    try {
      final file = File(path);
      final bytes = await file.readAsBytes();
      if (token != _loadToken || !mounted) return;
      await _decodeBytes(bytes, presetToken: token);
    } catch (_) {
      if (token != _loadToken || !mounted) return;
      setState(() {
        _loading = false;
        _errorMessage = widget.controller.strings.t('toastImageError');
      });
    }
  }

  Future<void> _decodeBytes(Uint8List bytes, {int? presetToken}) async {
    final token = presetToken ?? ++_loadToken;
    if (mounted) {
      setState(() {
        _loading = true;
        _errorMessage = null;
        _draggingIndex = null;
      });
    }
    try {
      final extracted = await ImageQuantizer.extractFromImageBytes(
        bytes,
        count: _count,
        mode: _mode,
      );
      if (token != _loadToken || !mounted) return;
      setState(() {
        _result = extracted;
        _pins = List<SamplePin>.from(extracted.pins);
        _activeIndex = 0;
        _draggingIndex = null;
        _loading = false;
        _errorMessage = null;
      });
    } catch (_) {
      if (token != _loadToken || !mounted) return;
      setState(() {
        _loading = false;
        _errorMessage = widget.controller.strings.t('toastImageError');
      });
    }
  }

  void _reextractFromDecoded() {
    final res = _result;
    if (res == null) return;
    final pins = ImageQuantizer.extractFromRgba(
      res.rgba,
      res.width,
      res.height,
      count: _count,
      mode: _mode,
    );
    setState(() {
      _pins = List<SamplePin>.from(pins);
      _activeIndex = _pins.isEmpty
          ? 0
          : _activeIndex.clamp(0, _pins.length - 1);
      _draggingIndex = null;
    });
  }

  void _setCount(int nextCount) {
    if (nextCount == _count) return;
    _count = nextCount.clamp(2, 8);
    if (_result != null) {
      _reextractFromDecoded();
    } else {
      setState(() {});
    }
    _triggerLightHaptic();
  }

  void _setMode(ExtractMode nextMode) {
    if (nextMode == _mode) return;
    _mode = nextMode;
    if (_result != null) {
      _reextractFromDecoded();
    } else {
      setState(() {});
    }
    _triggerLightHaptic();
  }

  Future<void> _pickImage(ImageSource source) async {
    try {
      final file = await _picker.pickImage(
        source: source,
        maxWidth: 1600,
        imageQuality: 92,
      );
      if (file == null || !mounted) return;
      final bytes = await file.readAsBytes();
      if (!mounted) return;
      setState(() => _sharedBannerVisible = false);
      await _decodeBytes(bytes);
    } catch (_) {
      if (!mounted) return;
      widget.controller.showToast(
        widget.controller.strings.t('toastImageError'),
      );
    }
  }

  void _handleTakeAnother() {
    if (widget.onRequestLiveCamera != null) {
      widget.onRequestLiveCamera!();
      return;
    }
    _pickImage(ImageSource.camera);
  }

  void _triggerLightHaptic() {
    if (!widget.controller.hapticsEnabled) return;
    HapticFeedback.selectionClick();
  }

  Future<void> _copyHex(String hex) async {
    final norm = ColorEngine.normalizeHex(hex);
    try {
      await Clipboard.setData(ClipboardData(text: norm));
      widget.controller.showToast(
        '${widget.controller.strings.t('toastCopiedHex')}: $norm',
      );
      _triggerLightHaptic();
    } catch (_) {
      widget.controller.showToast(
        widget.controller.strings.t('toastCopyFail'),
      );
    }
  }

  void _applyPaletteToStudio() {
    if (_pins.length < 2) return;
    widget.controller.applyExtractedPins(_pins);
    widget.controller.setActiveTab(0);
    widget.onOpenStudio?.call();
  }

  Future<void> _openHarmonySheet() async {
    if (_pins.isEmpty) return;
    final idx = _activeIndex.clamp(0, _pins.length - 1);
    final sourceHex = ColorEngine.normalizeHex(_pins[idx].hex);
    final s = widget.controller.strings;

    final chosen = await showModalBottomSheet<HarmonyMode>(
      context: context,
      isScrollControlled: true,
      backgroundColor: _kSurface,
      barrierColor: Colors.black.withValues(alpha: 0.72),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero),
      builder: (sheetContext) {
        return _HarmonyPickerSheet(
          sourceHex: sourceHex,
          pinNumber: idx + 1,
          strings: s,
        );
      },
    );

    if (chosen == null || !mounted) return;
    widget.controller.applyHarmonyFromColor(sourceHex, mode: chosen);
    widget.controller.setActiveTab(0);
    widget.onOpenStudio?.call();
  }

  Rect _computeContainRect(double boxW, double boxH, int imgW, int imgH) {
    if (boxW <= 0 || boxH <= 0 || imgW <= 0 || imgH <= 0) {
      return Rect.fromLTWH(0, 0, boxW, boxH);
    }
    final imgAspect = imgW / imgH;
    final boxAspect = boxW / boxH;
    double renderW;
    double renderH;
    double offsetX;
    double offsetY;

    if (imgAspect > boxAspect) {
      renderW = boxW;
      renderH = boxW / imgAspect;
      offsetX = 0;
      offsetY = (boxH - renderH) / 2.0;
    } else {
      renderH = boxH;
      renderW = boxH * imgAspect;
      offsetX = (boxW - renderW) / 2.0;
      offsetY = 0;
    }

    return Rect.fromLTWH(offsetX, offsetY, renderW, renderH);
  }

  void _updatePinFromGlobal(int index, Offset globalPos, Rect imageRect) {
    final res = _result;
    if (res == null || index < 0 || index >= _pins.length) return;
    if (imageRect.width <= 0 || imageRect.height <= 0) return;

    final renderObj = _stageKey.currentContext?.findRenderObject();
    if (renderObj is! RenderBox) return;

    final local = renderObj.globalToLocal(globalPos);
    final nx = ((local.dx - imageRect.left) / imageRect.width).clamp(0.0, 1.0);
    final ny = ((local.dy - imageRect.top) / imageRect.height).clamp(0.0, 1.0);

    final hex = ImageQuantizer.sampleHexAtNormalized(
      res.rgba,
      res.width,
      res.height,
      nx,
      ny,
      radius: 3,
    );

    final updated = List<SamplePin>.from(_pins);
    updated[index] = SamplePin(hex: hex, x: nx, y: ny);
    setState(() {
      _pins = updated;
      _activeIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    final activePin = _pins.isEmpty
        ? null
        : _pins[_activeIndex.clamp(0, _pins.length - 1)];

    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final strings = widget.controller.strings;
        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (_sharedBannerVisible) ...[
                _SharedImageBanner(
                  message: strings.t('extractSharedBanner'),
                  onDismiss: () => setState(() => _sharedBannerVisible = false),
                ),
                const SizedBox(height: 12),
              ],
              _buildPhotoStage(strings),
              const SizedBox(height: 12),
              if (_errorMessage != null) ...[
                _ErrorBanner(
                  message: _errorMessage!,
                  sampleLabel: strings.t('cameraUseSample'),
                  onUseSample: _loadSampleAsset,
                ),
                const SizedBox(height: 12),
              ],
              if (_pins.isNotEmpty) ...[
                Text(
                  strings.t('extractPinHint'),
                  style: const TextStyle(
                    fontFamily: 'PlusJakartaSans',
                    fontSize: 12,
                    color: _kInkMuted,
                    height: 1.35,
                  ),
                ),
                const SizedBox(height: 10),
                if (activePin != null)
                  _ActivePinCard(
                    pinNumber: _activeIndex.clamp(0, _pins.length - 1) + 1,
                    hex: activePin.hex,
                    isDominant: _activeIndex == 0,
                    strings: strings,
                    onCopy: () => _copyHex(activePin.hex),
                  ),
                const SizedBox(height: 10),
                _SwatchStrip(
                  pins: _pins,
                  activeIndex: _activeIndex,
                  strings: strings,
                  onSelect: (index) {
                    setState(() => _activeIndex = index);
                    _triggerLightHaptic();
                  },
                ),
                const SizedBox(height: 14),
              ],
              _buildControlsPanel(strings),
              const SizedBox(height: 16),
              _buildPrimaryActions(strings, activePin),
              const SizedBox(height: 10),
              _buildSecondarySourceRow(strings),
            ],
          ),
        );
      },
    );
  }

  Widget _buildPhotoStage(AppStrings s) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final screenH = MediaQuery.sizeOf(context).height;
        final stageW = constraints.maxWidth;
        final stageH = (screenH * 0.38).clamp(240.0, 380.0);
        final res = _result;

        return Container(
          key: _stageKey,
          width: stageW,
          height: stageH,
          decoration: BoxDecoration(
            color: const Color(0xFF0B0A09),
            border: Border.all(color: _kBorder, width: 1),
          ),
          child: _loading
              ? const Center(
                  child: SizedBox(
                    width: 28,
                    height: 28,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.2,
                      color: _kGold,
                    ),
                  ),
                )
              : res == null
                  ? Center(
                      child: Icon(
                        Icons.image_not_supported_outlined,
                        size: 36,
                        color: _kInkMuted.withValues(alpha: 0.6),
                      ),
                    )
                  : _buildInteractivePhoto(res, stageW, stageH, s),
        );
      },
    );
  }

  Widget _buildInteractivePhoto(
    ExtractedPhotoResult res,
    double stageW,
    double stageH,
    AppStrings s,
  ) {
    final imageRect = _computeContainRect(
      stageW,
      stageH,
      res.width,
      res.height,
    );

    final draggingIdx = _draggingIndex;
    final hasValidDrag =
        draggingIdx != null && draggingIdx >= 0 && draggingIdx < _pins.length;
    final dragPin = hasValidDrag ? _pins[draggingIdx] : null;

    const loupeSize = 112.0;
    const loupeHeightEstimate = loupeSize + 36.0;

    return Stack(
      clipBehavior: Clip.none,
      children: [
        // Exact image mapped to imageRect so normalized pins never drift onto letterbox bars.
        Positioned.fromRect(
          rect: imageRect,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapUp: (details) {
              if (_pins.isEmpty) return;
              final idx = _activeIndex.clamp(0, _pins.length - 1);
              _updatePinFromGlobal(idx, details.globalPosition, imageRect);
              _triggerLightHaptic();
            },
            child: Image.memory(
              res.displayPngBytes,
              fit: BoxFit.fill,
              gaplessPlayback: true,
              filterQuality: FilterQuality.medium,
            ),
          ),
        ),
        // Subtle corner frame tag for demo mode or photo dimensions.
        Positioned(
          bottom: 8,
          right: 8,
          child: IgnorePointer(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              color: _kBg.withValues(alpha: 0.78),
              child: Text(
                widget.demoMode
                    ? 'STUDIO SAMPLE · ${res.width}×${res.height}'
                    : '${res.width}×${res.height}',
                style: const TextStyle(
                  fontFamily: 'Outfit',
                  fontSize: 9.5,
                  fontWeight: FontWeight.w700,
                  color: _kInkMuted,
                  letterSpacing: 0.8,
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
            ),
          ),
        ),
        // Draggable numbered pins mapped strictly inside imageRect.
        for (var i = 0; i < _pins.length; i++)
          _buildPinNode(i, _pins[i], imageRect, s),
        // Precision pixel magnifying loupe rendered above finger while dragging.
        if (hasValidDrag && dragPin != null)
          () {
            final pinX = imageRect.left + dragPin.x * imageRect.width;
            final pinY = imageRect.top + dragPin.y * imageRect.height;
            final showBelow = pinY < loupeHeightEstimate + 14;
            final loupeTop = showBelow
                ? math.min<double>(stageH - loupeHeightEstimate - 4.0, pinY + 30.0)
                : pinY - loupeHeightEstimate - 22.0;
            final loupeLeft = (pinX - loupeSize / 2.0)
                .clamp(6.0, math.max<double>(6.0, stageW - loupeSize - 6.0))
                .toDouble();
            return Positioned(
              left: loupeLeft,
              top: loupeTop,
              child: MagnifierLoupe(
                rgba: res.rgba,
                imageWidth: res.width,
                imageHeight: res.height,
                normalizedX: dragPin.x,
                normalizedY: dragPin.y,
                hex: dragPin.hex,
                size: loupeSize,
                pixelRadius: 6,
                showHexAbove: showBelow,
                pinIndex: draggingIdx + 1,
              ),
            );
          }(),
      ],
    );
  }

  Widget _buildPinNode(
    int index,
    SamplePin pin,
    Rect imageRect,
    AppStrings s,
  ) {
    final cx = imageRect.left + pin.x * imageRect.width;
    final cy = imageRect.top + pin.y * imageRect.height;
    final isActive = index == _activeIndex;
    final isDragging = index == _draggingIndex;
    final normHex = ColorEngine.normalizeHex(pin.hex);
    final rgb = ColorEngine.parseHexColor(normHex);
    final fillColor = rgb == null
        ? _kGold
        : Color.fromARGB(255, rgb[0], rgb[1], rgb[2]);
    final inkHex = ColorEngine.contrastInk(normHex);
    final inkColor = inkHex == '#121110' ? _kBg : _kInk;
    final boxSize = isActive ? 28.0 : 24.0;
    const hitSize = 44.0;

    return Positioned(
      left: cx - hitSize / 2.0,
      top: cy - hitSize / 2.0,
      width: hitSize,
      height: hitSize,
      child: Semantics(
        button: true,
        label: '${s.t('a11ySamplePin')} ${index + 1}, $normHex',
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () {
            setState(() => _activeIndex = index);
            _triggerLightHaptic();
          },
          onPanStart: (details) {
            setState(() {
              _activeIndex = index;
              _draggingIndex = index;
            });
            _updatePinFromGlobal(index, details.globalPosition, imageRect);
            _triggerLightHaptic();
          },
          onPanUpdate: (details) {
            _updatePinFromGlobal(index, details.globalPosition, imageRect);
          },
          onPanEnd: (_) {
            if (mounted) {
              setState(() => _draggingIndex = null);
            }
          },
          onPanCancel: () {
            if (mounted) {
              setState(() => _draggingIndex = null);
            }
          },
          child: Center(
            child: isDragging
                ? Container(
                    width: 18,
                    height: 18,
                    decoration: BoxDecoration(
                      border: Border.all(color: _kGold, width: 1.8),
                    ),
                    child: Center(
                      child: Container(width: 3, height: 3, color: _kInk),
                    ),
                  )
                : Container(
                    width: boxSize,
                    height: boxSize,
                    decoration: BoxDecoration(
                      color: fillColor,
                      border: Border.all(
                        color: isActive ? _kGold : _kInk,
                        width: isActive ? 2.2 : 1.5,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: _kBg.withValues(alpha: 0.92),
                          spreadRadius: 1.2,
                          blurRadius: 0,
                        ),
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.55),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      '${index + 1}',
                      style: TextStyle(
                        fontFamily: 'Outfit',
                        fontSize: isActive ? 12 : 11,
                        fontWeight: FontWeight.w800,
                        color: inkColor,
                        height: 1,
                      ),
                    ),
                  ),
          ),
        ),
      ),
    );
  }

  Widget _buildControlsPanel(AppStrings s) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _kSurface,
        border: Border.all(color: _kBorder, width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                s.t('extractCountLabel').toUpperCase(),
                style: const TextStyle(
                  fontFamily: 'Outfit',
                  fontSize: 10.5,
                  fontWeight: FontWeight.w700,
                  color: _kInkMuted,
                  letterSpacing: 1.2,
                ),
              ),
              const Spacer(),
              Text(
                '$_count',
                style: const TextStyle(
                  fontFamily: 'Outfit',
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: _kGold,
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (var c = 2; c <= 8; c++)
                _PillChip(
                  label: '$c',
                  selected: _count == c,
                  minWidth: 38,
                  onTap: () => _setCount(c),
                ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            s.t('extractModeLabel').toUpperCase(),
            style: const TextStyle(
              fontFamily: 'Outfit',
              fontSize: 10.5,
              fontWeight: FontWeight.w700,
              color: _kInkMuted,
              letterSpacing: 1.2,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: _PillChip(
                  label: s.isEs ? 'Vibrante OKLab' : 'Vibrant OKLab',
                  selected: _mode == ExtractMode.vibrant,
                  onTap: () => _setMode(ExtractMode.vibrant),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _PillChip(
                  label: s.isEs
                      ? 'Canónico Moodinfinite'
                      : 'Canonical Moodinfinite',
                  selected: _mode == ExtractMode.canonical,
                  onTap: () => _setMode(ExtractMode.canonical),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPrimaryActions(
    AppStrings strings,
    SamplePin? activePin,
  ) {
    final canApply = _pins.length >= 2;
    final canHarmony = activePin != null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          height: 50,
          child: FilledButton.icon(
            onPressed: canApply ? _applyPaletteToStudio : null,
            style: FilledButton.styleFrom(
              backgroundColor: _kGold,
              foregroundColor: _kBg,
              disabledBackgroundColor: _kSurfaceAlt,
              disabledForegroundColor: _kInkMuted,
              shape: const StadiumBorder(),
              textStyle: const TextStyle(
                fontFamily: 'Outfit',
                fontSize: 14,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.4,
              ),
            ),
            icon: const Icon(Icons.palette_outlined, size: 19),
            label: Text(
              strings.isEs
                  ? 'Aplicar paleta al Estudio'
                  : 'Apply palette to Studio',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ),
        const SizedBox(height: 10),
        SizedBox(
          height: 48,
          child: FilledButton.icon(
            onPressed: canHarmony ? _openHarmonySheet : null,
            style: FilledButton.styleFrom(
              backgroundColor: _kCobalt,
              foregroundColor: _kInk,
              disabledBackgroundColor: _kSurfaceAlt,
              disabledForegroundColor: _kInkMuted,
              shape: const StadiumBorder(),
              textStyle: const TextStyle(
                fontFamily: 'Outfit',
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.3,
              ),
            ),
            icon: const Icon(Icons.auto_awesome_outlined, size: 18),
            label: Text(
              strings.isEs
                  ? 'Armonía desde este color'
                  : 'Harmony from this color',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSecondarySourceRow(AppStrings strings) {
    return Row(
      children: [
        Expanded(
          child: SizedBox(
            height: 42,
            child: OutlinedButton.icon(
              onPressed: _handleTakeAnother,
              style: OutlinedButton.styleFrom(
                foregroundColor: _kInk,
                side: const BorderSide(color: _kBorder, width: 1.2),
                shape: const StadiumBorder(),
                padding: const EdgeInsets.symmetric(horizontal: 10),
                textStyle: const TextStyle(
                  fontFamily: 'PlusJakartaSans',
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
              icon: const Icon(Icons.photo_camera_outlined, size: 16),
              label: Text(
                strings.isEs ? 'Tomar otra foto' : 'Take another photo',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: SizedBox(
            height: 42,
            child: OutlinedButton.icon(
              onPressed: () => _pickImage(ImageSource.gallery),
              style: OutlinedButton.styleFrom(
                foregroundColor: _kInk,
                side: const BorderSide(color: _kBorder, width: 1.2),
                shape: const StadiumBorder(),
                padding: const EdgeInsets.symmetric(horizontal: 10),
                textStyle: const TextStyle(
                  fontFamily: 'PlusJakartaSans',
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
              icon: const Icon(Icons.photo_library_outlined, size: 16),
              label: Text(
                strings.isEs ? 'Galería' : 'Gallery',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _SharedImageBanner extends StatelessWidget {
  const _SharedImageBanner({required this.message, required this.onDismiss});

  final String message;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 6, 10),
      decoration: BoxDecoration(
        color: _kSurface,
        border: Border.all(color: _kBorder, width: 1),
      ),
      child: Row(
        children: [
          Container(width: 3, height: 28, color: _kCobalt),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(
                fontFamily: 'PlusJakartaSans',
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: _kInk,
                height: 1.3,
              ),
            ),
          ),
          IconButton(
            onPressed: onDismiss,
            icon: const Icon(Icons.close, size: 16, color: _kInkMuted),
            visualDensity: VisualDensity.compact,
          ),
        ],
      ),
    );
  }
}

class _ErrorBanner extends StatelessWidget {
  const _ErrorBanner({
    required this.message,
    required this.sampleLabel,
    required this.onUseSample,
  });

  final String message;
  final String sampleLabel;
  final VoidCallback onUseSample;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: _kSurface,
        border: Border.all(color: _kRose.withValues(alpha: 0.7), width: 1),
      ),
      child: Row(
        children: [
          const Icon(Icons.error_outline, color: _kRose, size: 18),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(
                fontFamily: 'PlusJakartaSans',
                fontSize: 12,
                color: _kInk,
              ),
            ),
          ),
          const SizedBox(width: 8),
          TextButton(
            onPressed: onUseSample,
            style: TextButton.styleFrom(
              foregroundColor: _kGold,
              shape: const StadiumBorder(),
            ),
            child: Text(
              sampleLabel,
              style: const TextStyle(
                fontFamily: 'Outfit',
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ActivePinCard extends StatelessWidget {
  const _ActivePinCard({
    required this.pinNumber,
    required this.hex,
    required this.isDominant,
    required this.strings,
    required this.onCopy,
  });

  final int pinNumber;
  final String hex;
  final bool isDominant;
  final AppStrings strings;
  final VoidCallback onCopy;

  @override
  Widget build(BuildContext context) {
    final norm = ColorEngine.normalizeHex(hex);
    final rgb = ColorEngine.parseHexColor(norm);
    final swatchColor = rgb == null
        ? _kGold
        : Color.fromARGB(255, rgb[0], rgb[1], rgb[2]);
    final inkColor = ColorEngine.contrastInk(norm) == '#121110' ? _kBg : _kInk;

    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: _kSurface,
        border: Border.all(color: _kBorder, width: 1),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: swatchColor,
              border: Border.all(color: _kGold, width: 1.5),
            ),
            alignment: Alignment.center,
            child: Text(
              '$pinNumber',
              style: TextStyle(
                fontFamily: 'Outfit',
                fontSize: 14,
                fontWeight: FontWeight.w800,
                color: inkColor,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      norm,
                      style: const TextStyle(
                        fontFamily: 'Outfit',
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: _kInk,
                        letterSpacing: 0.6,
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    ),
                    if (isDominant) ...[
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          border: Border.all(color: _kGold, width: 0.9),
                        ),
                        child: Text(
                          strings.isEs ? 'DOMINANTE' : 'DOMINANT',
                          style: const TextStyle(
                            fontFamily: 'Outfit',
                            fontSize: 8.5,
                            fontWeight: FontWeight.w800,
                            color: _kGold,
                            letterSpacing: 0.8,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  'OKLCH ${ColorEngine.formatOklch(norm)}',
                  style: const TextStyle(
                    fontFamily: 'PlusJakartaSans',
                    fontSize: 11,
                    color: _kInkMuted,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: onCopy,
            tooltip: strings.copyBtn,
            icon: const Icon(Icons.copy_outlined, size: 18, color: _kInk),
            style: IconButton.styleFrom(
              backgroundColor: _kSurfaceAlt,
              shape: const CircleBorder(),
            ),
          ),
        ],
      ),
    );
  }
}

class _SwatchStrip extends StatelessWidget {
  const _SwatchStrip({
    required this.pins,
    required this.activeIndex,
    required this.strings,
    required this.onSelect,
  });

  final List<SamplePin> pins;
  final int activeIndex;
  final AppStrings strings;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 62,
      decoration: BoxDecoration(
        border: Border.all(color: _kBorder, width: 1),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < pins.length; i++)
            Expanded(
              child: _SwatchStripCell(
                index: i,
                hex: pins[i].hex,
                selected: i == activeIndex,
                label: '${strings.t('a11ySwatch')} ${i + 1}',
                onTap: () => onSelect(i),
              ),
            ),
        ],
      ),
    );
  }
}

class _SwatchStripCell extends StatelessWidget {
  const _SwatchStripCell({
    required this.index,
    required this.hex,
    required this.selected,
    required this.label,
    required this.onTap,
  });

  final int index;
  final String hex;
  final bool selected;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final norm = ColorEngine.normalizeHex(hex);
    final rgb = ColorEngine.parseHexColor(norm);
    final bgColor = rgb == null
        ? _kGold
        : Color.fromARGB(255, rgb[0], rgb[1], rgb[2]);
    final inkColor = ColorEngine.contrastInk(norm) == '#121110' ? _kBg : _kInk;
    final compactHex = norm.replaceFirst('#', '');

    return Semantics(
      button: true,
      selected: selected,
      label: '$label, $norm',
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          decoration: BoxDecoration(
            color: bgColor,
            border: Border(
              bottom: BorderSide(
                color: selected ? _kGold : Colors.transparent,
                width: 4,
              ),
            ),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 6),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '${index + 1}',
                style: TextStyle(
                  fontFamily: 'Outfit',
                  fontSize: 10.5,
                  fontWeight: FontWeight.w800,
                  color: inkColor.withValues(alpha: selected ? 1.0 : 0.78),
                ),
              ),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  compactHex,
                  style: TextStyle(
                    fontFamily: 'Outfit',
                    fontSize: 9.5,
                    fontWeight: FontWeight.w700,
                    color: inkColor,
                    letterSpacing: 0.2,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PillChip extends StatelessWidget {
  const _PillChip({
    required this.label,
    required this.selected,
    required this.onTap,
    this.minWidth,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final double? minWidth;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        constraints: minWidth != null
            ? BoxConstraints(minWidth: minWidth!, minHeight: 34)
            : const BoxConstraints(minHeight: 36),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: selected ? _kGold : _kSurfaceAlt,
          borderRadius: BorderRadius.circular(9999),
          border: Border.all(
            color: selected ? _kGold : _kBorder,
            width: 1,
          ),
        ),
        child: Text(
          label,
          textAlign: TextAlign.center,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontFamily: 'Outfit',
            fontSize: 11.5,
            fontWeight: FontWeight.w700,
            color: selected ? _kBg : _kInk,
            letterSpacing: 0.2,
          ),
        ),
      ),
    );
  }
}

class _HarmonyPickerSheet extends StatelessWidget {
  const _HarmonyPickerSheet({
    required this.sourceHex,
    required this.pinNumber,
    required this.strings,
  });

  final String sourceHex;
  final int pinNumber;
  final AppStrings strings;

  @override
  Widget build(BuildContext context) {
    final rgb = ColorEngine.parseHexColor(sourceHex);
    final seedColor = rgb == null
        ? _kGold
        : Color.fromARGB(255, rgb[0], rgb[1], rgb[2]);
    final maxHeight = MediaQuery.sizeOf(context).height * 0.82;

    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: maxHeight),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(height: 2, color: _kCobalt),
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 16, 12, 12),
              child: Row(
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: seedColor,
                      border: Border.all(color: _kGold, width: 1.5),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          strings.isEs
                              ? 'Armonía desde este color'
                              : 'Harmony from this color',
                          style: const TextStyle(
                            fontFamily: 'Outfit',
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: _kInk,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${strings.isEs ? 'Pin' : 'Pin'} #$pinNumber · $sourceHex · OKLCH ${ColorEngine.formatOklch(sourceHex)}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontFamily: 'PlusJakartaSans',
                            fontSize: 11.5,
                            color: _kInkMuted,
                            fontFeatures: [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close, color: _kInkMuted, size: 20),
                  ),
                ],
              ),
            ),
            const Divider(height: 1, thickness: 1, color: _kBorder),
            Flexible(
              child: ListView.separated(
                shrinkWrap: true,
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
                itemCount: HarmonyMode.values.length,
                separatorBuilder: (_, _) => const SizedBox(height: 8),
                itemBuilder: (context, index) {
                  final mode = HarmonyMode.values[index];
                  final preview = ColorEngine.generatePalette(
                    sourceHex,
                    mode,
                    null,
                  );
                  return _HarmonyModeRow(
                    label: strings.modeLabel(mode),
                    description: strings.modeDesc(mode),
                    colors: preview,
                    onTap: () => Navigator.of(context).pop(mode),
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

class _HarmonyModeRow extends StatelessWidget {
  const _HarmonyModeRow({
    required this.label,
    required this.description,
    required this.colors,
    required this.onTap,
  });

  final String label;
  final String description;
  final List<String> colors;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: _kSurfaceAlt,
      child: InkWell(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            border: Border.all(color: _kBorder, width: 1),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      label,
                      style: const TextStyle(
                        fontFamily: 'Outfit',
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: _kInk,
                      ),
                    ),
                  ),
                  const Icon(
                    Icons.arrow_forward_rounded,
                    size: 16,
                    color: _kGold,
                  ),
                ],
              ),
              const SizedBox(height: 2),
              Text(
                description,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontFamily: 'PlusJakartaSans',
                  fontSize: 11,
                  color: _kInkMuted,
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                height: 24,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final hex in colors)
                      Expanded(
                        child: ColoredBox(
                          color: _colorFromHex(hex),
                        ),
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

  static Color _colorFromHex(String hex) {
    final rgb = ColorEngine.parseHexColor(hex);
    if (rgb == null) return _kGold;
    return Color.fromARGB(255, rgb[0], rgb[1], rgb[2]);
  }
}
