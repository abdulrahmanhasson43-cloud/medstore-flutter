import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'ai.dart';
import 'companion.dart';
import 'data.dart';
import 'sections.dart' show showWordSheet;
import 'state.dart';
import 'widgets.dart';

enum ItemKind { learn, meaningChoice, listenChoice, writeWord, dictation, question, trueFalse, order, anagram, firstLetter, vowelFill, flip }

class _Item {
  final ItemKind kind;
  final WordItem? word;
  final Question? question;
  const _Item(this.kind, {this.word, this.question});
}

/// One entertaining session mixing words + solving + dictation together.
/// mode: today | quiz | dictation | speed | minute | battle | race | tower |
///       exam | boss | mistakes | hard | due | part | unit
class SessionScreen extends StatefulWidget {
  final AppData data;
  final GameState state;
  final String title, mode;
  final List<WordItem> words;
  final List<Question> questions;
  const SessionScreen({super.key, required this.data, required this.state, required this.title,
      required this.mode, this.words = const [], this.questions = const []});
  @override
  State<SessionScreen> createState() => _SessionScreenState();
}

class _SessionScreenState extends State<SessionScreen> {
  final _r = Random();
  late List<_Item> _items;
  int _i = 0, _score = 0, _answered = 0, _enemyHp = 100, _seconds = 0;
  bool? _lastOk;
  String _typed = '', _chosen = '', _aiText = '';
  bool _showTranslation = false, _finished = false, _flipped = false;
  Timer? _timer;
  final _controller = TextEditingController();
  List<String> _options = [];
  List<String> _orderPool = [], _orderPicked = [];

  bool get _timed => ['speed', 'minute', 'battle'].contains(widget.mode);

  @override
  void initState() {
    super.initState();
    _items = _build();
    _prepare();
    if (_timed) {
      _seconds = widget.mode == 'minute' ? 60 : 90;
      _timer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (!mounted) return;
        setState(() => _seconds--);
        if (_seconds <= 0) _finish();
      });
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  List<_Item> _build() {
    final words = [...widget.words]..shuffle(_r);
    final qs = widget.questions.where((q) => q.playable).toList()..shuffle(_r);
    final items = <_Item>[];
    switch (widget.mode) {
      case 'one': // master ONE word: learn -> meaning -> dictation -> write
        for (final w in words.take(1)) {
          items.add(_Item(ItemKind.learn, word: w));
          items.add(_Item(ItemKind.meaningChoice, word: w));
          items.add(_Item(ItemKind.dictation, word: w));
          items.add(_Item(ItemKind.writeWord, word: w));
        }
      case 'dictation':
        for (final w in words.take(12)) {
          items.add(_Item(_r.nextBool() ? ItemKind.dictation : ItemKind.writeWord, word: w));
        }
      case 'quiz':
      case 'exam':
      case 'boss':
      case 'mistakes':
        for (final q in qs.take(widget.mode == 'exam' ? 20 : 12)) {
          items.add(_Item(ItemKind.question, question: q));
        }
      case 'speed':
      case 'minute':
      case 'battle':
      case 'race':
      case 'tower':
        for (var k = 0; k < 20; k++) {
          if (words.isNotEmpty && k.isEven) {
            items.add(_Item(ItemKind.meaningChoice, word: words[k % words.length]));
          } else if (qs.isNotEmpty) {
            items.add(_Item(ItemKind.question, question: qs[k % qs.length]));
          }
        }
      default: // today / part / unit / hard / due — everything together
        var qi = 0;
        for (final w in words.take(12)) {
          items.add(_Item(ItemKind.learn, word: w));
          items.add(_Item(ItemKind.meaningChoice, word: w));
          items.add(_Item(_r.nextBool() ? ItemKind.dictation : ItemKind.writeWord, word: w));
          if (qi < qs.length) items.add(_Item(ItemKind.question, question: qs[qi++]));
          if (_r.nextBool()) items.add(_Item(ItemKind.trueFalse, word: w));
        }
        // extra game flavours on some words
        for (final w in words.take(4)) {
          items.add(_Item([ItemKind.anagram, ItemKind.firstLetter, ItemKind.vowelFill, ItemKind.flip][_r.nextInt(4)], word: w));
        }
        items.shuffle(_r);
        // keep learn before its tests roughly: stable sort learn first per word is complex; cap length
        return items.take(24).toList();
    }
    return items;
  }

