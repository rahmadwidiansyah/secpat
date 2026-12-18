import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../presence/presentation/presence_control_style.dart';

/// Slide-to-confirm control. Dragging the thumb past 65% of the track, or
/// simply tapping it, runs [onConfirmed] exactly once per gesture.
class SlideActionDock extends StatefulWidget {
  const SlideActionDock({
    super.key,
    required this.label,
    required this.icon,
    required this.onConfirmed,
    required this.semanticsLabel,
    this.enabled = true,
  });

  final String label;
  final IconData icon;
  final VoidCallback onConfirmed;
  final String semanticsLabel;
  final bool enabled;

  static const thumbKey = ValueKey('slide-dock-thumb');
  static const double _thumbSize = 44;
  static const double _padding = 4;

  @override
  State<SlideActionDock> createState() => _SlideActionDockState();
}

class _SlideActionDockState extends State<SlideActionDock> {
  double _dragX = 0;
  double _trackWidth = 0;
  bool _dragging = false;

  double get _maxDrag =>
      (_trackWidth - SlideActionDock._thumbSize - SlideActionDock._padding * 2)
          .clamp(1, double.infinity);

  bool get _armed => _dragX >= _maxDrag * 0.65;

  void _confirm() {
    if (!widget.enabled) return;
    widget.onConfirmed();
    setState(() => _dragX = 0);
  }

  @override
  Widget build(BuildContext context) {
    final glass = GlassColors.of(context);
    final presenceStyle = presenceControlStyle(glass, siaga: false);
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final duration = reduceMotion ? Duration.zero : const Duration(milliseconds: 180);

    return LayoutBuilder(
      builder: (context, constraints) {
        _trackWidth = constraints.maxWidth;

        return Container(
          height: 52,
          padding: const EdgeInsets.all(SlideActionDock._padding),
          decoration: BoxDecoration(
            color: widget.enabled ? presenceStyle.track : glass.input,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: _armed ? glass.successBorder : presenceStyle.border,
            ),
          ),
          child: Stack(
            children: [
              Positioned.fill(
                child: Center(
                  child: Text(
                    widget.label,
                    style: TextStyle(
                      color: widget.enabled
                          ? (_armed ? glass.success : presenceStyle.label)
                          : glass.textMuted,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
              AnimatedPositioned(
                duration: _dragging ? Duration.zero : duration,
                left: _dragX,
                top: 0,
                bottom: 0,
                child: GestureDetector(
                  onTap: widget.enabled ? _confirm : null,
                  onHorizontalDragStart: widget.enabled
                      ? (_) => setState(() => _dragging = true)
                      : null,
                  onHorizontalDragUpdate: widget.enabled
                      ? (details) => setState(() {
                            _dragX =
                                (_dragX + details.delta.dx).clamp(0, _maxDrag);
                          })
                      : null,
                  onHorizontalDragEnd: widget.enabled
                      ? (_) {
                          setState(() => _dragging = false);
                          if (_armed) {
                            _confirm();
                          } else {
                            setState(() => _dragX = 0);
                          }
                        }
                      : null,
                  onHorizontalDragCancel: widget.enabled
                      ? () => setState(() {
                            _dragging = false;
                            _dragX = 0;
                          })
                      : null,
                  child: RepaintBoundary(
                    child: Semantics(
                      button: true,
                      enabled: widget.enabled,
                      label: widget.semanticsLabel,
                      child: Container(
                        key: SlideActionDock.thumbKey,
                        width: SlideActionDock._thumbSize,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: widget.enabled
                              ? (_armed ? glass.success : presenceStyle.icon)
                              : glass.elevated.withValues(alpha: 0.5),
                          borderRadius: BorderRadius.circular(11),
                          border: Border.all(
                            color: _armed ? glass.successBorder : presenceStyle.border,
                          ),
                        ),
                        child: Icon(
                          widget.icon,
                          size: 20,
                          color: widget.enabled
                              ? glass.canvas
                              : glass.textMuted,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
