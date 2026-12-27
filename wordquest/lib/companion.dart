import 'dart:math';
import 'package:flutter/material.dart';
import 'ai.dart';
import 'state.dart';
import 'voice.dart';

enum Mood { happy, excited, sad, thinking, proud }

/// Cartoon AI companion: animated face (blink, bounce, mouth moves while
/// "speaking"), reacts to answers, motivates, and chats via Gemini.
/// Voice uses the phone's English/Arabic TTS engine (honest limit: not a
/// streamed human voice), speaking replies as soon as they arrive.
class Companion extends StatefulWidget {
  final GameState state;
  final Mood mood;
  final String? bubble;
  final double size;
  const Companion({super.key, required this.state, this.mood = Mood.happy, this.bubble, this.size = 92});
  @override
  State<Companion> createState() => _CompanionState();
}

class _CompanionState extends State<Companion> with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 1400))..repeat(reverse: true);
  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Row(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.end, children: [
      GestureDetector(
        onTap: () => showCompanionChat(context, widget.state),
        child: AnimatedBuilder(
          animation: _c,
          builder: (_, __) => Transform.translate(
            offset: Offset(0, sin(_c.value * pi) * -6),
            child: CustomPaint(
              size: Size(widget.size, widget.size),
              painter: _FacePainter(widget.mood, _c.value),
            ),
          ),
        ),
      ),
      if (widget.bubble != null)
        Flexible(
          child: Container(
            margin: const EdgeInsets.only(right: 8, bottom: 18),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: Colors.white,
              border: Border.all(color: const Color(0xFFE3E7F2), width: 1.6),
              borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(18), topRight: Radius.circular(18),
                  bottomLeft: Radius.circular(18), bottomRight: Radius.circular(4)),
              boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 8, offset: Offset(0, 3))],
            ),
            child: Text(widget.bubble!, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: Color(0xFF1E1B2E), height: 1.3)),
          ),
        ),
    ]);
  }
}

class _FacePainter extends CustomPainter {
  final Mood mood;
  final double t;
  _FacePainter(this.mood, this.t);
  @override
  void paint(Canvas c, Size s) {
    final cx = s.width / 2, cy = s.height * .44, r = s.width * .34;
    // feet + legs
    for (final dx in [-r * .42, r * .42]) {
      c.drawRRect(RRect.fromRectAndRadius(
          Rect.fromLTWH(cx + dx - r * .3, s.height * .9, r * .62, r * .26), const Radius.circular(10)),
          Paint()..color = const Color(0xFF1E1B2E));
      c.drawRect(Rect.fromLTWH(cx + dx - r * .18, s.height * .78, r * .36, s.height * .13),
          Paint()..color = const Color(0xFF334155));
    }
    // arms (wave when excited)
    final wave = mood == Mood.excited ? sin(t * pi * 4) * r * .18 : 0.0;
    c.drawLine(Offset(cx - r * .72, cy + r * .95), Offset(cx - r * 1.22, cy + r * 1.42),
        Paint()..color = const Color(0xFFFFBE78)..strokeWidth = r * .34..strokeCap = StrokeCap.round);
    c.drawLine(Offset(cx + r * .72, cy + r * .95), Offset(cx + r * 1.24, cy + r * .42 + wave),
        Paint()..color = const Color(0xFFFFBE78)..strokeWidth = r * .34..strokeCap = StrokeCap.round);
    // body: violet hoodie with pocket + star badge
    c.drawRRect(RRect.fromRectAndRadius(
        Rect.fromLTWH(cx - r * .88, cy + r * .72, r * 1.76, s.height * .24), const Radius.circular(22)),
        Paint()..shader = const LinearGradient(colors: [Color(0xFF8B5CF6), Color(0xFF6D28D9)],
            begin: Alignment.topCenter, end: Alignment.bottomCenter)
            .createShader(Rect.fromLTWH(cx - r, cy + r * .7, r * 2, s.height * .26)));
    c.drawRRect(RRect.fromRectAndRadius(
        Rect.fromLTWH(cx - r * .42, cy + r * 1.28, r * .84, r * .4), const Radius.circular(10)),
        Paint()..color = const Color(0xFF5B21B6));
    c.drawCircle(Offset(cx + r * .48, cy + r * 1.02), r * .2, Paint()..color = const Color(0xFFFFD640));
    c.drawCircle(Offset(cx, cy + r * .12), r, Paint()..color = Colors.black26);
    c.drawCircle(Offset(cx, cy), r, Paint()..shader = const RadialGradient(
        colors: [Color(0xFFFFD9A8), Color(0xFFFFBE78)], center: Alignment(-.4, -.4)).createShader(Rect.fromCircle(center: Offset(cx, cy), radius: r)));
    // hair cap
    c.drawArc(Rect.fromCircle(center: Offset(cx, cy - r * .12), radius: r), pi, pi, true, Paint()..color = const Color(0xFF2D235A));
    // cap brim + star
    c.drawOval(Rect.fromCenter(center: Offset(cx, cy - r * .82), width: r * 1.15, height: r * .3), Paint()..color = const Color(0xFF7C3AED));
    c.drawCircle(Offset(cx, cy - r * .98), r * .14, Paint()..color = const Color(0xFFFFD640));
    // eyes (blink by t)
    final blink = (t > .92) ? .12 : 1.0;
    final eyeY = cy - r * .05;
    for (final dx in [-r * .34, r * .34]) {
      c.drawOval(Rect.fromCenter(center: Offset(cx + dx, eyeY), width: r * .26, height: r * .34 * blink),
          Paint()..color = const Color(0xFF1E1E32));
      if (blink > .5) c.drawCircle(Offset(cx + dx + 3, eyeY - 4), 3, Paint()..color = Colors.white);
    }
    // cheeks
    for (final dx in [-r * .58, r * .58]) {
      c.drawCircle(Offset(cx + dx, cy + r * .3), r * .16, Paint()..color = const Color(0xFFFF8C8C).withValues(alpha: .55));
    }
    // mouth by mood; talking wobble when excited/thinking
    final mouth = Paint()..color = const Color(0xFFA03C3C)..style = PaintingStyle.stroke..strokeWidth = 4..strokeCap = StrokeCap.round;
    final wobble = (mood == Mood.excited || mood == Mood.thinking) ? sin(t * pi * 6) * 3 : 0.0;
    switch (mood) {
      case Mood.sad:
        c.drawArc(Rect.fromCircle(center: Offset(cx, cy + r * .62), radius: r * .3), pi + .4, pi - .8, false, mouth);
      case Mood.excited:
      case Mood.proud:
        c.drawOval(Rect.fromCenter(center: Offset(cx, cy + r * .42), width: r * .5, height: r * .42 + wobble),
            Paint()..color = const Color(0xFF7F1D1D));
        c.drawOval(Rect.fromCenter(center: Offset(cx, cy + r * .52), width: r * .34, height: r * .18),
            Paint()..color = const Color(0xFFFF8C8C));
      default:
        c.drawArc(Rect.fromCircle(center: Offset(cx, cy + r * .22), radius: r * .36), .25, pi - .5, false, mouth);
    }
  }
  @override
  bool shouldRepaint(covariant _FacePainter old) => old.mood != mood || old.t != t;
}

