import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Draws the eye to [child]: every [period] a band of white light sweeps
/// across it once, and while the band passes it grows by [pop] and rocks
/// by [wiggle] and back.
/// No glow around it: a coloured halo read as cheap.
///
/// Does nothing while [enabled] is false, and when the system asks for
/// reduced motion. The widget tree stays the same whether or not the light is
/// passing, so [child] keeps its state (a button's press highlight, say).
class AttentionShine extends StatefulWidget {
  const AttentionShine({
    super.key,
    required this.child,
    this.enabled = true,
    this.period = const Duration(seconds: 5),
    this.delay = const Duration(milliseconds: 1200),
    this.lightStrength = 1,
    this.pop = 0.18,
    this.wiggle = 0,
    this.popColor,
  });

  final Widget child;
  final bool enabled;

  /// Time from the start of one sweep to the start of the next.
  final Duration period;

  /// Wait after the widget appears before the first sweep, so the light
  /// does not land on a screen that is still sliding in.
  final Duration delay;

  /// Opacity of the band of light at its centre.
  final double lightStrength;

  /// How much bigger [child] gets at the middle of the sweep (0.18 = 18%).
  final double pop;

  /// How far [child] rocks each way while the band passes, in radians.
  final double wiggle;

  /// When set, [child] takes on this colour as it grows, fully at the
  /// largest, and gives it back as it shrinks (only where it is painted,
  /// as with the light).
  final Color? popColor;

  @override
  State<AttentionShine> createState() => _AttentionShineState();
}

class _AttentionShineState extends State<AttentionShine>
    with SingleTickerProviderStateMixin {
  /// How long one sweep takes; the rest of [AttentionShine.period] is still.
  static const _sweep = Duration(milliseconds: 1400);

  static const _light = Colors.white;

  /// How far the band's centre travels each way from the middle, as a
  /// fraction of the box along its diagonal: enough to start and end clear
  /// of it.
  static const _reach = 0.75;

  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: widget.period,
  );
  Timer? _startTimer;

  @override
  void initState() {
    super.initState();
    _schedule();
  }

  @override
  void didUpdateWidget(covariant AttentionShine oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.period != widget.period) {
      _controller.duration = widget.period;
    }
    if (oldWidget.enabled != widget.enabled) _schedule();
  }

  void _schedule() {
    _startTimer?.cancel();
    if (!widget.enabled) {
      _controller
        ..stop()
        ..value = 0;
      return;
    }
    _startTimer = Timer(widget.delay, () {
      if (mounted) _controller.repeat();
    });
  }

  @override
  void dispose() {
    _startTimer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.enabled || MediaQuery.disableAnimationsOf(context)) {
      return widget.child;
    }
    return AnimatedBuilder(
      animation: _controller,
      child: widget.child,
      builder: (context, child) {
        // 0..1 through the sweep, then held at 1 (band gone) until the next.
        final elapsed =
            _controller.value * widget.period.inMilliseconds;
        final t = (elapsed / _sweep.inMilliseconds).clamp(0.0, 1.0);
        final swell = math.sin(math.pi * t);
        final shift =
            -_reach + 2 * _reach * Curves.easeInOutSine.transform(t);
        return Transform.rotate(
          // One rock up and back down, as a plane lifting off.
          angle: -widget.wiggle * math.sin(2 * math.pi * t),
          child: Transform.scale(
          scale: 1 + widget.pop * swell,
          child: ShaderMask(
            // The light lands only where the child itself is painted: on an
            // icon's glyph, across a button's face.
            blendMode: BlendMode.srcATop,
            shaderCallback: (bounds) => LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                _light.withValues(alpha: 0),
                _light.withValues(alpha: widget.lightStrength),
                _light.withValues(alpha: 0),
              ],
              stops: const [0.4, 0.5, 0.6],
              transform: _SlideAlongDiagonal(shift),
            ).createShader(bounds),
            child: widget.popColor == null
                ? child
                : ColorFiltered(
                    colorFilter: ColorFilter.mode(
                      widget.popColor!.withValues(alpha: swell),
                      BlendMode.srcATop,
                    ),
                    child: child,
                  ),
          ),
          ),
        );
      },
    );
  }
}

/// Moves a top-left to bottom-right gradient along its own line by [shift]
/// of the box.
class _SlideAlongDiagonal extends GradientTransform {
  const _SlideAlongDiagonal(this.shift);

  final double shift;

  @override
  Matrix4? transform(Rect bounds, {TextDirection? textDirection}) =>
      Matrix4.translationValues(bounds.width * shift, bounds.height * shift, 0);
}