  _Item get _item => _items[_i];

  void _prepare() {
    _lastOk = null;
    _typed = '';
    _chosen = '';
    _aiText = '';
    _showTranslation = false;
    _flipped = false;
    _controller.clear();
    _options = [];
    _orderPool = [];
    _orderPicked = [];
    if (_i >= _items.length) return;
    final it = _item;
    if (it.kind == ItemKind.meaningChoice || it.kind == ItemKind.listenChoice) {
      _options = [it.word!.meaning, ...widget.data.distractors(it.word!, 3, _r).map((w) => w.meaning)]..shuffle(_r);
    } else if (it.kind == ItemKind.question) {
      _options = [...it.question!.options]..shuffle(_r); // shuffled every time
    } else if (it.kind == ItemKind.order) {
      _orderPool = it.word!.word.split('')..shuffle(_r);
    }
  }

  Future<void> _sayWord(WordItem w, {bool slow = false}) async {
    final asset = widget.data.audioMap[w.word];
    if (asset != null && !slow && await widget.state.playAsset(asset)) return;
    await widget.state.speak(w.word, slow: slow);
  }

  void _answer(bool ok, {String chosen = ''}) {
    if (_lastOk != null) return;
    setState(() {
      _lastOk = ok;
      _chosen = chosen;
      _answered++;
      if (ok) {
        _score++;
        _enemyHp = max(0, _enemyHp - 12);
      }
    });
    final it = _item;
    if (ok) {
      widget.state.reward(unit: it.word?.unit ?? it.question?.unit ?? 0);
    } else {
      widget.state.penalize();
      if (it.question != null) widget.state.addMistake(it.question!.stem);
    }
    if (it.word != null) widget.state.srsAnswer(it.word!.word, ok);
    if (widget.mode == 'battle' && _enemyHp <= 0) _finish();
  }

  void _next() {
    if (_i + 1 >= _items.length) {
      _finish();
    } else {
      setState(() {
        _i++;
        _prepare();
      });
    }
  }

  void _finish() {
    _timer?.cancel();
    if (_finished) return;
    setState(() => _finished = true);
    widget.state.sessions++;
    widget.state.stars += _score >= 8 ? 3 : (_score >= 5 ? 2 : 1);
    widget.state.gems += _score * 2;
    widget.state.refresh();
  }

