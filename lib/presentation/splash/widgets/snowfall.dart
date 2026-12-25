import 'dart:math' as math;

import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

import '../../../core/theme/app_colors.dart';

/// Gentle snow falling across the whole screen, for the splash.
///
/// The flakes come in three depths: small, faint and slow far away; larger,
/// brighter, softly blurred and quicker up close, so the snow has depth
/// rather than reading as a flat pattern. Each drifts side to side as it
/// falls. They start already spread over the screen, so the snow is falling
/// from the first frame instead of arriving from the top.
///
/// Positions are worked out from the time alone, with no state per frame, and
/// everything is painted by one painter in its own layer. Still when the
/// system asks for reduced motion.
class Snowfall extends StatefulWidget {
  const Snowfall({super.key, this.count = 90});

  /// How many flakes are on screen at once.
  final int count;

  @override
  State<Snowfall> createState() => _SnowfallState();
}

class _SnowfallState extends State<Snowfall>
    with SingleTickerProviderStateMixin {
  late final List<_Flake> _flakes = _makeFlakes(widget.count);
  final ValueNotifier<double> _seconds = ValueNotifier(0);
  late final Ticker _ticker = createTicker(
    (elapsed) => _seconds.value = elapsed.inMicroseconds / 1e6,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final still = MediaQuery.of(context).disableAnimations;
    if (still && _ticker.isActive) _ticker.stop();
    if (!still && !_ticker.isActive) _ticker.start();
  }

  @override
  void dispose() {
    _ticker.dispose();
    _seconds.dispose();
    super.dispose();
  }

  static List<_Flake> _makeFlakes(int count) {
    // Seeded, so the snow looks the same on every launch and every rebuild.
    final random = math.Random(7);
    double between(double a, double b) => a + random.nextDouble() * (b - a);
    return List.generate(count, (_) {
      // 0 far away, 1 up close; most flakes are in the distance.
      final depth = math.pow(random.nextDouble(), 1.6).toDouble();
      return _Flake(
        x: random.nextDouble(),
        y: random.nextDouble(),
        radius: 0.8 + depth * 2.6,
        // Fractions of the screen height per second.
        speed: between(0.035, 0.055) + depth * 0.08,
        sway: between(4, 10) + depth * 14,
        swaySpeed: between(0.4, 1.1),
        phase: between(0, 2 * math.pi),
        opacity: 0.30 + depth * 0.55,
        blurred: depth > 0.7,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: CustomPaint(
        painter: _SnowPainter(_flakes, _seconds),
        size: Size.infinite,
      ),
    );
  }
}

class _Flake {
  const _Flake({
    required this.x,
    required this.y,
    required this.radius,
    required this.speed,
    required this.sway,
    required this.swaySpeed,
    required this.phase,
    required this.opacity,
    required this.blurred,
  });

  /// Where it starts, as fractions of the screen.
  final double x;
  final double y;
  final double radius;
  final double speed;

  /// How far it drifts to each side, in logical pixels, and how fast.
  final double sway;
  final double swaySpeed;
  final double phase;
  final double opacity;

  /// The nearest flakes are a little out of focus.
  final bool blurred;
}

class _SnowPainter extends CustomPainter {
  _SnowPainter(this.flakes, this.seconds) : super(repaint: seconds);

  final List<_Flake> flakes;
  final ValueNotifier<double> seconds;

  static const _color = AppColors.offWhite;

  @override
  void paint(Canvas canvas, Size size) {
    final t = seconds.value;
    final sharp = Paint();
    final soft = Paint()
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.2);
    // A margin above and below, so a flake slips in and out of view instead
    // of popping at the edges.
    const margin = 12.0;
    final span = size.height + 2 * margin;
    for (final f in flakes) {
      final y = ((f.y + f.speed * t) % 1.0) * span - margin;
      final x = f.x * size.width +
          math.sin(t * f.swaySpeed + f.phase) * f.sway;
      final paint = f.blurred ? soft : sharp;
      paint.color = _color.withValues(alpha: f.opacity);
      canvas.drawCircle(Offset(x, y), f.radius, paint);
    }
  }

  @override
  bool shouldRepaint(_SnowPainter old) => old.flakes != flakes;
}
