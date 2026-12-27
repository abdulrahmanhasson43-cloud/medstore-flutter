import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../theme/tokens.dart';

/// One slice of the week circle.
class WeekSlice {
  final String label;
  final int amount; // piasters
  final Color color;
  const WeekSlice(this.label, this.amount, this.color);
}

// Reference tokens taken from the owner's design files (style only, no
// ORYZO content or mark): warm cream light, walnut warm shadow, ember
// used once as a tiny credit-like accent dot in the centre.
const _warmCream = Color(0xFFFFEDD7);
const _walnut = Color(0xFF100904);
const _ember = Color(0xFFDC5000);

/// The week as ONE divided circle, rebuilt as a thick sculpted disc after
/// the owner's reference video: a solid coaster-like body with a raised
/// rim and recessed centre, floating with a warm ground shadow, lit from
/// the upper right. Dragging spins it around its axis AND tilts it in
/// real perspective (rotateX/rotateY); release keeps inertia, then the
/// tilt springs back to its resting three-quarter pose while the disc
/// gently floats. Percents sit on the segments, amounts below in one
/// wide oval-pill row, no background box.
class WeekDonut extends StatefulWidget {
  final List<WeekSlice> slices;
  final String Function(int piasters) format;
  final String emptyText;
  final bool dark; // desktop hero panel
  final double diameter;
  const WeekDonut({
    super.key,
    required this.slices,
    required this.format,
    required this.emptyText,
    this.dark = false,
    this.diameter = 168,
  });

  @override
  State<WeekDonut> createState() => _WeekDonutState();
}

class _WeekDonutState extends State<WeekDonut>
    with TickerProviderStateMixin {
  static const _restTilt = -0.46; // three-quarter pose, like the reference
  double _angle = -math.pi / 2;
  double _velocity = 0;
  double _tilt = _restTilt;
  double _yaw = 0.10;
  bool _dragging = false;
  late final Ticker _ticker;
  late final AnimationController _float;
  Duration _last = Duration.zero;

  int get _total => widget.slices.fold(0, (a, s) => a + s.amount);

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_tick);
    // Slow float: the object hovers, as in the reference reveal.
    _float = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3400),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _ticker.dispose();
    _float.dispose();
    super.dispose();
  }

  void _tick(Duration now) {
    final dt = (now - _last).inMicroseconds / 1e6;
    _last = now;
    if (dt <= 0 || dt > 0.1) return;
    setState(() {
      _angle += _velocity * dt;
      // Tilt and yaw spring home once the hand lets go.
      if (!_dragging) {
        _tilt += (_restTilt - _tilt) * math.min(1, dt * 5);
        _yaw += (0.10 - _yaw) * math.min(1, dt * 5);
      }
    });
    _velocity *= math.pow(0.12, dt).toDouble(); // soft friction
    final settled = (_tilt - _restTilt).abs() < 0.002 && _yaw.abs() < 0.12;
    if (_velocity.abs() < 0.02 && settled && !_dragging) {
      _velocity = 0;
      _tilt = _restTilt;
      _ticker.stop();
    }
  }

  void _ensureTicker() {
    _last = Duration.zero;
    if (!_ticker.isActive) _ticker.start();
  }

  void _spin(double v) {
    _velocity = v.clamp(-9.0, 9.0);
    _ensureTicker();
  }

  @override
  Widget build(BuildContext context) {
    final ink = widget.dark ? Colors.white : T.ink;
    final sub = widget.dark ? const Color(0xFFC9CDD6) : T.greyText;
    final d = widget.diameter;
    return Column(
      children: [
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => _spin(_velocity >= 0 ? 3.2 : -3.2),
          onPanStart: (_) {
            _dragging = true;
            _velocity = 0;
            _ensureTicker();
          },
          onPanUpdate: (e) => setState(() {
            // Horizontal drag spins the disc on its axis; vertical drag
            // tilts it toward/away from the viewer, like turning a
            // physical coaster in the hand.
            _angle += e.delta.dx * 0.014;
            _tilt = (_tilt + e.delta.dy * 0.006).clamp(-1.05, 0.05);
            _yaw = (_yaw + e.delta.dx * 0.0016).clamp(-0.45, 0.45);
          }),
          onPanEnd: (e) {
            _dragging = false;
            _spin(e.velocity.pixelsPerSecond.dx * 0.004);
          },
          onPanCancel: () => _dragging = false,
          child: AnimatedBuilder(
            animation: _float,
            builder: (context, _) {
              final t = Curves.easeInOut.transform(_float.value);
              final bob = (t - 0.5) * 7; // hover travel
              final breathe = (t - 0.5) * 0.045; // slow tilt breathing
              return TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: 1),
                duration: const Duration(milliseconds: 900),
                curve: Curves.easeOutCubic,
                builder: (context, grow, _) => Transform.translate(
                  offset: Offset(0, bob),
                  child: Transform(
                    alignment: Alignment.center,
                    transform: Matrix4.identity()
                      ..setEntry(3, 2, 0.0016) // perspective
                      ..rotateX(_tilt + breathe)
                      ..rotateY(_yaw),
                    child: CustomPaint(
                      size: Size(d + 36, d + 30),
                      painter: _DiscPainter(
                        slices: widget.slices,
                        total: _total,
                        angle: _angle,
                        grow: grow,
                        tilt: _tilt,
                        dark: widget.dark,
                        percentStyle: (c) => T.s(13, FontWeight.w800, c),
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 10),
        if (_total == 0)
          Text(
            widget.emptyText,
            textAlign: TextAlign.center,
            style: T.s(14, FontWeight.w600, sub),
          )
        else
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 540),
            child: Row(
              children: [
                for (var i = 0; i < widget.slices.length; i++) ...[
                  if (i > 0) const SizedBox(width: 8),
                  Expanded(child: _amountPill(widget.slices[i], ink, sub)),
                ],
              ],
            ),
          ),
      ],
    );
  }

  Widget _amountPill(WeekSlice s, Color ink, Color sub) => Container(
    height: 64,
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
    decoration: BoxDecoration(
      color: widget.dark ? Colors.white.withValues(alpha: .07) : Colors.white,
      borderRadius: BorderRadius.circular(999),
      border: Border.all(
        color: widget.dark
            ? Colors.white24
            : _warmCream.withValues(alpha: .9),
      ),
      boxShadow: [
        BoxShadow(
          color: _walnut.withValues(alpha: widget.dark ? .35 : .08),
          blurRadius: 12,
          offset: const Offset(0, 4),
        ),
      ],
    ),
    child: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 10,
              height: 10,
              decoration: BoxDecoration(
                color: s.color,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: s.color.withValues(alpha: .45),
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                s.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: T.s(13, FontWeight.w600, sub),
              ),
            ),
          ],
        ),
        const SizedBox(height: 3),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            widget.format(s.amount),
            maxLines: 1,
            style: T.s(16, FontWeight.w800, ink),
          ),
        ),
      ],
    ),
  );
}

