import 'dart:async';
import 'dart:math' as math;

import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../core/color_engine.dart';
import '../core/image_quantizer.dart';
import '../core/models.dart';
import '../l10n/app_strings.dart';
import '../state/palette_controller.dart';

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
const int _kFrameThrottleMs = 125; // ~8 fps live sampling

enum _FallbackReason {
  demo,
  permissionDenied,
  unavailable,
}

/// Live camera eyedropper with throttled YUV420/BGRA sampling, torch toggle,
/// lens flip, freeze/resume stream control, shutter photo capture, and graceful
/// fallback to the bundled studio sample on simulators/desktop/denied devices.
class LiveCameraView extends StatefulWidget {
  const LiveCameraView({
    super.key,
    required this.controller,
    required this.onPhotoCaptured,
    this.onPickGallery,
    this.onUseSamplePhoto,
    this.demoMode = false,
    this.active = true,
  });

  final PaletteController controller;
  final ValueChanged<Uint8List> onPhotoCaptured;
  final VoidCallback? onPickGallery;
  final VoidCallback? onUseSamplePhoto;
  final bool demoMode;
  final bool active;

  @override
  State<LiveCameraView> createState() => _LiveCameraViewState();
}

class _LiveCameraViewState extends State<LiveCameraView>
    with WidgetsBindingObserver {
  CameraController? _cameraController;
  List<CameraDescription> _cameras = const [];
  CameraLensDirection _lensDirection = CameraLensDirection.back;
  FlashMode _flashMode = FlashMode.off;

  bool _initializing = false;
  bool _capturing = false;
  bool _frozen = false;
  bool _isStreaming = false;
  int _lastSampleMs = 0;
  int _cameraEpoch = 0;

  _FallbackReason? _fallbackReason;
  ExtractedPhotoResult? _fallbackSample;
  Offset _fallbackNormPos = const Offset(0.46, 0.31);
  final GlobalKey _fallbackKey = GlobalKey();

  String _centerHex = '#B04E34';
  List<String> _livePalette = const [
    '#155B87',
    '#B04E34',
    '#D8A75D',
    '#4A6B4A',
    '#EFE8DC',
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    if (widget.active) {
      _bootstrap();
    }
  }

  @override
  void didUpdateWidget(covariant LiveCameraView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.active && !widget.active) {
      _disposeCameraController();
    } else if (!oldWidget.active && widget.active) {
      _bootstrap();
    } else if (oldWidget.demoMode != widget.demoMode && widget.active) {
      _bootstrap();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!widget.active || widget.demoMode) return;
    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached) {
      unawaited(_disposeCameraController());
    } else if (state == AppLifecycleState.resumed &&
        _fallbackReason == null &&
        _cameraController == null &&
        !_initializing) {
      unawaited(_initCamera());
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _cameraEpoch += 1;
    final ctrl = _cameraController;
    _cameraController = null;
    if (ctrl != null) {
      unawaited(_safeShutdown(ctrl));
    }
    super.dispose();
  }

  bool get _isMobilePlatform =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  Future<void> _bootstrap() async {
    if (widget.demoMode) {
      await _enterFallback(_FallbackReason.demo);
      return;
    }
    if (!_isMobilePlatform) {
      await _enterFallback(_FallbackReason.unavailable);
      return;
    }
    await _initCamera();
  }

  Future<void> _enterFallback(_FallbackReason reason) async {
    await _disposeCameraController();
    if (!mounted) return;
    setState(() {
      _fallbackReason = reason;
      _initializing = false;
      _flashMode = FlashMode.off;
    });
    if (_fallbackSample == null) {
      await _loadFallbackSample();
    }
  }

  Future<void> _loadFallbackSample() async {
    try {
      final data = await rootBundle.load(_kSampleAsset);
      final bytes = data.buffer.asUint8List(
        data.offsetInBytes,
        data.lengthInBytes,
      );
      final decoded = await ImageQuantizer.extractFromImageBytes(
        bytes,
        count: 5,
        mode: ExtractMode.vibrant,
      );
      if (!mounted) return;
      final sampleHex = ImageQuantizer.sampleHexAtNormalized(
        decoded.rgba,
        decoded.width,
        decoded.height,
        _fallbackNormPos.dx,
        _fallbackNormPos.dy,
        radius: 3,
      );
      final palette = decoded.pins.map((p) => p.hex).toList();
      setState(() {
        _fallbackSample = decoded;
        _centerHex = sampleHex;
        if (palette.length >= 2) {
          _livePalette = palette.take(5).toList();
        }
      });
    } catch (_) {
      // Retain default Arena & Silicio live sample colors.
    }
  }

  Future<void> _initCamera() async {
    final epoch = ++_cameraEpoch;
    if (!mounted) return;

    await _disposeCameraController(bumpEpoch: false);
    if (epoch != _cameraEpoch || !mounted) return;

    setState(() {
      _initializing = true;
      _fallbackReason = null;
      _flashMode = FlashMode.off;
    });

    try {
      final cameras = await availableCameras();
      if (epoch != _cameraEpoch || !mounted) return;
      if (cameras.isEmpty) {
        await _enterFallback(_FallbackReason.unavailable);
        return;
      }

      _cameras = cameras;
      final desc = cameras.firstWhere(
        (c) => c.lensDirection == _lensDirection,
        orElse: () => cameras.first,
      );
      _lensDirection = desc.lensDirection;

      final formatGroup = defaultTargetPlatform == TargetPlatform.iOS
          ? ImageFormatGroup.bgra8888
          : ImageFormatGroup.yuv420;

      final ctrl = CameraController(
        desc,
        ResolutionPreset.medium,
        enableAudio: false,
        imageFormatGroup: formatGroup,
      );

      await ctrl.initialize();
      if (epoch != _cameraEpoch || !mounted) {
        await _safeShutdown(ctrl);
        return;
      }

      _cameraController = ctrl;
      setState(() {
        _initializing = false;
        _fallbackReason = null;
      });

      if (!_frozen) {
        await _startStream(ctrl, desc.sensorOrientation, epoch);
      }
    } on CameraException catch (e) {
      if (epoch != _cameraEpoch || !mounted) return;
      final code = e.code.toLowerCase();
      final denied =
          code.contains('access') ||
          code.contains('permission') ||
          code.contains('denied') ||
          code.contains('restricted');
      await _enterFallback(
        denied ? _FallbackReason.permissionDenied : _FallbackReason.unavailable,
      );
    } on MissingPluginException {
      if (epoch != _cameraEpoch || !mounted) return;
      await _enterFallback(_FallbackReason.unavailable);
    } catch (_) {
      if (epoch != _cameraEpoch || !mounted) return;
      await _enterFallback(_FallbackReason.unavailable);
    }
  }

  Future<void> _startStream(
    CameraController ctrl,
    int sensorOrientation,
    int epoch,
  ) async {
    if (_isStreaming || !ctrl.value.isInitialized) return;
    try {
      _isStreaming = true;
      await ctrl.startImageStream((CameraImage image) {
        if (epoch != _cameraEpoch || !mounted || _frozen || _capturing) {
          return;
        }
        final now = DateTime.now().millisecondsSinceEpoch;
        if (now - _lastSampleMs < _kFrameThrottleMs) return;
        _lastSampleMs = now;

        final sample = _sampleFrame(image, sensorOrientation);
        if (sample == null || !mounted) return;
        if (sample.centerHex != _centerHex ||
            !listEquals(sample.paletteHexes, _livePalette)) {
          setState(() {
            _centerHex = sample.centerHex;
            _livePalette = sample.paletteHexes;
          });
        }
      });
    } catch (_) {
      _isStreaming = false;
    }
  }

  LiveCameraSample? _sampleFrame(CameraImage image, int sensorOrientation) {
    try {
      if (image.format.group == ImageFormatGroup.bgra8888 &&
          image.planes.isNotEmpty) {
        final p = image.planes.first;
        return ImageQuantizer.sampleBgraFrame(
          bytes: p.bytes,
          width: image.width,
          height: image.height,
          bytesPerRow: p.bytesPerRow,
          sensorOrientation: sensorOrientation,
        );
      }
      if (image.planes.length >= 3) {
        final yPlane = image.planes[0];
        final uPlane = image.planes[1];
        final vPlane = image.planes[2];
        return ImageQuantizer.sampleYuv420Frame(
          yPlane: yPlane.bytes,
          uPlane: uPlane.bytes,
          vPlane: vPlane.bytes,
          width: image.width,
          height: image.height,
          yRowStride: yPlane.bytesPerRow,
          uvRowStride: uPlane.bytesPerRow,
          uvPixelStride: uPlane.bytesPerPixel ?? 1,
          sensorOrientation: sensorOrientation,
        );
      }
    } catch (_) {
      return null;
    }
    return null;
  }

  Future<void> _stopStream(CameraController ctrl) async {
    if (!_isStreaming) return;
    _isStreaming = false;
    try {
      if (ctrl.value.isInitialized && ctrl.value.isStreamingImages) {
        await ctrl.stopImageStream();
      }
    } catch (_) {
      // Ignore already-stopped stream states across OEM drivers.
    }
  }

  Future<void> _safeShutdown(CameraController ctrl) async {
    await _stopStream(ctrl);
    try {
      await ctrl.dispose();
    } catch (_) {
      // Ignore disposal races.
    }
  }

  Future<void> _disposeCameraController({bool bumpEpoch = true}) async {
    if (bumpEpoch) _cameraEpoch += 1;
    final ctrl = _cameraController;
    _cameraController = null;
    _isStreaming = false;
    if (ctrl != null) {
      await _safeShutdown(ctrl);
    }
  }

  Future<void> _toggleTorch() async {
    final ctrl = _cameraController;
    if (ctrl == null ||
        !ctrl.value.isInitialized ||
        _lensDirection != CameraLensDirection.back) {
      return;
    }
    final next = _flashMode == FlashMode.torch ? FlashMode.off : FlashMode.torch;
    try {
      await ctrl.setFlashMode(next);
      if (mounted) {
        setState(() => _flashMode = next);
      }
      _hapticSelection();
    } catch (_) {
      // Front or torchless sensors ignore flash changes cleanly.
    }
  }

  Future<void> _flipCamera() async {
    if (_fallbackReason != null || _cameras.length < 2) return;
    final nextDir = _lensDirection == CameraLensDirection.back
        ? CameraLensDirection.front
        : CameraLensDirection.back;
    _lensDirection = nextDir;
    _hapticSelection();
    await _initCamera();
  }

  Future<void> _toggleFreeze() async {
    final nextFrozen = !_frozen;
    setState(() => _frozen = nextFrozen);
    final s = widget.controller.strings;
    widget.controller.showToast(
      s.t(nextFrozen ? 'toastFrozen' : 'toastResumed'),
    );
    _hapticSelection();

    final ctrl = _cameraController;
    if (ctrl != null && ctrl.value.isInitialized) {
      if (nextFrozen) {
        await _stopStream(ctrl);
      } else {
        final orientation = ctrl.description.sensorOrientation;
        await _startStream(ctrl, orientation, _cameraEpoch);
      }
    }
  }

  Future<void> _capturePhoto() async {
    if (_capturing) return;
    final ctrl = _cameraController;

    if (ctrl == null || !ctrl.value.isInitialized) {
      if (widget.onUseSamplePhoto != null) {
        widget.onUseSamplePhoto!();
        return;
      }
      try {
        final data = await rootBundle.load(_kSampleAsset);
        if (!mounted) return;
        widget.onPhotoCaptured(
          data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
        );
      } catch (_) {
        widget.controller.showToast(
          widget.controller.strings.t('toastImageError'),
        );
      }
      return;
    }

    setState(() => _capturing = true);
    _hapticMedium();
    try {
      await _stopStream(ctrl);
      final xFile = await ctrl.takePicture();
      final bytes = await xFile.readAsBytes();
      if (!mounted) return;
      setState(() => _capturing = false);
      widget.onPhotoCaptured(bytes);
    } catch (_) {
      if (!mounted) return;
      setState(() => _capturing = false);
      widget.controller.showToast(
        widget.controller.strings.t('toastImageError'),
      );
      if (!_frozen && _cameraController != null) {
        await _startStream(
          _cameraController!,
          _cameraController!.description.sensorOrientation,
          _cameraEpoch,
        );
      }
    }
  }

  void _applyLivePalette() {
    if (_livePalette.length < 2) return;
    final count = _livePalette.length;
    final pins = List<SamplePin>.generate(count, (i) {
      final nx = count == 1 ? 0.5 : (i / (count - 1)).clamp(0.08, 0.92);
      return SamplePin(hex: _livePalette[i], x: nx, y: 0.5);
    });
    widget.controller.applyExtractedPins(pins);
    widget.controller.setActiveTab(0);
  }

  void _addCenterColor() {
    widget.controller.addSwatch(hex: _centerHex);
    widget.controller.showToast(
      '${widget.controller.strings.t('addColorTitle')}: $_centerHex',
    );
    _hapticSelection();
  }

  Future<void> _copyHex(String hex) async {
    final norm = ColorEngine.normalizeHex(hex);
    try {
      await Clipboard.setData(ClipboardData(text: norm));
      widget.controller.showToast(
        '${widget.controller.strings.t('toastCopiedHex')}: $norm',
      );
      _hapticSelection();
    } catch (_) {
      widget.controller.showToast(
        widget.controller.strings.t('toastCopyFail'),
      );
    }
  }

  void _updateFallbackSampleAtGlobal(Offset globalPos, Rect imageRect) {
    final res = _fallbackSample;
    if (res == null || imageRect.width <= 0 || imageRect.height <= 0) return;
    final box = _fallbackKey.currentContext?.findRenderObject();
    if (box is! RenderBox) return;
    final local = box.globalToLocal(globalPos);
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
    setState(() {
      _fallbackNormPos = Offset(nx, ny);
      _centerHex = hex;
    });
  }

  void _hapticSelection() {
    if (!widget.controller.hapticsEnabled) return;
    HapticFeedback.selectionClick();
  }

  void _hapticMedium() {
    if (!widget.controller.hapticsEnabled) return;
    HapticFeedback.mediumImpact();
  }

  Rect _computeCoverImageRect(double boxW, double boxH, int imgW, int imgH) {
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
      renderH = boxH;
      renderW = boxH * imgAspect;
      offsetX = (boxW - renderW) / 2.0;
      offsetY = 0;
    } else {
      renderW = boxW;
      renderH = boxW / imgAspect;
      offsetX = 0;
      offsetY = (boxH - renderH) / 2.0;
    }
    return Rect.fromLTWH(offsetX, offsetY, renderW, renderH);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final s = widget.controller.strings;
        return ColoredBox(
          color: _kBg,
          child: Column(
            children: [
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
                  child: Container(
                    decoration: BoxDecoration(
                      color: const Color(0xFF0A0908),
                      border: Border.all(color: _kBorder, width: 1),
                    ),
                    clipBehavior: Clip.hardEdge,
                    child: _buildViewfinderStack(s),
                  ),
                ),
              ),
              _buildBottomDock(s),
            ],
          ),
        );
      },
    );
  }

  Widget _buildViewfinderStack(AppStrings s) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final w = constraints.maxWidth;
        final h = constraints.maxHeight;
        final ctrl = _cameraController;
        final isLive =
            _fallbackReason == null && ctrl != null && ctrl.value.isInitialized;
        final sampleRes = _fallbackSample;
        final coverRect = sampleRes != null
            ? _computeCoverImageRect(w, h, sampleRes.width, sampleRes.height)
            : Rect.fromLTWH(0, 0, w, h);

        final reticleCenter = isLive || _fallbackReason == null
            ? Offset(w / 2.0, h / 2.0)
            : Offset(
                (coverRect.left + _fallbackNormPos.dx * coverRect.width).clamp(
                  28.0,
                  math.max(28.0, w - 28.0),
                ),
                (coverRect.top + _fallbackNormPos.dy * coverRect.height).clamp(
                  76.0,
                  math.max(76.0, h - 76.0),
                ),
              );

        return Stack(
          key: _fallbackKey,
          fit: StackFit.expand,
          children: [
            if (_initializing)
              const Center(
                child: SizedBox(
                  width: 30,
                  height: 30,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.2,
                    color: _kGold,
                  ),
                ),
              )
            else if (isLive)
              _buildLivePreview(ctrl)
            else
              _buildFallbackBackdrop(sampleRes, coverRect),

            // Top translucent control rail.
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: Container(
                padding: const EdgeInsets.fromLTRB(10, 10, 10, 10),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      _kBg.withValues(alpha: 0.84),
                      _kBg.withValues(alpha: 0.0),
                    ],
                  ),
                ),
                child: Row(
                  children: [
                    _ViewfinderPillIcon(
                      icon: _flashMode == FlashMode.torch
                          ? Icons.flash_on_rounded
                          : Icons.flash_off_rounded,
                      tooltip: s.t('cameraTorch'),
                      active: _flashMode == FlashMode.torch,
                      enabled:
                          isLive && _lensDirection == CameraLensDirection.back,
                      onTap: _toggleTorch,
                    ),
                    const SizedBox(width: 8),
                    _ViewfinderPillIcon(
                      icon: Icons.cameraswitch_outlined,
                      tooltip: s.t('cameraFlip'),
                      enabled: isLive && _cameras.length > 1,
                      onTap: _flipCamera,
                    ),
                    const Spacer(),
                    if (widget.demoMode)
                      Container(
                        margin: const EdgeInsets.only(right: 8),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: _kBg.withValues(alpha: 0.72),
                          border: Border.all(
                            color: _kGold.withValues(alpha: 0.7),
                            width: 1,
                          ),
                        ),
                        child: const Text(
                          'STUDIO',
                          style: TextStyle(
                            fontFamily: 'Outfit',
                            fontSize: 9,
                            fontWeight: FontWeight.w800,
                            color: _kGold,
                            letterSpacing: 1.0,
                          ),
                        ),
                      ),
                    _FreezePill(
                      frozen: _frozen,
                      label: _frozen ? s.cameraResume : s.cameraFreeze,
                      onTap: _toggleFreeze,
                    ),
                  ],
                ),
              ),
            ),

            // Architectural center crosshair reticle (ignores pointer so drags pass cleanly).
            Positioned(
              left: reticleCenter.dx - 24,
              top: reticleCenter.dy - 24,
              child: IgnorePointer(
                child: _CrosshairReticle(hex: _centerHex, frozen: _frozen),
              ),
            ),
            // Live HEX/OKLCH readout pill clamped inside viewfinder bounds.
            Positioned(
              left: (reticleCenter.dx - 76.0)
                  .clamp(8.0, math.max<double>(8.0, w - 160.0))
                  .toDouble(),
              top: (reticleCenter.dy + 32.0)
                  .clamp(56.0, math.max<double>(56.0, h - 54.0))
                  .toDouble(),
              width: 152,
              child: Center(
                child: GestureDetector(
                  onTap: () => _copyHex(_centerHex),
                  child: _LiveCenterReadout(hex: _centerHex),
                ),
              ),
            ),

            // Fallback info / permission banner (hidden in clean demoMode screenshots).
            if (_fallbackReason != null &&
                _fallbackReason != _FallbackReason.demo)
              Positioned(
                left: 12,
                right: 12,
                bottom: 12,
                child: _FallbackBanner(
                  reason: _fallbackReason!,
                  strings: s,
                  onUseSample: widget.onUseSamplePhoto ?? _capturePhoto,
                  onPickGallery: widget.onPickGallery,
                  onRetryCamera: _isMobilePlatform ? _initCamera : null,
                ),
              ),
          ],
        );
      },
    );
  }

  Widget _buildLivePreview(CameraController ctrl) {
    final previewSize = ctrl.value.previewSize;
    final previewW = previewSize != null ? previewSize.height : 720.0;
    final previewH = previewSize != null ? previewSize.width : 1280.0;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (details) async {
        final box = _fallbackKey.currentContext?.findRenderObject();
        if (box is! RenderBox) return;
        final local = box.globalToLocal(details.globalPosition);
        final nx = (local.dx / box.size.width).clamp(0.0, 1.0);
        final ny = (local.dy / box.size.height).clamp(0.0, 1.0);
        try {
          await ctrl.setFocusPoint(Offset(nx, ny));
          await ctrl.setExposurePoint(Offset(nx, ny));
        } catch (_) {
          // Best-effort focus/exposure across hardware variants.
        }
      },
      child: FittedBox(
        fit: BoxFit.cover,
        child: SizedBox(
          width: previewW,
          height: previewH,
          child: CameraPreview(ctrl),
        ),
      ),
    );
  }

  Widget _buildFallbackBackdrop(
    ExtractedPhotoResult? sampleRes,
    Rect coverRect,
  ) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (details) {
        if (_frozen) return;
        _updateFallbackSampleAtGlobal(details.globalPosition, coverRect);
        _hapticSelection();
      },
      onPanUpdate: (details) {
        if (_frozen) return;
        _updateFallbackSampleAtGlobal(details.globalPosition, coverRect);
      },
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (sampleRes != null)
            Positioned.fromRect(
              rect: coverRect,
              child: Image.memory(
                sampleRes.displayPngBytes,
                fit: BoxFit.fill,
                gaplessPlayback: true,
              ),
            )
          else
            Image.asset(
              _kSampleAsset,
              fit: BoxFit.cover,
            ),
          // Subtle architectural dim scrim for crisp HUD contrast.
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  _kBg.withValues(alpha: 0.28),
                  Colors.transparent,
                  _kBg.withValues(alpha: 0.45),
                ],
                stops: const [0.0, 0.45, 1.0],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBottomDock(AppStrings s) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 14),
      decoration: const BoxDecoration(
        color: _kBg,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Live 5-color strip.
          Container(
            height: 44,
            decoration: BoxDecoration(
              border: Border.all(color: _kBorder, width: 1),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final hex in _livePalette)
                  Expanded(
                    child: _LiveStripCell(
                      hex: hex,
                      onTap: () => _copyHex(hex),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          // Shutter + quick live actions row.
          Row(
            children: [
              Expanded(
                child: _DockActionPill(
                  icon: Icons.add,
                  label: s.isEs ? 'Agregar color' : 'Add color',
                  accentColor: _kInk,
                  onTap: _addCenterColor,
                ),
              ),
              const SizedBox(width: 10),
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _ShutterButton(
                    capturing: _capturing,
                    tooltip: s.cameraCapture,
                    onTap: _capturePhoto,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    s.cameraCapture,
                    style: const TextStyle(
                      fontFamily: 'Outfit',
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                      color: _kInk,
                      letterSpacing: 0.3,
                    ),
                  ),
                ],
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _DockActionPill(
                  icon: Icons.palette_outlined,
                  label: s.isEs ? 'Usar paleta' : 'Use palette',
                  accentColor: _kGold,
                  onTap: _applyLivePalette,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CrosshairReticle extends StatelessWidget {
  const _CrosshairReticle({required this.hex, required this.frozen});

  final String hex;
  final bool frozen;

  @override
  Widget build(BuildContext context) {
    final norm = ColorEngine.normalizeHex(hex);
    final rgb = ColorEngine.parseHexColor(norm);
    final sampleColor = rgb == null
        ? _kGold
        : Color.fromARGB(255, rgb[0], rgb[1], rgb[2]);

    return SizedBox(
      width: 48,
      height: 48,
      child: CustomPaint(
        painter: _ReticleFramePainter(
          accentColor: frozen ? _kCobalt : _kGold,
        ),
        child: Center(
          child: Container(
            width: 18,
            height: 18,
            decoration: BoxDecoration(
              color: sampleColor,
              border: Border.all(color: _kInk, width: 1.4),
              boxShadow: [
                BoxShadow(
                  color: _kBg.withValues(alpha: 0.9),
                  spreadRadius: 1,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ReticleFramePainter extends CustomPainter {
  const _ReticleFramePainter({required this.accentColor});

  final Color accentColor;

  @override
  void paint(Canvas canvas, Size size) {
    const corner = 11.0;
    final shadowPaint = Paint()
      ..color = _kBg.withValues(alpha: 0.85)
      ..strokeWidth = 3.2
      ..style = PaintingStyle.stroke;
    final linePaint = Paint()
      ..color = accentColor
      ..strokeWidth = 1.6
      ..style = PaintingStyle.stroke;

    void drawBrackets(Paint p) {
      // Top-left
      canvas.drawLine(const Offset(1, corner), const Offset(1, 1), p);
      canvas.drawLine(const Offset(1, 1), const Offset(corner, 1), p);
      // Top-right
      canvas.drawLine(
        Offset(size.width - corner, 1),
        Offset(size.width - 1, 1),
        p,
      );
      canvas.drawLine(
        Offset(size.width - 1, 1),
        Offset(size.width - 1, corner),
        p,
      );
      // Bottom-left
      canvas.drawLine(
        Offset(1, size.height - corner),
        Offset(1, size.height - 1),
        p,
      );
      canvas.drawLine(
        Offset(1, size.height - 1),
        Offset(corner, size.height - 1),
        p,
      );
      // Bottom-right
      canvas.drawLine(
        Offset(size.width - corner, size.height - 1),
        Offset(size.width - 1, size.height - 1),
        p,
      );
      canvas.drawLine(
        Offset(size.width - 1, size.height - corner),
        Offset(size.width - 1, size.height - 1),
        p,
      );
    }

    drawBrackets(shadowPaint);
    drawBrackets(linePaint);
  }

  @override
  bool shouldRepaint(covariant _ReticleFramePainter oldDelegate) {
    return oldDelegate.accentColor != accentColor;
  }
}

class _LiveCenterReadout extends StatelessWidget {
  const _LiveCenterReadout({required this.hex});

  final String hex;

  @override
  Widget build(BuildContext context) {
    final norm = ColorEngine.normalizeHex(hex);
    final rgb = ColorEngine.parseHexColor(norm);
    final swatch = rgb == null
        ? _kGold
        : Color.fromARGB(255, rgb[0], rgb[1], rgb[2]);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: _kBg.withValues(alpha: 0.86),
        borderRadius: BorderRadius.circular(9999),
        border: Border.all(color: _kBorder, width: 1),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 9,
                height: 9,
                decoration: BoxDecoration(
                  color: swatch,
                  border: Border.all(
                    color: _kInk.withValues(alpha: 0.5),
                    width: 0.6,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Text(
                norm,
                style: const TextStyle(
                  fontFamily: 'Outfit',
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: _kInk,
                  letterSpacing: 0.6,
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
          const SizedBox(height: 1),
          Text(
            ColorEngine.formatOklch(norm),
            style: const TextStyle(
              fontFamily: 'PlusJakartaSans',
              fontSize: 9.5,
              color: _kInkMuted,
              fontFeatures: [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}

class _ViewfinderPillIcon extends StatelessWidget {
  const _ViewfinderPillIcon({
    required this.icon,
    required this.tooltip,
    required this.onTap,
    this.active = false,
    this.enabled = true,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;
  final bool active;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: GestureDetector(
        onTap: enabled ? onTap : null,
        child: Opacity(
          opacity: enabled ? 1.0 : 0.42,
          child: Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: active ? _kGold : _kBg.withValues(alpha: 0.72),
              shape: BoxShape.circle,
              border: Border.all(
                color: active ? _kGold : _kBorder,
                width: 1,
              ),
            ),
            child: Icon(
              icon,
              size: 18,
              color: active ? _kBg : _kInk,
            ),
          ),
        ),
      ),
    );
  }
}

class _FreezePill extends StatelessWidget {
  const _FreezePill({
    required this.frozen,
    required this.label,
    required this.onTap,
  });

  final bool frozen;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 36,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: frozen ? _kCobalt : _kBg.withValues(alpha: 0.76),
          borderRadius: BorderRadius.circular(9999),
          border: Border.all(
            color: frozen ? _kCobalt : _kBorder,
            width: 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 7,
              height: 7,
              decoration: BoxDecoration(
                color: frozen ? _kInk : _kGold,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: const TextStyle(
                fontFamily: 'Outfit',
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                color: _kInk,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ShutterButton extends StatelessWidget {
  const _ShutterButton({
    required this.capturing,
    required this.tooltip,
    required this.onTap,
  });

  final bool capturing;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: tooltip,
      child: GestureDetector(
        onTap: capturing ? null : onTap,
        child: Container(
          width: 68,
          height: 68,
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: _kGold, width: 3),
            color: _kBg.withValues(alpha: 0.6),
          ),
          child: Container(
            decoration: const BoxDecoration(
              color: _kInk,
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: capturing
                ? const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.2,
                      color: _kBg,
                    ),
                  )
                : const Icon(
                    Icons.camera_alt_outlined,
                    size: 24,
                    color: _kBg,
                  ),
          ),
        ),
      ),
    );
  }
}

class _DockActionPill extends StatelessWidget {
  const _DockActionPill({
    required this.icon,
    required this.label,
    required this.accentColor,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color accentColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 44,
        padding: const EdgeInsets.symmetric(horizontal: 10),
        decoration: BoxDecoration(
          color: _kSurface,
          borderRadius: BorderRadius.circular(9999),
          border: Border.all(color: _kBorder, width: 1),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 16, color: accentColor),
            const SizedBox(width: 5),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontFamily: 'Outfit',
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: accentColor,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LiveStripCell extends StatelessWidget {
  const _LiveStripCell({required this.hex, required this.onTap});

  final String hex;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final norm = ColorEngine.normalizeHex(hex);
    final rgb = ColorEngine.parseHexColor(norm);
    final bg = rgb == null
        ? _kGold
        : Color.fromARGB(255, rgb[0], rgb[1], rgb[2]);
    final ink = ColorEngine.contrastInk(norm) == '#121110' ? _kBg : _kInk;

    return GestureDetector(
      onTap: onTap,
      child: ColoredBox(
        color: bg,
        child: Center(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 3),
              child: Text(
                norm.replaceFirst('#', ''),
                style: TextStyle(
                  fontFamily: 'Outfit',
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  color: ink,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _FallbackBanner extends StatelessWidget {
  const _FallbackBanner({
    required this.reason,
    required this.strings,
    required this.onUseSample,
    this.onPickGallery,
    this.onRetryCamera,
  });

  final _FallbackReason reason;
  final AppStrings strings;
  final VoidCallback onUseSample;
  final VoidCallback? onPickGallery;
  final VoidCallback? onRetryCamera;

  @override
  Widget build(BuildContext context) {
    final isPermission = reason == _FallbackReason.permissionDenied;
    final topColor = isPermission ? _kRose : _kGold;
    final message = isPermission
        ? strings.cameraNoPermission
        : strings.cameraUnavailable;

    return Container(
      decoration: BoxDecoration(
        color: _kSurface.withValues(alpha: 0.94),
        border: Border.all(color: _kBorder, width: 1),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(height: 2, color: topColor),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      isPermission
                          ? Icons.no_photography_outlined
                          : Icons.videocam_off_outlined,
                      size: 18,
                      color: topColor,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        message,
                        style: const TextStyle(
                          fontFamily: 'PlusJakartaSans',
                          fontSize: 11.5,
                          color: _kInk,
                          height: 1.35,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    _MiniBannerPill(
                      label: strings.isEs
                          ? 'Probar con foto de estudio'
                          : 'Try studio sample',
                      filled: true,
                      onTap: onUseSample,
                    ),
                    if (onPickGallery != null)
                      _MiniBannerPill(
                        label: strings.cameraPickPhoto,
                        filled: false,
                        onTap: onPickGallery!,
                      ),
                    if (onRetryCamera != null)
                      _MiniBannerPill(
                        label: strings.isEs
                            ? 'Reintentar cámara'
                            : 'Retry camera',
                        filled: false,
                        onTap: onRetryCamera!,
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
}

class _MiniBannerPill extends StatelessWidget {
  const _MiniBannerPill({
    required this.label,
    required this.filled,
    required this.onTap,
  });

  final String label;
  final bool filled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: filled ? _kGold : _kSurfaceAlt,
          borderRadius: BorderRadius.circular(9999),
          border: Border.all(
            color: filled ? _kGold : _kBorder,
            width: 1,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontFamily: 'Outfit',
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: filled ? _kBg : _kInk,
          ),
        ),
      ),
    );
  }
}