  @override
  Widget build(BuildContext context) {
    final st = widget.state;
    if (_items.isEmpty) {
      return Scaffold(appBar: AppBar(title: Text(widget.title)),
          body: const Center(child: Text('مفيش محتوى هنا دلوقتي، جرّب قسم تاني', style: TextStyle(fontSize: 19))));
    }
    if (_finished) return _result(context);
    final it = _item;
    final mood = _lastOk == null ? Mood.happy : (_lastOk! ? Mood.excited : Mood.sad);
    final bubble = _lastOk == null
        ? (widget.mode == 'battle' ? 'اضرب الوحش بالإجابة الصح!' : 'يلا بينا، انت تقدر!')
        : (_lastOk! ? praiseLines[_r.nextInt(praiseLines.length)] : encourageLines[_r.nextInt(encourageLines.length)]);
    return Scaffold(
      appBar: AppBar(title: Text(widget.title), actions: [
        StatPill(icon: Icons.favorite, value: '${st.hearts}', color: Colors.redAccent),
        const SizedBox(width: 6),
        StatPill(icon: Icons.star, value: '${st.points}', color: Colors.amber),
        const SizedBox(width: 10),
      ]),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        LinearProgressIndicator(value: (_i + 1) / _items.length, minHeight: 12, color: const Color(0xFF7C3AED), backgroundColor: kLine, borderRadius: BorderRadius.circular(99)),
        const SizedBox(height: 8),
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Text('${_i + 1} / ${_items.length}', style: const TextStyle(fontWeight: FontWeight.w900)),
          if (_timed) StatPill(icon: Icons.timer, value: '$_seconds', color: Colors.deepOrange),
          if (st.combo >= 3) StatPill(icon: Icons.local_fire_department, value: 'كومبو ${st.combo}', color: Colors.orange),
        ]),
        if (widget.mode == 'battle') ...[
          const SizedBox(height: 8),
          ClipRRect(borderRadius: BorderRadius.circular(18), child: Image.asset('assets/img/battle.png', height: 110, width: double.infinity, fit: BoxFit.cover)),
          LinearProgressIndicator(value: _enemyHp / 100, minHeight: 14, color: Colors.red, borderRadius: BorderRadius.circular(99)),
          Text('صحة الوحش $_enemyHp', style: const TextStyle(fontWeight: FontWeight.w900)),
        ],
        if (widget.mode == 'race' || widget.mode == 'tower') ...[
          const SizedBox(height: 8),
          ClipRRect(borderRadius: BorderRadius.circular(18),
              child: Image.asset(widget.mode == 'race' ? 'assets/img/race.png' : 'assets/img/tower.png', height: 110, width: double.infinity, fit: BoxFit.cover)),
          LinearProgressIndicator(value: _items.isEmpty ? 0 : _score / max(1, _items.length), minHeight: 14, color: Colors.green, borderRadius: BorderRadius.circular(99)),
        ],
        const SizedBox(height: 10),
        Companion(state: st, mood: mood, bubble: bubble, size: 78),
        const SizedBox(height: 14),
        _body(it),
        if (_lastOk != null) ...[
          const SizedBox(height: 16),
          _feedback(it),
        ],
      ]),
    );
  }

  Widget _body(_Item it) {
    switch (it.kind) {
      case ItemKind.learn:
      case ItemKind.flip:
        final w = it.word!;
        return Column(children: [
          WordImage(word: w, height: 200),
          const SizedBox(height: 12),
          if (it.kind == ItemKind.flip && !_flipped)
            GameButton(icon: Icons.flip, label: 'اقلب الكارت', color: const Color(0xFF7C3AED),
                onTap: () => setState(() => _flipped = true))
          else ...[
            Text(w.word, style: const TextStyle(fontSize: 38, fontWeight: FontWeight.w900), textDirection: TextDirection.ltr),
            Text(w.meaning, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w700)),
            Text('وحدة ${w.unit} • ${w.source}', style: const TextStyle(color: Colors.grey)),
            const SizedBox(height: 12),
            Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              IconButton.filled(onPressed: () => _sayWord(w), icon: const Icon(Icons.volume_up), iconSize: 30),
              IconButton.filledTonal(onPressed: () => _sayWord(w, slow: true), icon: const Icon(Icons.slow_motion_video), iconSize: 30),
              IconButton.filledTonal(
                  onPressed: () { widget.state.addUnknown(w.word); ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('اتحفظت في كلماتي الصعبة'))); },
                  icon: const Icon(Icons.bookmark_add), iconSize: 30),
            ]),
            const SizedBox(height: 12),
            GameButton(icon: Icons.arrow_forward, label: 'فهمتها، اللي بعده', color: const Color(0xFF16A34A),
                onTap: () { widget.state.reward(pts: 2, unit: w.unit); _next(); }),
          ],
        ]);
      case ItemKind.meaningChoice:
      case ItemKind.listenChoice:
        final w = it.word!;
        return Column(children: [
          WordImage(word: w, height: 170),
          const SizedBox(height: 10),
          Text(it.kind == ItemKind.listenChoice ? 'اسمع واختار المعنى' : w.word,
              style: const TextStyle(fontSize: 34, fontWeight: FontWeight.w900), textDirection: TextDirection.ltr),
          IconButton.filled(onPressed: () => _sayWord(w), icon: const Icon(Icons.volume_up), iconSize: 30),
          const SizedBox(height: 8),
          for (final o in _options) _optionButton(o, o == w.meaning),
        ]);
      case ItemKind.writeWord:
      case ItemKind.dictation:
      case ItemKind.anagram:
      case ItemKind.firstLetter:
      case ItemKind.vowelFill:
        final w = it.word!;
        final prompt = switch (it.kind) {
          ItemKind.writeWord => 'اكتب الكلمة بالإنجليزي: ${w.meaning}',
          ItemKind.dictation => 'اسمع واكتب الكلمة',
          ItemKind.anagram => 'رتب الحروف: ${(w.word.split('')..shuffle(_r)).join(' ')}',
          ItemKind.firstLetter => 'الكلمة بتبدأ بـ ${w.word[0].toUpperCase()} ومعناها ${w.meaning}',
          _ => 'أكمل الحروف الناقصة: ${w.word.replaceAll(RegExp(r'[aeiou]', caseSensitive: false), '_')}',
        };
        return Column(children: [
          WordImage(word: w, height: 170),
          const SizedBox(height: 10),
          Text(prompt, style: const TextStyle(fontSize: 23, fontWeight: FontWeight.w900), textAlign: TextAlign.center),
          if (it.kind == ItemKind.dictation)
            Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              IconButton.filled(onPressed: () => _sayWord(w), icon: const Icon(Icons.volume_up), iconSize: 32),
              IconButton.filledTonal(onPressed: () => _sayWord(w, slow: true), icon: const Icon(Icons.slow_motion_video), iconSize: 32),
            ]),
          const SizedBox(height: 12),
          TextField(
            controller: _controller,
            autocorrect: false,
            enableSuggestions: false,
            textCapitalization: TextCapitalization.none,
            textDirection: TextDirection.ltr,
            style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w900),
            decoration: InputDecoration(
              hintText: 'اكتب هنا بكيبورد الموبايل',
              filled: true, border: OutlineInputBorder(borderRadius: BorderRadius.circular(20)),
            ),
            onSubmitted: (_) => _submitWrite(w),
          ),
          const SizedBox(height: 12),
          GameButton(icon: Icons.check_circle, label: 'سلّم', color: const Color(0xFF7C3AED), onTap: () => _submitWrite(w)),
        ]);
      case ItemKind.trueFalse:
        final w = it.word!;
        final shown = _r.nextBool() ? w.meaning : widget.data.distractors(w, 1, _r).first.meaning;
        final isTrue = shown == w.meaning;
        return Column(children: [
          WordImage(word: w, height: 170),
          const SizedBox(height: 10),
          Text('${w.word} = $shown', style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w900)),
          const SizedBox(height: 14),
          Row(children: [
            Expanded(child: GameButton(icon: Icons.check, label: 'صح', color: const Color(0xFF16A34A), onTap: () => _answer(isTrue))),
            const SizedBox(width: 12),
            Expanded(child: GameButton(icon: Icons.close, label: 'غلط', color: const Color(0xFFDC2626), onTap: () => _answer(!isTrue))),
          ]),
        ]);
      case ItemKind.question:
        final q = it.question!;
        return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(24), border: Border.all(color: kLine, width: 1.8)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(q.stem, style: const TextStyle(fontSize: 23, fontWeight: FontWeight.w800), textDirection: TextDirection.ltr),
              const SizedBox(height: 8),
              Text('${q.source} • وحدة ${q.unit} • ${q.topic}', style: const TextStyle(color: Colors.grey, fontSize: 13)),
              Row(children: [
                TextButton.icon(onPressed: () => widget.state.speak(q.stem.replaceAll('............', 'blank')),
                    icon: const Icon(Icons.volume_up), label: const Text('اسمع الجملة')),
                TextButton.icon(
                    onPressed: () => setState(() => _showTranslation = !_showTranslation),
                    icon: const Icon(Icons.translate), label: const Text('ترجم لما تتزنق')),
              ]),
              if (_showTranslation)
                const Text('ترجمة مساعدة: ركز على الكلمات اللي تعرفها حوالين الفراغ، هي مفتاح الإجابة.',
                    style: TextStyle(fontSize: 15)),
            ]),
          ),
          const SizedBox(height: 12),
          for (final o in _options) _optionButton(o, o == q.answer, ltr: true),
        ]);
      case ItemKind.order:
        return const SizedBox.shrink();
    }
  }

  void _submitWrite(WordItem w) {
    _typed = _controller.text;
    _answer(_typed.trim().toLowerCase() == w.word.trim().toLowerCase(), chosen: _typed);
  }

  Widget _optionButton(String text, bool isCorrect, {bool ltr = false}) {
    Color? bg;
    if (_lastOk != null) {
      if (isCorrect) bg = const Color(0xFF16A34A);
      else if (_chosen == text) bg = const Color(0xFFDC2626);
    }
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Material(
        color: bg ?? Colors.white,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: () => _answer(isCorrect, chosen: text),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
            decoration: BoxDecoration(color: bg ?? Colors.white, borderRadius: BorderRadius.circular(20),
                border: Border.all(color: bg ?? kLine, width: 2),
                boxShadow: [BoxShadow(color: bg != null ? Color.lerp(bg, Colors.black, .3)! : kLine,
                    offset: const Offset(0, 4))]),
            child: Row(children: [
              Icon(_lastOk != null && isCorrect ? Icons.check_circle : Icons.circle_outlined,
                  color: bg != null ? Colors.white : kMuted),
              const SizedBox(width: 12),
              Expanded(child: Text(text, textDirection: ltr ? TextDirection.ltr : null,
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: bg != null ? Colors.white : null))),
            ]),
          ),
        ),
      ),
    );
  }

  Widget _feedback(_Item it) {
    final ok = _lastOk!;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: (ok ? Colors.green : Colors.red).withValues(alpha: .14),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: ok ? Colors.green : Colors.red, width: 2),
      ),
      child: Column(children: [
        Text(ok ? 'صح! أحسنت' : 'غلط، بص على الصح وافتكره بالصورة',
            style: TextStyle(fontSize: 21, fontWeight: FontWeight.w900, color: ok ? Colors.green : Colors.red)),
        if (it.word != null) ...[
          const SizedBox(height: 8),
          WordImage(word: it.word!, height: 130),
          const SizedBox(height: 8),
          Text('${it.word!.word} = ${it.word!.meaning}', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900)),
          Text(widget.data.oneSentence(it.word!), textDirection: TextDirection.ltr,
              textAlign: TextAlign.center, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
          if (_typed.isNotEmpty) ...[
            const SizedBox(height: 8),
            LetterCorrection(typed: _typed, correct: it.word!.word),
            const Text('الأخضر صح في مكانه، والأحمر حرف غلط أو ناقص', style: TextStyle(color: Colors.grey)),
          ],
        ],
        if (it.question != null)
          Text('الإجابة الصح: ${it.question!.answer}', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900)),
        if (_aiText.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 10), child: Text(_aiText, style: const TextStyle(fontSize: 16))),
        const SizedBox(height: 12),
        Wrap(spacing: 8, runSpacing: 8, alignment: WrapAlignment.center, children: [
          FilledButton.tonalIcon(
            onPressed: () async {
              setState(() => _aiText = 'صاحبك بيفكر...');
              final t = it.question != null
                  ? await AiHelper.explainMistake(it.question!.stem, _chosen, it.question!.answer)
                  : await AiHelper.wordStory(it.word!.word, it.word!.meaning);
              if (mounted) setState(() => _aiText = t);
            },
            icon: const Icon(Icons.psychology), label: const Text('اشرح لي يا صاحبي')),
          if (it.question != null && widget.data.lookup(it.question!.answer) != null)
            FilledButton.tonalIcon(
              onPressed: () => showWordSheet(context, widget.data, widget.state,
                  widget.data.lookup(it.question!.answer)!),
              icon: const Icon(Icons.edit_note), label: const Text('سمّع كلمة الإجابة')),
          if (it.word != null)
            FilledButton.tonalIcon(
              onPressed: () { widget.state.addUnknown(it.word!.word); ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('اتحفظت للمراجعة'))); },
              icon: const Icon(Icons.bookmark_add), label: const Text('مش عارفها')),
          FilledButton.icon(onPressed: _next, icon: const Icon(Icons.arrow_forward), label: const Text('اللي بعده')),
        ]),
      ]),
    );
  }

  Widget _result(BuildContext context) {
    final st = widget.state;
    return Scaffold(
      body: SafeArea(
        child: ListView(padding: const EdgeInsets.all(20), children: [
          ClipRRect(borderRadius: BorderRadius.circular(28), child: Image.asset('assets/img/box.png', height: 210, width: double.infinity, fit: BoxFit.cover)),
          const SizedBox(height: 16),
          Companion(state: st, mood: Mood.proud, bubble: 'خلصت الجلسة يا بطل!', size: 96),
          const SizedBox(height: 16),
          Text('نتيجتك: $_score صح من $_answered', style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w900), textAlign: TextAlign.center),
          const SizedBox(height: 10),
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            for (var i = 0; i < 3; i++)
              Icon(Icons.star, size: 52, color: i < (_score >= 8 ? 3 : _score >= 5 ? 2 : 1) ? Colors.amber : Colors.grey),
          ]),
          const SizedBox(height: 12),
          Wrap(spacing: 8, alignment: WrapAlignment.center, children: [
            StatPill(icon: Icons.star, value: '${st.points} نقطة', color: Colors.amber),
            StatPill(icon: Icons.diamond, value: '${st.gems} جوهرة', color: Colors.cyan),
            StatPill(icon: Icons.local_fire_department, value: '${st.streak} يوم', color: Colors.orange),
          ]),
          const SizedBox(height: 22),
          GameButton(icon: Icons.replay, label: 'العب تاني', color: const Color(0xFF7C3AED),
              onTap: () => Navigator.pushReplacement(context, MaterialPageRoute(
                  builder: (_) => SessionScreen(data: widget.data, state: st, title: widget.title, mode: widget.mode, words: widget.words, questions: widget.questions)))),
          const SizedBox(height: 12),
          GameButton(icon: Icons.home, label: 'ارجع للرئيسية', color: const Color(0xFF16A34A),
              onTap: () => Navigator.popUntil(context, (r) => r.isFirst)),
        ]),
      ),
    );
  }
}

