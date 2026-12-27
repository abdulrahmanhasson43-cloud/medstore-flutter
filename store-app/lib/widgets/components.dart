import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../data/db.dart';
import '../theme/tokens.dart';

class LogoMark extends StatelessWidget {
  final double size;
  final String? variant;
  const LogoMark({super.key, this.size = 32, this.variant});
  @override
  Widget build(BuildContext context) => CustomPaint(
        size: Size(size, size),
        painter: _LogoPainter(variant ?? T.logoVariant),
      );
}

class _LogoPainter extends CustomPainter {
  final String variant;
  _LogoPainter(this.variant);

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    // Nuqta family: the bowl of noon in mint is always the hero; the
    // yellow dot becomes the season (crescent, sun, snow, star...).
    final arc = Paint()
      ..color = T.cream
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * .17
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(Rect.fromLTWH(w * .10, h * .08, w * .80, h * .80),
        -0.6, 4.35, false, arc);
    final dot = Offset(w * .50, h * .42);
    final yellow = Paint()..color = T.ember;
    switch (variant) {
      case 'ramadan':
        // Crescent: yellow circle bitten by background-coloured circle.
        canvas.drawCircle(dot, w * .17, yellow);
        canvas.drawCircle(Offset(dot.dx + w * .09, dot.dy - w * .05),
            w * .14, Paint()..color = T.walnut);
        _star(canvas, Offset(w * .72, h * .20), w * .07, yellow);
      case 'eid_fitr':
        canvas.drawCircle(dot, w * .13, yellow);
        _star(canvas, Offset(w * .26, h * .16), w * .08, yellow);
        _star(canvas, Offset(w * .74, h * .16), w * .08, yellow);
        _star(canvas, Offset(w * .50, h * .12), w * .06,
            Paint()..color = T.cream);
      case 'eid_adha':
        canvas.drawCircle(dot, w * .13, yellow);
        // Small crescent horns above the dot.
        final horn = Paint()
          ..color = T.ember
          ..style = PaintingStyle.stroke
          ..strokeWidth = w * .055
          ..strokeCap = StrokeCap.round;
        canvas.drawArc(
            Rect.fromCircle(center: dot, radius: w * .23), -2.6, 1.1, false, horn);
        canvas.drawArc(
            Rect.fromCircle(center: dot, radius: w * .23), -0.65, 1.1, false, horn);
      case 'summer':
        canvas.drawCircle(dot, w * .13, yellow);
        final ray = Paint()
          ..color = T.ember
          ..strokeWidth = w * .05
          ..strokeCap = StrokeCap.round;
        for (var i = 0; i < 8; i++) {
          final a = i * 3.14159 / 4;
          canvas.drawLine(
              dot + Offset(w * .19 * _cos(a), w * .19 * _sin(a)),
              dot + Offset(w * .26 * _cos(a), w * .26 * _sin(a)),
              ray);
        }
      case 'winter':
        // Snowflake dot in pale blue.
        final snow = Paint()
          ..color = T.cream
          ..strokeWidth = w * .05
          ..strokeCap = StrokeCap.round;
        for (var i = 0; i < 6; i++) {
          final a = i * 3.14159 / 3;
          canvas.drawLine(dot,
              dot + Offset(w * .17 * _cos(a), w * .17 * _sin(a)), snow);
        }
        canvas.drawCircle(dot, w * .05, Paint()..color = T.cream);
      case 'new_year':
        canvas.drawCircle(dot, w * .13, yellow);
        for (final (dx, dy, color) in [
          (.24, .14, T.ember),
          (.76, .14, T.cream),
          (.34, .06, T.ember),
          (.66, .06, T.driftwood),
        ]) {
          canvas.drawCircle(
              Offset(w * dx, h * dy), w * .045, Paint()..color = color);
        }
      default:
        canvas.drawCircle(dot, w * .14, yellow);
    }
  }

  double _cos(double a) => _trig(a, true);
  double _sin(double a) => _trig(a, false);
  double _trig(double a, bool cos) {
    // Small Taylor-free lookup via dart:math would need an import cycle
    // check; use the platform through Offset rotation instead.
    return cos ? math.cos(a) : math.sin(a);
  }

  void _star(Canvas canvas, Offset c, double r, Paint paint) {
    final path = Path();
    for (var i = 0; i < 10; i++) {
      final radius = i.isEven ? r : r * .45;
      final a = -1.5708 + i * 3.14159 / 5;
      final pt = c + Offset(radius * math.cos(a), radius * math.sin(a));
      i == 0 ? path.moveTo(pt.dx, pt.dy) : path.lineTo(pt.dx, pt.dy);
    }
    path.close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _LogoPainter old) => old.variant != variant;
}

