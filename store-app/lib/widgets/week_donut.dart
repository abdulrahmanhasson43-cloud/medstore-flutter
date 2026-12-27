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

/// The week as ONE divided 3D circle (user's explicit design answers):
/// paid mint / credit yellow / expenses pink, percents on the segments,
/// amounts below it in one wide oval-pill row (beside it they crowded
/// the 358-wide phone content), no background box, and the circle rotates on
/// touch/drag with soft inertia. Depth comes from an extruded darker
/// side wall under the ring, a top light sweep and a soft ground shadow.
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
    with SingleTickerProviderStateMixin {
  double _angle = -math.pi / 2;
  double _velocity = 0;
  late final Ticker _ticker;
  Duration _last = Duration.zero;

  int get _total => widget.slices.fold(0, (a, s) => a + s.amount);

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_tick);
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  void _tick(Duration now) {
    final dt = (now - _last).inMicroseconds / 1e6;
    _last = now;
    if (dt <= 0 || dt > 0.1) return;
    setState(() => _angle += _velocity * dt);
    _velocity *= math.pow(0.12, dt).toDouble(); // soft friction
    if (_velocity.abs() < 0.02) {
      _velocity = 0;
      _ticker.stop();
    }
  }

  void _spin(double v) {
    _velocity = v.clamp(-9.0, 9.0);
    _last = Duration.zero;
    if (!_ticker.isActive) _ticker.start();
  }

  @override
  Widget build(BuildContext context) {
    final ink = widget.dark ? Colors.white : T.ink;
    final sub = widget.dark ? const Color(0xFFC9CDD6) : T.greyText;
    return Column(
      children: [
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => _spin(_velocity >= 0 ? 3.2 : -3.2),
          onPanUpdate: (d) => setState(() {
            // Dragging around the circle turns it like a wheel.
            _angle += (d.delta.dx - d.delta.dy) * 0.012;
          }),
          onPanEnd: (d) => _spin(
            (d.velocity.pixelsPerSecond.dx - d.velocity.pixelsPerSecond.dy) *
                0.004,
          ),
          child: TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: 1),
            duration: const Duration(milliseconds: 900),
            curve: Curves.easeOutCubic,
            builder: (context, grow, _) => CustomPaint(
              size: Size.square(widget.diameter),
              painter: _DonutPainter(
                slices: widget.slices,
                total: _total,
                angle: _angle,
                grow: grow,
                dark: widget.dark,
                percentStyle: (c) => T.s(13, FontWeight.w800, c),
              ),
            ),
          ),
        ),
        const SizedBox(height: 14),
        if (_total == 0)
          Text(
            widget.emptyText,
            textAlign: TextAlign.center,
            style: T.s(14, FontWeight.w600, sub),
          )
        else
          // Amounts get the full content width under the circle: three wide
          // oval pills, each ~114 on a 390 phone, instead of a ~172 column
          // squeezed beside the 168 circle.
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
      border: Border.all(color: widget.dark ? Colors.white24 : T.line),
      boxShadow: [
        BoxShadow(
          color: Colors.black.withValues(alpha: widget.dark ? .25 : .05),
          blurRadius: 10,
          offset: const Offset(0, 3),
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

class _DonutPainter extends CustomPainter {
  final List<WeekSlice> slices;
  final int total;
  final double angle;
  final double grow;
  final bool dark;
  final TextStyle Function(Color) percentStyle;
  const _DonutPainter({
    required this.slices,
    required this.total,
    required this.angle,
    required this.grow,
    required this.dark,
    required this.percentStyle,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2 - 4);
    final radius = size.width / 2 - 16;
    const thickness = 34.0;
    const depth = 9.0; // extrusion of the side wall

    // Soft ground shadow.
    canvas.drawOval(
      Rect.fromCenter(
        center: center + Offset(0, radius * .82),
        width: radius * 1.7,
        height: 20,
      ),
      Paint()
        ..color = Colors.black.withValues(alpha: dark ? .45 : .16)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10),
    );

    if (total == 0) {
      canvas.drawCircle(
        center,
        radius,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = thickness
          ..color = (dark ? Colors.white : T.ink).withValues(alpha: .08),
      );
      return;
    }

    final rect = Rect.fromCircle(center: center, radius: radius);
    final gap = 0.045; // radians between segments
    var start = angle;
    final segments = <(WeekSlice, double, double)>[];
    for (final s in slices) {
      final sweep = (s.amount / total) * math.pi * 2 * grow;
      segments.add((s, start, sweep));
      start += sweep;
    }

    // Side wall first (darker, shifted down) — the 3D body of the ring.
    for (var i = depth; i >= 1; i -= 3) {
      for (final (s, a, sweep) in segments) {
        if (sweep <= gap) continue;
        canvas.drawArc(
          rect.shift(Offset(0, i)),
          a + gap / 2,
          sweep - gap,
          false,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = thickness
            ..strokeCap = StrokeCap.round
            ..color = Color.lerp(s.color, Colors.black, .42)!,
        );
      }
    }

    // Top face with a light sweep: brighter where light hits (top-left).
    for (final (s, a, sweep) in segments) {
      if (sweep <= gap) continue;
      canvas.drawArc(
        rect,
        a + gap / 2,
        sweep - gap,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = thickness
          ..strokeCap = StrokeCap.round
          ..shader = SweepGradient(
            center: Alignment.center,
            startAngle: 0,
            endAngle: math.pi * 2,
            colors: [
              Color.lerp(s.color, Colors.white, .30)!,
              s.color,
              Color.lerp(s.color, Colors.black, .16)!,
              s.color,
              Color.lerp(s.color, Colors.white, .30)!,
            ],
            stops: const [0, .3, .55, .8, 1],
          ).createShader(rect),
      );
      // Gloss line along the top of the ring.
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius + thickness / 2 - 5),
        a + gap / 2 + .06,
        math.max(0, sweep - gap - .12),
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4
          ..strokeCap = StrokeCap.round
          ..color = Colors.white.withValues(alpha: .35),
      );
    }

    // Percents on the segments; tiny slices label just outside the ring.
    for (final (s, a, sweep) in segments) {
      if (s.amount == 0) continue;
      final pct = (s.amount / total * 100).round();
      final mid = a + sweep / 2;
      final small = sweep < 0.5;
      final r = small ? radius + thickness / 2 + 13 : radius;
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
  bool shouldRepaint(_DonutPainter old) =>
      old.angle != angle ||
      old.grow != grow ||
      old.total != total ||
      old.slices != slices;
}
