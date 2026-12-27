import 'dart:math';
import 'package:flutter/material.dart';
import 'data.dart';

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
    final sky1 = HSLColor.fromAHSL(1, hue, .75, .55).toColor();
    final sky2 = HSLColor.fromAHSL(1, (hue + 60) % 360, .8, .35).toColor();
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
    // big first letter landmark
    final letter = w.word.isEmpty ? '?' : w.word[0].toUpperCase();
    final tp = TextPainter(
      text: TextSpan(text: letter, style: TextStyle(fontSize: s.height * .52, fontWeight: FontWeight.w900, color: Colors.white.withValues(alpha: .92),
          shadows: const [Shadow(color: Colors.black38, offset: Offset(3, 4), blurRadius: 6)])),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(c, Offset(s.width / 2 - tp.width / 2, s.height * .3));
    // character face bottom corner (pseudo-3D layered)
    final cx = s.width - 44.0, cy = s.height - 40.0;
    c.drawCircle(Offset(cx, cy + 4), 27, Paint()..color = Colors.black26);
    c.drawCircle(Offset(cx, cy), 27, Paint()..color = const Color(0xFFFFBE78));
    c.drawArc(Rect.fromCircle(center: Offset(cx, cy - 6), radius: 27), pi, pi, true, Paint()..color = const Color(0xFF2D235A));
    c.drawCircle(Offset(cx - 9, cy + 2), 3.4, Paint()..color = const Color(0xFF1E1E32));
    c.drawCircle(Offset(cx + 9, cy + 2), 3.4, Paint()..color = const Color(0xFF1E1E32));
    c.drawArc(Rect.fromCircle(center: Offset(cx, cy + 6), radius: 11), .2, pi - .4, false,
        Paint()..color = const Color(0xFFA03C3C)..style = PaintingStyle.stroke..strokeWidth = 3);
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

/// Big shape-recognizable game button: icon in a circle + label, thick bottom edge.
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
          onTap: onTap, borderRadius: BorderRadius.circular(24),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              gradient: LinearGradient(colors: [color, Color.lerp(color, Colors.black, .25)!]),
              borderRadius: BorderRadius.circular(24),
              boxShadow: [BoxShadow(color: Color.lerp(color, Colors.black, .45)!, offset: const Offset(0, 5))],
            ),
            child: Row(children: [
              Container(
                width: 52, height: 52,
                decoration: BoxDecoration(color: Colors.white.withValues(alpha: .25), shape: BoxShape.circle),
                child: Icon(icon, color: Colors.white, size: 28),
              ),
              const SizedBox(width: 12),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerRight, child: Text(label, maxLines: 1, style: const TextStyle(color: Colors.white, fontSize: 19, fontWeight: FontWeight.w900))),
                if (sub != null) Text(sub!, style: TextStyle(color: Colors.white.withValues(alpha: .85), fontSize: 13)),
              ])),
              const Icon(Icons.play_arrow_rounded, color: Colors.white, size: 30),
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
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(color: color.withValues(alpha: .18), borderRadius: BorderRadius.circular(99),
            border: Border.all(color: color.withValues(alpha: .5))),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, color: color, size: 19), const SizedBox(width: 5),
          Text(value, style: TextStyle(color: color, fontWeight: FontWeight.w900, fontSize: 16)),
        ]),
      );
}

class SectionTitle extends StatelessWidget {
  final String text;
  final IconData icon;
  const SectionTitle(this.text, this.icon, {super.key});
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(4, 20, 4, 10),
        child: Row(children: [
          Icon(icon, size: 26), const SizedBox(width: 8),
          Text(text, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900)),
        ]),
      );
}