/// Navigation as underline text links (files): transparent, cream,
/// weight 500 uppercase; active item carries a dashed underline.
class NavPill extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool active;
  final VoidCallback onTap;
  final bool dark;
  const NavPill(
      {super.key,
      required this.icon,
      required this.label,
      required this.active,
      required this.onTap,
      this.dark = true});
  @override
  Widget build(BuildContext context) {
    final color = active ? T.cream : T.driftwood;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(icon, size: 16, color: color),
            const SizedBox(width: 6),
            Text(label, style: T.s(12, FontWeight.w500, color)),
          ]),
          const SizedBox(height: 4),
          CustomPaint(
            size: const Size(30, 1),
            painter: DashedLinePainter(active ? T.cream : Colors.transparent),
          ),
        ]),
      ),
    );
  }
}

/// 1px dashed hairline (cork/driftwood) — the files' section divider.
class DashedLinePainter extends CustomPainter {
  final Color color;
  const DashedLinePainter(this.color);
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1;
    for (double x = 0; x < size.width; x += 7) {
      canvas.drawLine(Offset(x, 0), Offset(x + 4, 0), paint);
    }
  }

  @override
  bool shouldRepaint(DashedLinePainter old) => old.color != color;
}

class DashedDivider extends StatelessWidget {
  const DashedDivider({super.key});
  @override
  Widget build(BuildContext context) => CustomPaint(
        size: const Size(double.infinity, 1),
        painter: const DashedLinePainter(T.cork),
      );
}

class ChipOutline extends StatelessWidget {
  final String text;
  final Color color;
  const ChipOutline(this.text, {super.key, this.color = T.cream});
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(22.5),
          border: Border.all(color: color),
        ),
        child: Text(text, style: T.s(11.5, FontWeight.w600, color)),
      );
}

/// Vertical-line wave from the Monex balance card.
class LineWave extends StatelessWidget {
  final double height;
  final Color color;
  const LineWave({super.key, this.height = 90, this.color = T.cream});
  @override
  Widget build(BuildContext context) => CustomPaint(
        size: Size(double.infinity, height),
        painter: _WavePainter(color),
      );
}

