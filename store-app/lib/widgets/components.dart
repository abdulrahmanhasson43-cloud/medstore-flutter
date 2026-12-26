import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../data/db.dart';
import '../theme/tokens.dart';

class LogoMark extends StatelessWidget {
  final double size;
  const LogoMark({super.key, this.size = 32});
  @override
  Widget build(BuildContext context) => CustomPaint(
        size: Size(size, size),
        painter: _LogoPainter(),
      );
}

class _LogoPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = T.mintDeep;
    final w = size.width, h = size.height;
    final path = Path()
      ..moveTo(w * .72, h * .04)
      ..cubicTo(w * .30, h * .02, w * .04, h * .30, w * .05, h * .62)
      ..cubicTo(w * .06, h * .82, w * .20, h * .96, w * .38, h * .98)
      ..cubicTo(w * .24, h * .80, w * .22, h * .58, w * .34, h * .42)
      ..cubicTo(w * .46, h * .26, w * .62, h * .18, w * .80, h * .20)
      ..cubicTo(w * .74, h * .12, w * .73, h * .08, w * .72, h * .04)
      ..close();
    canvas.drawPath(path, paint);
    final path2 = Path()
      ..moveTo(w * .30, h * .96)
      ..cubicTo(w * .70, h * .98, w * .96, h * .70, w * .95, h * .38)
      ..cubicTo(w * .94, h * .18, w * .80, h * .04, w * .62, h * .02)
      ..cubicTo(w * .76, h * .20, w * .78, h * .42, w * .66, h * .58)
      ..cubicTo(w * .54, h * .74, w * .38, h * .82, w * .20, h * .80)
      ..cubicTo(w * .26, h * .88, w * .28, h * .92, w * .30, h * .96)
      ..close();
    canvas.drawPath(path2, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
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
    return Column(children: [
      Expanded(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            for (final d in days)
              Expanded(
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: compact ? 6 : 22),
                  child: LayoutBuilder(builder: (context, c) {
                    final h = (c.maxHeight - 12) * math.sqrt(d.total / maxTotal);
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
    ]);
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
            width: 8,
            height: 8,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
        const SizedBox(width: 5),
        Text(label, style: T.s(11.5, FontWeight.w500, Colors.white)),
      ]);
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
