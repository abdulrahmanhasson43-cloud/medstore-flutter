import 'dart:math';
import 'package:flutter/material.dart';
import 'data.dart';

const kBg = Color(0xFFF6F8FF);
const kInk = Color(0xFF1E1B2E);
const kMuted = Color(0xFF6B7280);
const kLine = Color(0xFFE3E7F2);
const kGreen = Color(0xFF22C55E);

const palettes = <String, List<Color>>{
  'violet': [Color(0xFF7C3AED), Color(0xFFEC4899), Color(0xFF06B6D4)],
  'ocean': [Color(0xFF0369A1), Color(0xFF06B6D4), Color(0xFF34D399)],
  'sunset': [Color(0xFFEA580C), Color(0xFFDB2777), Color(0xFFFACC15)],
  'forest': [Color(0xFF15803D), Color(0xFF65A30D), Color(0xFF14B8A6)],
  'night': [Color(0xFF312E81), Color(0xFF7C3AED), Color(0xFF38BDF8)],
};

/// Every word gets its own generated illustration (deterministic per word):
/// sky, sun/moon, mountains, trees, a character and the word's first letter
/// as a big landmark — so the picture is tied to the word in memory.
class WordImage extends StatelessWidget {
  final WordItem word;
  final double height;
  const WordImage({super.key, required this.word, this.height = 170});
  @override
  Widget build(BuildContext context) => ClipRRect(
        borderRadius: BorderRadius.circular(22),
        child: CustomPaint(size: Size(double.infinity, height), painter: _WordPainter(word)),
      );
}

class _WordPainter extends CustomPainter {
  final WordItem w;
  _WordPainter(this.w);
  @override
  void paint(Canvas c, Size s) {
    final seed = w.word.codeUnits.fold<int>(7, (a, b) => a * 31 + b);
    final r = Random(seed);
    final hues = [265, 200, 150, 25, 330, 180, 45, 285];
    final hue = hues[seed % hues.length].toDouble();
    final sky1 = HSLColor.fromAHSL(1, hue, .72, .68).toColor();
    final sky2 = HSLColor.fromAHSL(1, (hue + 60) % 360, .75, .5).toColor();
    c.drawRect(Offset.zero & s, Paint()..shader = LinearGradient(colors: [sky1, sky2], begin: Alignment.topCenter, end: Alignment.bottomCenter).createShader(Offset.zero & s));
    // stars / bubbles
    final star = Paint()..color = Colors.white.withValues(alpha: .65);
    for (var i = 0; i < 26; i++) {
      c.drawCircle(Offset(r.nextDouble() * s.width, r.nextDouble() * s.height * .55), 1.5 + r.nextDouble() * 3, star);
    }
    // sun
    final sunX = s.width * (.18 + r.nextDouble() * .64);
    c.drawCircle(Offset(sunX, s.height * .3), 30, Paint()..color = const Color(0xFFFFD640));
    c.drawCircle(Offset(sunX, s.height * .3), 22, Paint()..color = const Color(0xFFFFEC8C));
    // mountains
    for (var layer = 0; layer < 2; layer++) {
      final p = Path()..moveTo(0, s.height);
      for (var x = 0.0; x <= s.width; x += s.width / 5) {
        p.lineTo(x, s.height * (.62 + layer * .13) - r.nextDouble() * s.height * .18);
      }
      p.lineTo(s.width, s.height);
      p.close();
      c.drawPath(p, Paint()..color = HSLColor.fromAHSL(1, hue, .55, layer == 0 ? .32 : .22).toColor());
    }
    // trees
    for (var i = 0; i < 5; i++) {
      final x = 24 + r.nextDouble() * (s.width - 48);
      final y = s.height * (.78 + r.nextDouble() * .12);
      c.drawRect(Rect.fromLTWH(x - 3, y, 6, 22), Paint()..color = const Color(0xFF5A3720));
      final tree = Path()
        ..moveTo(x - 18, y + 4)..lineTo(x + 18, y + 4)..lineTo(x, y - 42)..close();
      c.drawPath(tree, Paint()..color = const Color(0xFF16A34A));
    }
    // big first letter in a badge — the memory hook, never covered
    final letter = w.word.isEmpty ? '?' : w.word[0].toUpperCase();
    final bc = Offset(s.width / 2, s.height * .44);
    final br = s.height * .3;
    c.drawCircle(bc + const Offset(0, 5), br, Paint()..color = Colors.black26);
    c.drawCircle(bc, br, Paint()..color = Colors.white);
    c.drawCircle(bc, br, Paint()..color = sky2..style = PaintingStyle.stroke..strokeWidth = 5);
    final tp = TextPainter(
      text: TextSpan(text: letter, style: TextStyle(fontFamily: 'Cairo', fontSize: br * 1.15,
          fontWeight: FontWeight.w900, color: sky2)),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(c, Offset(bc.dx - tp.width / 2, bc.dy - tp.height / 2));
  }
  @override
  bool shouldRepaint(covariant _WordPainter old) => old.w.word != w.word;
}

/// Letter-by-letter correction tied to the word image: green = right place,
/// red = wrong/missing letter, shown under the picture so he remembers.
class LetterCorrection extends StatelessWidget {
  final String typed, correct;
  const LetterCorrection({super.key, required this.typed, required this.correct});
  @override
  Widget build(BuildContext context) {
    final t = typed.trim().toLowerCase();
    final c = correct.trim().toLowerCase();
    return Wrap(
      spacing: 5, runSpacing: 5, alignment: WrapAlignment.center,
      children: [
        for (var i = 0; i < c.length; i++)
          Container(
            width: 34, height: 44,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: (i < t.length && t[i] == c[i]) ? const Color(0xFF16A34A) : const Color(0xFFDC2626),
              borderRadius: BorderRadius.circular(10),
              boxShadow: const [BoxShadow(color: Colors.black26, offset: Offset(0, 3), blurRadius: 4)],
            ),
            child: Text(c[i], style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w900)),
          ),
        if (t.length > c.length)
          for (var i = c.length; i < t.length; i++)
            Container(
              width: 34, height: 44, alignment: Alignment.center,
              decoration: BoxDecoration(color: const Color(0xFF6B7280), borderRadius: BorderRadius.circular(10)),
              child: Text(t[i], style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w900,
                  decoration: TextDecoration.lineThrough)),
            ),
      ],
    );
  }
}