/// Paints the thick disc: extruded side wall (the body), segmented top
/// face with warm directional light, raised rim highlight, recessed
/// centre well, fine material grain, and a warm ground shadow that
/// stretches as the disc tilts — the reference's cinematic object look.
class _DiscPainter extends CustomPainter {
  final List<WeekSlice> slices;
  final int total;
  final double angle;
  final double grow;
  final double tilt;
  final bool dark;
  final TextStyle Function(Color) percentStyle;
  const _DiscPainter({
    required this.slices,
    required this.total,
    required this.angle,
    required this.grow,
    required this.tilt,
    required this.dark,
    required this.percentStyle,
  });

  Path _wedge(Offset c, double r, double a, double sweep) => Path()
    ..moveTo(c.dx, c.dy)
    ..arcTo(Rect.fromCircle(center: c, radius: r), a, sweep, false)
    ..close();

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2 - 8);
    final radius = (size.width - 36) / 2;
    const depth = 15.0; // thickness of the disc body
    final rect = Rect.fromCircle(center: center, radius: radius);

    // Warm ground shadow; wider and softer the flatter the disc lies.
    final flat = (1 - (tilt.abs() / 1.05)).clamp(0.0, 1.0);
    canvas.drawOval(
      Rect.fromCenter(
        center: center + Offset(6, radius * .92),
        width: radius * (1.55 + .35 * flat),
        height: 17 + 9 * flat,
      ),
      Paint()
        ..color = _walnut.withValues(alpha: dark ? .55 : .26)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 13),
    );

    if (total == 0) {
      canvas.drawCircle(
        center + const Offset(0, depth * .6),
        radius,
        Paint()..color = (dark ? Colors.white : T.ink).withValues(alpha: .10),
      );
      canvas.drawCircle(
        center,
        radius,
        Paint()..color = (dark ? Colors.white : T.ink).withValues(alpha: .07),
      );
      return;
    }

    final gap = 0.035;
    var start = angle;
    final segments = <(WeekSlice, double, double)>[];
    for (final s in slices) {
      final sweep = (s.amount / total) * math.pi * 2 * grow;
      segments.add((s, start, sweep));
      start += sweep;
    }

    // Body: stacked darker wedges below the face = real thickness.
    for (var i = depth; i >= 2; i -= 2.5) {
      final shade = .30 + .30 * (i / depth);
      for (final (s, a, sweep) in segments) {
        if (sweep <= gap) continue;
        canvas.drawPath(
          _wedge(center + Offset(0, i), radius, a + gap / 2, sweep - gap),
          Paint()
            ..color = Color.lerp(s.color, _walnut, shade)!
            ..isAntiAlias = true,
        );
      }
    }

    // Top face: warm light from the upper right sweeps across segments.
    for (final (s, a, sweep) in segments) {
      if (sweep <= gap) continue;
      canvas.drawPath(
        _wedge(center, radius, a + gap / 2, sweep - gap),
        Paint()
          ..isAntiAlias = true
          ..shader = SweepGradient(
            center: Alignment.center,
            startAngle: -0.7,
            endAngle: math.pi * 2 - 0.7,
            colors: [
              Color.lerp(s.color, _warmCream, .38)!,
              s.color,
              Color.lerp(s.color, _walnut, .20)!,
              s.color,
              Color.lerp(s.color, _warmCream, .38)!,
            ],
            stops: const [0, .28, .55, .82, 1],
          ).createShader(rect),
      );
    }

    // Fine material grain over the face (deterministic speckles).
    canvas.save();
    canvas.clipPath(Path()..addOval(rect));
    final rnd = math.Random(7);
    final grain = Paint()..color = _walnut.withValues(alpha: .07);
    for (var i = 0; i < 260; i++) {
      final a = rnd.nextDouble() * math.pi * 2;
      final r = math.sqrt(rnd.nextDouble()) * radius;
      canvas.drawCircle(
        center + Offset(math.cos(a) * r, math.sin(a) * r),
        .9,
        grain,
      );
    }
    // Soft top-light wash.
    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: [
            _warmCream.withValues(alpha: .20),
            Colors.transparent,
            _walnut.withValues(alpha: .14),
          ],
          stops: const [0, .5, 1],
        ).createShader(rect),
    );
    canvas.restore();

    // Recessed centre well, like the coaster's inner dish.
    final wellR = radius * .54;
    final wellRect = Rect.fromCircle(center: center, radius: wellR);
    canvas.drawCircle(
      center,
      wellR,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(.25, -.35),
          colors: [
            dark ? const Color(0xFF232838) : const Color(0xFFFFF6E8),
            dark ? const Color(0xFF141927) : const Color(0xFFF3E7D3),
          ],
        ).createShader(wellRect),
    );
    // Inner shadow on the well's upper wall + warm rim light below.
    canvas.drawArc(
      wellRect,
      math.pi * 1.05,
      math.pi * .9,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5
        ..strokeCap = StrokeCap.round
        ..color = _walnut.withValues(alpha: .20)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2),
    );
    canvas.drawArc(
      wellRect,
      math.pi * .12,
      math.pi * .72,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round
        ..color = _warmCream.withValues(alpha: .65),
    );
    // One ember accent dot at the centre — the reference's rare accent.
    canvas.drawCircle(center, 4, Paint()..color = _ember);

    // Raised outer rim: warm highlight arc where light catches the edge.
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius - 3),
      -2.25,
      1.9,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4.5
        ..strokeCap = StrokeCap.round
        ..color = _warmCream.withValues(alpha: .55)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.2),
    );
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius - 2),
      .55,
      1.5,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4
        ..strokeCap = StrokeCap.round
        ..color = _walnut.withValues(alpha: .18),
    );

    // Percents on the segments, between well and rim.
    for (final (s, a, sweep) in segments) {
      if (s.amount == 0) continue;
      final pct = (s.amount / total * 100).round();
      final mid = a + sweep / 2;
      final small = sweep < 0.42;
      final r = small ? radius + 14 : radius * .775;
      final pos = center + Offset(math.cos(mid) * r, math.sin(mid) * r);
      final onPink = s.color == T.pink;
      final tp = TextPainter(
        text: TextSpan(
          text: '$pct%',
          style: percentStyle(
            small
                ? (dark ? Colors.white : T.ink)
                : (onPink ? Colors.white : T.ink),
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, pos - Offset(tp.width / 2, tp.height / 2));
    }
  }

  @override
  bool shouldRepaint(_DiscPainter old) =>
      old.angle != angle ||
      old.grow != grow ||
      old.tilt != tilt ||
      old.total != total ||
      old.slices != slices;
}
