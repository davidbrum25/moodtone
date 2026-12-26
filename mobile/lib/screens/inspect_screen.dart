import 'package:material_ui/material_ui.dart';

import '../platform/native_bridge.dart';
import '../state/palette_controller.dart';
import '../widgets/contrast_matrix_view.dart';
import '../widgets/cvd_simulator_view.dart';
import '../widgets/preview_mockups_view.dart';
import '../widgets/tonal_ramp_view.dart';

// Local Arena & Silicio v1.2 tokens
const Color _asBg = Color(0xFF121110);
const Color _asSurface = Color(0xFF1E1B17);
const Color _asBorder = Color(0xFF2E2A24);
const Color _asInk = Color(0xFFF4F1EA);
const Color _asInkMuted = Color(0xFFB5AEA1);
const Color _asGold = Color(0xFFD4A359);

const String _fontDisplay = 'Outfit';
const String _fontBody = 'PlusJakartaSans';

/// Laboratorio screen hosting Contrast (WCAG + APCA), Mockups, CVD, and Tonal Ramp.
class InspectScreen extends StatefulWidget {
  const InspectScreen({
    super.key,
    required this.controller,
    this.initialSubTab = 0,
  });

  final PaletteController controller;
  final int initialSubTab;

  @override
  State<InspectScreen> createState() => _InspectScreenState();
}

class _InspectScreenState extends State<InspectScreen> {
  late int _subTab;

  @override
  void initState() {
    super.initState();
    _subTab = widget.initialSubTab.clamp(0, 3);
  }

  @override
  void didUpdateWidget(covariant InspectScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialSubTab != widget.initialSubTab) {
      _subTab = widget.initialSubTab.clamp(0, 3);
    }
  }

  String _eyebrow(bool isEs) {
    switch (_subTab) {
      case 0:
        return isEs ? 'WCAG 2.1 · APCA LC' : 'WCAG 2.1 · APCA LC';
      case 1:
        return isEs ? 'APLICACIÓN REAL' : 'REAL-WORLD CONTEXT';
      case 2:
        return isEs ? 'VIÉNOT 1999 · OKLAB ΔE' : 'VIÉNOT 1999 · OKLAB ΔE';
      default:
        return isEs ? 'ESCALA OKLCH 100–900' : 'OKLCH RAMP 100–900';
    }
  }

  String _heading(bool isEs) {
    switch (_subTab) {
      case 0:
        return isEs ? 'Contraste' : 'Contrast';
      case 1:
        return isEs ? 'Vista previa' : 'Preview';
      case 2:
        return isEs ? 'Daltonismo' : 'CVD Simulation';
      default:
        return isEs ? 'Rampa tonal' : 'Tonal ramp';
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final s = widget.controller.strings;
        final tabs = <String>[
          s.isEs ? 'Contraste' : 'Contrast',
          s.isEs ? 'Vista previa' : 'Preview',
          s.isEs ? 'Daltonismo' : 'CVD',
          s.isEs ? 'Rampa tonal' : 'Tonal ramp',
        ];

        return ColoredBox(
          color: _asBg,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Editorial header
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(width: 7, height: 7, color: _asGold),
                        const SizedBox(width: 8),
                        Text(
                          _eyebrow(s.isEs),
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
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        Expanded(
                          child: Text(
                            _heading(s.isEs),
                            style: const TextStyle(
                              fontFamily: _fontDisplay,
                              fontSize: 26,
                              fontWeight: FontWeight.w900,
                              letterSpacing: -0.6,
                              color: _asInk,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        Text(
                          widget.controller.palette.name.trim().isEmpty
                              ? s.t('paletteNamePlaceholder')
                              : widget.controller.palette.name.trim(),
                          style: const TextStyle(
                            fontFamily: _fontBody,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: _asInkMuted,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              // Scrollable sub-tab pills (9999px)
              Container(
                padding: const EdgeInsets.only(bottom: 12),
                decoration: const BoxDecoration(
                  border: Border(bottom: BorderSide(color: _asBorder)),
                ),
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Row(
                    children: [
                      for (var i = 0; i < tabs.length; i++) ...[
                        GestureDetector(
                          onTap: () {
                            if (_subTab == i) return;
                            setState(() => _subTab = i);
                            NativeBridge.instance.hapticLight();
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 15,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: _subTab == i ? _asGold : _asSurface,
                              borderRadius: BorderRadius.circular(9999),
                              border: Border.all(
                                color: _subTab == i ? _asGold : _asBorder,
                              ),
                            ),
                            child: Text(
                              tabs[i],
                              style: TextStyle(
                                fontFamily: _fontBody,
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: _subTab == i ? _asBg : _asInk,
                              ),
                            ),
                          ),
                        ),
                        if (i < tabs.length - 1) const SizedBox(width: 8),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 10),

              // Sub-view content
              Expanded(
                child: IndexedStack(
                  index: _subTab,
                  children: [
                    ContrastMatrixView(controller: widget.controller),
                    PreviewMockupsView(controller: widget.controller),
                    CvdSimulatorView(controller: widget.controller),
                    TonalRampView(controller: widget.controller),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