/// Chunky game button: one icon badge + label on a single line, thick
/// bottom edge like real game apps. Label never wraps or splits.
class GameButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback? onTap;
  final String? sub;
  const GameButton({super.key, required this.icon, required this.label, required this.color, this.onTap, this.sub});
  @override
  Widget build(BuildContext context) => Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap, borderRadius: BorderRadius.circular(20),
          child: Container(
            constraints: const BoxConstraints(minHeight: 68),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(20),
              boxShadow: [BoxShadow(color: Color.lerp(color, Colors.black, .38)!, offset: const Offset(0, 5))],
            ),
            child: Row(children: [
              Container(
                width: 44, height: 44,
                decoration: BoxDecoration(color: Colors.white.withValues(alpha: .28), shape: BoxShape.circle),
                child: Icon(icon, color: Colors.white, size: 26),
              ),
              const SizedBox(width: 10),
              Expanded(child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  FittedBox(fit: BoxFit.scaleDown, alignment: AlignmentDirectional.centerStart,
                      child: Text(label, maxLines: 1, softWrap: false,
                          style: const TextStyle(color: Colors.white, fontSize: 19, fontWeight: FontWeight.w900))),
                  if (sub != null)
                    FittedBox(fit: BoxFit.scaleDown, alignment: AlignmentDirectional.centerStart,
                        child: Text(sub!, maxLines: 1, softWrap: false,
                            style: TextStyle(color: Colors.white.withValues(alpha: .92), fontSize: 13, fontWeight: FontWeight.w700))),
                ],
              )),
            ]),
          ),
        ),
      );
}

class StatPill extends StatelessWidget {
  final IconData icon;
  final String value;
  final Color color;
  const StatPill({super.key, required this.icon, required this.value, required this.color});
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
            color: Theme.of(context).brightness == Brightness.dark
                ? color.withValues(alpha: .2) : Colors.white,
            borderRadius: BorderRadius.circular(99),
            border: Border.all(color: kLine, width: 1.6)),
        child: Row(mainAxisSize: MainAxisSize.min, mainAxisAlignment: MainAxisAlignment.center, children: [
          Icon(icon, color: color, size: 20), const SizedBox(width: 4),
          Flexible(child: FittedBox(fit: BoxFit.scaleDown,
              child: Text(value, maxLines: 1, softWrap: false,
                  style: TextStyle(color: color, fontWeight: FontWeight.w900, fontSize: 16)))),
        ]),
      );
}

class SectionTitle extends StatelessWidget {
  final String text;
  final IconData icon;
  const SectionTitle(this.text, this.icon, {super.key});
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(2, 24, 2, 12),
        child: Row(children: [
          Container(width: 38, height: 38,
              decoration: BoxDecoration(color: const Color(0xFF7C3AED).withValues(alpha: .12),
                  borderRadius: BorderRadius.circular(12)),
              child: Icon(icon, size: 22, color: const Color(0xFF7C3AED))),
          const SizedBox(width: 10),
          Expanded(child: Text(text, maxLines: 1, softWrap: false, overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w900))),
        ]),
      );
}
