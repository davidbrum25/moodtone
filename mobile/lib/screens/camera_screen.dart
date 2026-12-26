import 'dart:io';

import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/app_strings.dart';
import '../state/palette_controller.dart';
import '../widgets/live_camera_view.dart';
import '../widgets/photo_extractor_view.dart';

// Arena & Silicio v1.2 local visual tokens
const Color _kBg = Color(0xFF121110);
const Color _kSurface = Color(0xFF1E1B17);
const Color _kBorder = Color(0xFF2E2A24);
const Color _kInkMuted = Color(0xFFA8A095);
const Color _kGold = Color(0xFFD4A359);

const String _kSampleAsset = 'assets/branding/sample_studio.png';

/// Unified Capture screen hosting the Live Camera eyedropper and the Photo /
/// Gallery palette extractor, including automatic consumption of Android Share
/// Target images from [PaletteController.pendingSharedImagePath].
class CameraScreen extends StatefulWidget {
  const CameraScreen({
    super.key,
    required this.controller,
    this.demoMode = false,
    this.startInPhotoMode = false,
  });

  final PaletteController controller;
  final bool demoMode;
  final bool startInPhotoMode;

  @override
  State<CameraScreen> createState() => _CameraScreenState();
}

class _CameraScreenState extends State<CameraScreen> {
  final ImagePicker _picker = ImagePicker();

  late bool _inPhotoMode;
  Uint8List? _photoBytes;
  String? _photoPath;
  bool _showSharedBanner = false;
  bool _consumingShared = false;

  @override
  void initState() {
    super.initState();
    _inPhotoMode = widget.startInPhotoMode;
    widget.controller.addListener(_onControllerChanged);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _checkPendingSharedImage();
    });
  }

  @override
  void didUpdateWidget(covariant CameraScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_onControllerChanged);
      widget.controller.addListener(_onControllerChanged);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _checkPendingSharedImage();
      });
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onControllerChanged);
    super.dispose();
  }

  void _onControllerChanged() {
    if (!mounted) return;
    if (widget.controller.pendingSharedImagePath != null) {
      _checkPendingSharedImage();
    }
  }

  Future<void> _checkPendingSharedImage() async {
    if (_consumingShared) return;
    if (widget.controller.pendingSharedImagePath == null) return;
    _consumingShared = true;
    try {
      final path = widget.controller.consumePendingSharedImage();
      if (path == null || path.isEmpty || !mounted) return;

      Uint8List? bytes;
      try {
        final file = File(path);
        if (await file.exists()) {
          bytes = await file.readAsBytes();
        }
      } catch (_) {
        bytes = null;
      }

      if (!mounted) return;
      if (bytes != null && bytes.isNotEmpty) {
        setState(() {
          _photoBytes = bytes;
          _photoPath = null;
          _showSharedBanner = true;
          _inPhotoMode = true;
        });
      } else {
        setState(() {
          _photoBytes = null;
          _photoPath = path;
          _showSharedBanner = true;
          _inPhotoMode = true;
        });
      }
    } finally {
      _consumingShared = false;
    }
  }

  void _handlePhotoCaptured(Uint8List bytes) {
    if (!mounted) return;
    setState(() {
      _photoBytes = bytes;
      _photoPath = null;
      _showSharedBanner = false;
      _inPhotoMode = true;
    });
  }

  Future<void> _handlePickGallery() async {
    try {
      final picked = await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1600,
        imageQuality: 92,
      );
      if (picked == null || !mounted) return;
      final bytes = await picked.readAsBytes();
      if (!mounted) return;
      setState(() {
        _photoBytes = bytes;
        _photoPath = null;
        _showSharedBanner = false;
        _inPhotoMode = true;
      });
    } catch (_) {
      if (!mounted) return;
      widget.controller.showToast(
        widget.controller.strings.t('toastImageError'),
      );
    }
  }

  Future<void> _handleUseSamplePhoto() async {
    try {
      final data = await rootBundle.load(_kSampleAsset);
      if (!mounted) return;
      setState(() {
        _photoBytes = data.buffer.asUint8List(
          data.offsetInBytes,
          data.lengthInBytes,
        );
        _photoPath = null;
        _showSharedBanner = false;
        _inPhotoMode = true;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _photoBytes = null;
        _photoPath = null;
        _showSharedBanner = false;
        _inPhotoMode = true;
      });
    }
  }

  void _setMode(bool photoMode) {
    if (_inPhotoMode == photoMode) return;
    setState(() => _inPhotoMode = photoMode);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final s = widget.controller.strings;
        return ColoredBox(
          color: _kBg,
          child: SafeArea(
            bottom: false,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
                  child: _ModeSwitcherRail(
                    inPhotoMode: _inPhotoMode,
                    strings: s,
                    onSelectLive: () => _setMode(false),
                    onSelectPhoto: () => _setMode(true),
                  ),
                ),
                Expanded(
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 220),
                    switchInCurve: Curves.easeOutCubic,
                    switchOutCurve: Curves.easeInCubic,
                    child: _inPhotoMode
                        ? PhotoExtractorView(
                            key: const ValueKey('capture-photo-view'),
                            controller: widget.controller,
                            initialImageBytes: _photoBytes,
                            initialImagePath: _photoPath,
                            showSharedBanner: _showSharedBanner,
                            demoMode: widget.demoMode,
                            onRequestLiveCamera: () => _setMode(false),
                          )
                        : LiveCameraView(
                            key: const ValueKey('capture-live-view'),
                            controller: widget.controller,
                            demoMode: widget.demoMode,
                            active: !_inPhotoMode,
                            onPhotoCaptured: _handlePhotoCaptured,
                            onPickGallery: _handlePickGallery,
                            onUseSamplePhoto: _handleUseSamplePhoto,
                          ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _ModeSwitcherRail extends StatelessWidget {
  const _ModeSwitcherRail({
    required this.inPhotoMode,
    required this.strings,
    required this.onSelectLive,
    required this.onSelectPhoto,
  });

  final bool inPhotoMode;
  final AppStrings strings;
  final VoidCallback onSelectLive;
  final VoidCallback onSelectPhoto;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: _kSurface,
        borderRadius: BorderRadius.circular(9999),
        border: Border.all(color: _kBorder, width: 1),
      ),
      child: Row(
        children: [
          Expanded(
            child: _RailPill(
              icon: Icons.camera_alt_outlined,
              label: strings.t('captureTabLive'),
              selected: !inPhotoMode,
              onTap: onSelectLive,
            ),
          ),
          Expanded(
            child: _RailPill(
              icon: Icons.photo_outlined,
              label: strings.t('captureTabPhoto'),
              selected: inPhotoMode,
              onTap: onSelectPhoto,
            ),
          ),
        ],
      ),
    );
  }
}

class _RailPill extends StatelessWidget {
  const _RailPill({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          height: 36,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          decoration: BoxDecoration(
            color: selected ? _kGold : Colors.transparent,
            borderRadius: BorderRadius.circular(9999),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 15,
                color: selected ? _kBg : _kInkMuted,
              ),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: 'Outfit',
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: selected ? _kBg : _kInkMuted,
                    letterSpacing: 0.2,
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