const praiseLines = ['وحش! كمل كده', 'صح يا بطل!', 'برافو عليك!', 'انت بتتقدم بسرعة!', 'جامد! اللي بعده'];
const encourageLines = ['ولا يهمك، جرّب تاني', 'قربت! ركز في الصورة', 'الغلط بيعلّم، كمل', 'خد نفس وحاول تاني'];

Future<void> showCompanionChat(BuildContext context, GameState state) async {
  final controller = TextEditingController();
  final messages = <(bool, String)>[(false, 'أهلًا يا عبدالرحمن! أنا صاحبك في المغامرة. اسألني أي حاجة في الإنجليزي.')];
  await showModalBottomSheet<void>(
    context: context, isScrollControlled: true,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
    builder: (ctx) => StatefulBuilder(builder: (ctx, setSheet) {
      var busy = false;
      Future<void> send() async {
        final text = controller.text.trim();
        if (text.isEmpty || busy) return;
        controller.clear();
        setSheet(() { messages.add((true, text)); busy = true; });
        final reply = await AiHelper.chat(text);
        setSheet(() { messages.add((false, reply)); busy = false; });
        final spoke = await AiVoice.speak(reply);
        if (!spoke) {
          setSheet(() => messages.add((false, 'الصوت الطبيعي مش متاح دلوقتي (نت أو حصة)، فمش هتكلم بصوت روبوت. الرد مكتوب فوق.')));
        }
      }
      return Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
        child: SizedBox(
          height: MediaQuery.of(ctx).size.height * .72,
          child: Column(children: [
            const SizedBox(height: 10),
            Companion(state: state, mood: busy ? Mood.thinking : Mood.happy, size: 74),
            const Text('صاحبك في المغامرة', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900)),
            Expanded(child: ListView.builder(
              padding: const EdgeInsets.all(16), itemCount: messages.length,
              itemBuilder: (_, i) {
                final (mine, text) = messages[i];
                return Align(
                  alignment: mine ? Alignment.centerLeft : Alignment.centerRight,
                  child: Container(
                    margin: const EdgeInsets.symmetric(vertical: 4),
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    constraints: BoxConstraints(maxWidth: MediaQuery.of(ctx).size.width * .78),
                    decoration: BoxDecoration(
                      color: mine ? const Color(0xFF7C3AED) : Theme.of(ctx).colorScheme.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(18)),
                    child: Text(text, style: TextStyle(color: mine ? Colors.white : null, fontSize: 16)),
                  ),
                );
              },
            )),
            if (busy) const LinearProgressIndicator(),
            Padding(
              padding: const EdgeInsets.all(12),
              child: Row(children: [
                Expanded(child: TextField(
                  controller: controller,
                  autocorrect: false, enableSuggestions: false,
                  decoration: InputDecoration(hintText: 'اسأل صاحبك...', border: OutlineInputBorder(borderRadius: BorderRadius.circular(99))),
                  onSubmitted: (_) => send(),
                )),
                const SizedBox(width: 8),
                FloatingActionButton(onPressed: send, child: const Icon(Icons.send_rounded)),
              ]),
            ),
          ]),
        ),
      );
    }),
  );
}