/// Matching game: tap word then meaning.
class MatchingScreen extends StatefulWidget {
  final AppData data;
  final GameState state;
  final List<WordItem> words;
  const MatchingScreen({super.key, required this.data, required this.state, required this.words});
  @override
  State<MatchingScreen> createState() => _MatchingScreenState();
}

class _MatchingScreenState extends State<MatchingScreen> {
  late List<WordItem> _words;
  late List<String> _meanings;
  String? _pickedWord;
  final Set<String> _done = {};
  @override
  void initState() {
    super.initState();
    _words = ([...widget.words]..shuffle()).take(6).toList();
    _meanings = _words.map((w) => w.meaning).toList()..shuffle();
  }
  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('مطابقة الكلمات')),
        body: ListView(padding: const EdgeInsets.all(16), children: [
          Companion(state: widget.state, bubble: 'وصّل كل كلمة بمعناها', size: 76),
          const SizedBox(height: 14),
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(child: Column(children: [
              for (final w in _words)
                Padding(padding: const EdgeInsets.symmetric(vertical: 5), child: FilledButton.tonal(
                  onPressed: _done.contains(w.word) ? null : () => setState(() => _pickedWord = w.word),
                  style: FilledButton.styleFrom(backgroundColor: _pickedWord == w.word ? Colors.amber : null, minimumSize: const Size.fromHeight(56)),
                  child: Text(w.word, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w900)))),
            ])),
            const SizedBox(width: 12),
            Expanded(child: Column(children: [
              for (final m in _meanings)
                Padding(padding: const EdgeInsets.symmetric(vertical: 5), child: FilledButton.tonal(
                  onPressed: () {
                    final w = _words.where((x) => x.word == _pickedWord).firstOrNull;
                    if (w == null) return;
                    if (w.meaning == m) {
                      setState(() { _done.add(w.word); _pickedWord = null; });
                      widget.state.reward(unit: w.unit);
                      widget.state.srsAnswer(w.word, true);
                      if (_done.length == _words.length) {
                        showDialog<void>(context: context, builder: (_) => AlertDialog(
                          title: const Text('كسبت!'), content: const Text('وصّلت كل الكلمات صح'),
                          actions: [FilledButton(onPressed: () { Navigator.pop(context); Navigator.pop(context); }, child: const Text('تمام'))]));
                      }
                    } else {
                      widget.state.penalize();
                      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('مش دي، جرّب تاني')));
                    }
                  },
                  style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(56)),
                  child: Text(m, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)))),
            ])),
          ]),
        ]),
      );
}
