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
      ..color = T.mintDeep
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * .17
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(Rect.fromLTWH(w * .10, h * .08, w * .80, h * .80),
        -0.6, 4.35, false, arc);
    final dot = Offset(w * .50, h * .42);
    final yellow = Paint()..color = T.yellow;
    switch (variant) {
      case 'ramadan':
        // Crescent: yellow circle bitten by background-coloured circle.
        canvas.drawCircle(dot, w * .17, yellow);
        canvas.drawCircle(Offset(dot.dx + w * .09, dot.dy - w * .05),
            w * .14, Paint()..color = T.offWhite);
        _star(canvas, Offset(w * .72, h * .20), w * .07, yellow);
      case 'eid_fitr':
        canvas.drawCircle(dot, w * .13, yellow);
        _star(canvas, Offset(w * .26, h * .16), w * .08, yellow);
        _star(canvas, Offset(w * .74, h * .16), w * .08, yellow);
        _star(canvas, Offset(w * .50, h * .12), w * .06,
            Paint()..color = T.mint);
      case 'eid_adha':
        canvas.drawCircle(dot, w * .13, yellow);
        // Small crescent horns above the dot.
        final horn = Paint()
          ..color = T.yellow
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
          ..color = T.yellow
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
          ..color = const Color(0xFF7FC8E8)
          ..strokeWidth = w * .05
          ..strokeCap = StrokeCap.round;
        for (var i = 0; i < 6; i++) {
          final a = i * 3.14159 / 3;
          canvas.drawLine(dot,
              dot + Offset(w * .17 * _cos(a), w * .17 * _sin(a)), snow);
        }
        canvas.drawCircle(dot, w * .05, Paint()..color = Colors.white);
      case 'new_year':
        canvas.drawCircle(dot, w * .13, yellow);
        for (final (dx, dy, color) in [
          (.24, .14, T.pink),
          (.76, .14, T.mint),
          (.34, .06, T.yellow),
          (.66, .06, T.pink),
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
    return Material(
      color: active
          ? T.yellow
          : (dark ? Colors.transparent : T.offWhite),
      shape: StadiumBorder(
          side: BorderSide(
              color: active
                  ? T.yellow
                  : (dark ? const Color(0xFF2A3040) : T.line))),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(icon, size: 17, color: active ? T.ink : (dark ? Colors.white : T.ink)),
            const SizedBox(width: 7),
            Text(label,
                style: T.s(13.5, FontWeight.w600,
                    active ? T.ink : (dark ? Colors.white : T.ink))),
          ]),
        ),
      ),
    );
  }
}

class ChipOutline extends StatelessWidget {
  final String text;
  final Color color;
  const ChipOutline(this.text, {super.key, this.color = T.ink});
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: color.withValues(alpha: .45)),
        ),
        child: Text(text, style: T.s(11.5, FontWeight.w600, color)),
      );
}

/// Vertical-line wave from the Monex balance card.
class LineWave extends StatelessWidget {
  final double height;
  final Color color;
  const LineWave({super.key, this.height = 90, this.color = T.ink});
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
        Paint()..color = const Color(0xFFE3DFA8));
    final w = size.width * progress;
    canvas.save();
    canvas.clipRect(Rect.fromLTWH(0, 0, w, size.height));
    final paint = Paint()
      ..color = T.ink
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

/// Stacked rounded bars (Budget chart) from real day data.
class StackedBars extends StatelessWidget {
  final List<DayBar> days;
  final bool compact;
  const StackedBars({super.key, required this.days, this.compact = false});
  @override
  Widget build(BuildContext context) {
    final maxTotal = days.map((d) => d.total).fold(1, math.max);
    const labels = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 950),
      curve: Curves.easeOutCubic,
      builder: (context, grow, _) => Column(children: [
      Expanded(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            for (final d in days)
              Expanded(
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: compact ? 6 : 22),
                  child: LayoutBuilder(builder: (context, c) {
                    final h = (c.maxHeight - 12) *
                        math.sqrt(d.total / maxTotal) *
                        grow;
                    Widget seg(int v, Color color, {bool hatch = false}) {
                      final sh = d.total == 0 ? 0.0 : h * v / d.total;
                      if (sh < 4) return const SizedBox.shrink();
                      return Container(
                        height: sh,
                        margin: const EdgeInsets.only(top: 3),
                        decoration: BoxDecoration(
                            color: color,
                            borderRadius: BorderRadius.circular(9)),
                        child: hatch
                            ? CustomPaint(painter: _SegHatch())
                            : null,
                      );
                    }

                    return Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        seg(d.expenses, T.mint),
                        seg(d.credit, const Color(0xFFC7D2E0), hatch: true),
                        seg(d.cash, T.mintPale),
                        if (d.total == 0)
                          Container(
                              height: 8,
                              decoration: BoxDecoration(
                                  color: T.cardDark,
                                  borderRadius: BorderRadius.circular(9))),
                      ],
                    );
                  }),
                ),
              ),
          ],
        ),
      ),
      const SizedBox(height: 8),
      Row(children: [
        for (final d in days)
          Expanded(
            child: Text(
                compact
                    ? labels[d.day.weekday - 1]
                    : '${d.day.day}/${d.day.month}',
                textAlign: TextAlign.center,
                style: T.s(11, FontWeight.w500, T.greyText)),
          ),
      ]),
      ]),
    );
  }
}

class _SegHatch extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFF8FA3BC)
      ..strokeWidth = 1.4;
    for (double x = 2; x < size.width; x += 5) {
      canvas.drawLine(Offset(x, 2), Offset(x, size.height - 2), paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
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
        Text(label, style: T.s(12, FontWeight.w600, Colors.white)),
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
      backgroundColor: T.offWhite,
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
                    color: T.line, borderRadius: BorderRadius.circular(999))),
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
                      color: text == valueLabel ? T.yellow : Colors.white,
                      shape: StadiumBorder(
                          side: BorderSide(
                              color: text == valueLabel ? T.yellow : T.line)),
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
                                  color: T.ink, size: 20),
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
        color: Colors.white,
        shape: StadiumBorder(side: BorderSide(color: T.line)),
        child: InkWell(
          customBorder: const StadiumBorder(),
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
                    color: T.yellow, shape: BoxShape.circle),
                child: const Icon(Icons.keyboard_arrow_down_rounded,
                    color: T.ink, size: 20),
              ),
            ]),
          ),
        ),
      );
}

void showStoreError(BuildContext context, Object e) {
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(
    content: Text(e is StoreException ? e.message : '$e'),
    backgroundColor: T.pink,
  ));
}

void showStoreOk(BuildContext context, String msg) {
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(
    content: Text(msg),
    backgroundColor: T.ink,
  ));
}