class _WavePainter extends CustomPainter {
  final Color color;
  _WavePainter(this.color);
  static const peaks = [.73, .18, .58, .30, 1.0, .35, .62];
  double _env(double t) {
    final x = t * (peaks.length - 1);
    final i = x.floor().clamp(0, peaks.length - 2);
    final f = x - i;
    final smooth = f * f * (3 - 2 * f);
    return peaks[i] + (peaks[i + 1] - peaks[i]) * smooth;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.6;
    for (double x = 0; x < size.width; x += 4.2) {
      final h = size.height * _env(x / size.width);
      canvas.drawLine(
          Offset(x, size.height), Offset(x, size.height - h), paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Hatched progress bar (goal card).
class HatchedBar extends StatelessWidget {
  final double progress;
  final double height;
  const HatchedBar({super.key, required this.progress, this.height = 26});
  @override
  Widget build(BuildContext context) => ClipRRect(
        borderRadius: BorderRadius.circular(999),
        child: CustomPaint(
          size: Size(double.infinity, height),
          painter: _HatchPainter(progress.clamp(0, 1)),
        ),
      );
}

class _HatchPainter extends CustomPainter {
  final double progress;
  _HatchPainter(this.progress);
  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size,
        Paint()..color = T.cork);
    final w = size.width * progress;
    canvas.save();
    canvas.clipRect(Rect.fromLTWH(0, 0, w, size.height));
    final paint = Paint()
      ..color = T.cream
      ..strokeWidth = 3;
    for (double x = -size.height; x < w; x += 7) {
      canvas.drawLine(
          Offset(x, size.height), Offset(x + size.height, 0), paint);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _HatchPainter old) => old.progress != progress;
}

/// Week chart: seven connected stacked columns on a faint track, linear
/// scale, distinct colours (paid mint, credit yellow, expenses pink).
/// Segments touch each other — nothing floats — and the day labels sit
/// directly under their own column in the active language.
class StackedBars extends StatelessWidget {
  final List<DayBar> days;
  final bool compact;
  const StackedBars({super.key, required this.days, this.compact = false});

  static const _en = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
  static const _ar = ['إثنين', 'ثلاثاء', 'أربعاء', 'خميس', 'جمعة', 'سبت', 'أحد'];

  @override
  Widget build(BuildContext context) {
    final maxTotal = days.map((d) => d.total).fold(1, math.max);
    final today = DateTime.now();
    bool isToday(DateTime d) =>
        d.year == today.year && d.month == today.month && d.day == today.day;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 900),
      curve: Curves.easeOutCubic,
      builder: (context, grow, _) => LayoutBuilder(builder: (context, box) {
        const labelH = 20.0;
        final chartH = math.max(60.0, box.maxHeight - labelH - 6);
        final barW = compact ? 30.0 : 42.0;
        return Column(children: [
          SizedBox(
            height: chartH,
            child: Stack(children: [
              // Faint gridlines so heights read against a scale.
              for (final f in const [0.0, 0.5, 1.0])
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: chartH * f,
                  child: Container(
                      height: 1,
                      color: T.cream.withValues(alpha: f == 0 ? .18 : .07)),
                ),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  for (var i = 0; i < days.length; i++)
                    Expanded(child: _column(days[i], i, maxTotal, chartH, barW,
                        grow, isToday(days[i].day))),
                ],
              ),
            ]),
          ),
          const SizedBox(height: 6),
          Row(children: [
            for (final d in days)
              Expanded(
                child: Text(
                  (T.arabic ? _ar : _en)[d.day.weekday - 1],
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  style: T.s(
                      compact ? 10.5 : 11.5,
                      isToday(d.day) ? FontWeight.w800 : FontWeight.w500,
                      isToday(d.day) ? T.cream : T.driftwood),
                ),
              ),
          ]),
        ]);
      }),
    );
  }

  Widget _column(DayBar d, int index, int maxTotal, double chartH,
      double barW, double grow, bool today) {
    // Gentle per-day stagger, then a true linear height.
    final t = ((grow - index * 0.045) / (1 - index * 0.045)).clamp(0.0, 1.0);
    final barH = d.total == 0 ? 0.0 : chartH * (d.total / maxTotal) * t;
    final parts = <(int, Color)>[
      if (d.cash > 0) (d.cash, T.cream),
      if (d.credit > 0) (d.credit, T.driftwood),
      if (d.expenses > 0) (d.expenses, T.ember),
    ];
    // Segment heights sum exactly to barH (2px seams between parts);
    // a tiny part keeps a 5px minimum taken from the largest part.
    final heights = List<double>.filled(parts.length, 0);
    if (parts.isNotEmpty && barH > 0) {
      final seams = 2.0 * (parts.length - 1);
      final avail = math.max(0.0, barH - seams);
      for (var i = 0; i < parts.length; i++) {
        heights[i] = math.max(5.0, avail * parts[i].$1 / d.total);
      }
      final over = heights.fold(0.0, (a, b) => a + b) - avail;
      if (over > 0) {
        var big = 0;
        for (var i = 1; i < heights.length; i++) {
          if (heights[i] > heights[big]) big = i;
        }
        heights[big] = math.max(5.0, heights[big] - over);
      }
    }
    return Center(
      child: Container(
        width: barW,
        height: chartH,
        decoration: BoxDecoration(
          color: T.cream.withValues(alpha: today ? .07 : .04),
          borderRadius: BorderRadius.circular(12),
          border: today
              ? Border.all(color: T.cream.withValues(alpha: .35))
              : null,
        ),
        child: Column(mainAxisAlignment: MainAxisAlignment.end, children: [
          for (var i = parts.length - 1; i >= 0; i--) ...[
            Container(
              width: barW,
              height: heights[i],
              decoration: BoxDecoration(
                color: parts[i].$2,
                borderRadius: BorderRadius.vertical(
                  top: Radius.circular(i == parts.length - 1 ? 11 : 3),
                  bottom: Radius.circular(i == 0 ? 11 : 3),
                ),
              ),
            ),
            if (i > 0) const SizedBox(height: 2),
          ],
        ]),
      ),
    );
  }
}

class LegendDot extends StatelessWidget {
  final Color color;
  final String label;
  const LegendDot(this.color, this.label, {super.key});
  @override
  Widget build(BuildContext context) => Row(mainAxisSize: MainAxisSize.min, children: [
        Container(
            width: 9,
            height: 9,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
        const SizedBox(width: 6),
        Text(label, style: T.s(12, FontWeight.w500, T.cream)),
      ]);
}

/// Gentle staggered entrance: fade + rise, once, no exaggeration.
class RiseIn extends StatelessWidget {
  final int index;
  final Widget child;
  const RiseIn({super.key, this.index = 0, required this.child});
  @override
  Widget build(BuildContext context) {
    final start = (index * .09).clamp(0.0, .55);
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 850),
      curve: Interval(start, 1, curve: Curves.easeOutCubic),
      builder: (context, t, child) => Opacity(
        opacity: t.clamp(0, 1),
        child: Transform.translate(offset: Offset(0, 18 * (1 - t)), child: child),
      ),
      child: child,
    );
  }
}

/// Money that counts up to its value on entry.
class AnimatedEgp extends StatelessWidget {
  final int amount;
  final TextStyle style;
  const AnimatedEgp(this.amount, {super.key, required this.style});
  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<int>(
        tween: IntTween(begin: 0, end: amount),
        duration: const Duration(milliseconds: 900),
        curve: Curves.easeOutCubic,
        builder: (context, value, _) =>
            Text(egp(value), style: style, maxLines: 1),
      );
}

/// Designed picker: oval field + bottom sheet of oval options, text always
/// inside its frame (ellipsis, never overflowing).
class PickerField<V> extends StatelessWidget {
  final String label;
  final String? valueLabel;
  final String hint;
  final List<(V, String)> options;
  final ValueChanged<V> onChanged;
  const PickerField(
      {super.key,
      required this.label,
      required this.valueLabel,
      required this.hint,
      required this.options,
      required this.onChanged});

  Future<void> _open(BuildContext context) async {
    final picked = await showModalBottomSheet<V>(
      context: context,
      backgroundColor: T.walnut,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(34))),
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 14, 18, 18),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Container(
                width: 46,
                height: 5,
                decoration: BoxDecoration(
                    color: T.cork, borderRadius: BorderRadius.circular(999))),
            const SizedBox(height: 14),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: Text(label, style: T.s(17, FontWeight.w800, T.ink)),
            ),
            const SizedBox(height: 12),
            Flexible(
              child: ListView(shrinkWrap: true, children: [
                for (final (value, text) in options)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Material(
                      color: text == valueLabel ? T.bark : Colors.transparent,
                      shape: StadiumBorder(
                          side: BorderSide(
                              color: text == valueLabel ? T.bark : T.cork)),
                      child: InkWell(
                        customBorder: const StadiumBorder(),
                        onTap: () => Navigator.pop(context, value),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 20, vertical: 16),
                          child: Row(children: [
                            Expanded(
                              child: Text(text,
                                  style: T.s(15, FontWeight.w700, T.ink),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis),
                            ),
                            if (text == valueLabel)
                              const Icon(Icons.check_circle,
                                  color: T.cream, size: 20),
                          ]),
                        ),
                      ),
                    ),
                  ),
              ]),
            ),
          ]),
        ),
      ),
    );
    if (picked != null) onChanged(picked);
  }

  @override
  Widget build(BuildContext context) => Material(
        color: Colors.transparent,
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22.5),
            side: const BorderSide(color: T.cream)),
        child: InkWell(
          customBorder: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(22.5)),
          onTap: () => _open(context),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
            child: Row(children: [
              Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(label,
                          style: T.s(11, FontWeight.w700, T.greyText),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis),
                      const SizedBox(height: 2),
                      Text(valueLabel ?? hint,
                          style: T.s(14.5, FontWeight.w800,
                              valueLabel == null ? T.greyText : T.ink),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis),
                    ]),
              ),
              const SizedBox(width: 8),
              Container(
                width: 32,
                height: 32,
                decoration: const BoxDecoration(
                    color: T.bark, shape: BoxShape.circle),
                child: const Icon(Icons.keyboard_arrow_down_rounded,
                    color: T.cream, size: 20),
              ),
            ]),
          ),
        ),
      );
}

void showStoreError(BuildContext context, Object e) {
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(
    content: Text(e is StoreException ? e.message : '$e'),
    backgroundColor: T.bark,
  ));
}

void showStoreOk(BuildContext context, String msg) {
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(
    content: Text(msg),
    backgroundColor: T.bark,
  ));
}
