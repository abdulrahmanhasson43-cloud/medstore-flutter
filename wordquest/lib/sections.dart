import 'dart:async';
import 'package:flutter/material.dart';
import 'ai.dart';
import 'data.dart';
import 'games.dart';
import 'state.dart';
import 'widgets.dart';

void pushPage(BuildContext context, Widget page) => Navigator.push(context,
    MaterialPageRoute(builder: (_) => Directionality(textDirection: TextDirection.rtl, child: page)));

void openWordSession(BuildContext context, AppData data, GameState state,
    String title, String mode, List<WordItem> words, [List<Question> qs = const []]) {
  pushPage(context, SessionScreen(data: data, state: state, title: title, mode: mode,
      words: words, questions: qs));
}

/// Any word, anywhere: tap -> meaning, picture, listen, dictation,
/// unknown/master in ONE sentence. This is the unified word hub.
void showWordSheet(BuildContext context, AppData data, GameState state, WordItem w) {
  final sentence = data.oneSentence(w);
  showModalBottomSheet<void>(
    context: context, isScrollControlled: true,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
    builder: (sheetCtx) => Directionality(
      textDirection: TextDirection.rtl,
      child: SafeArea(child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 14, 18, 22),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          WordImage(word: w, height: 150),
          const SizedBox(height: 10),
          Text(w.word, textAlign: TextAlign.center, textDirection: TextDirection.ltr,
              style: const TextStyle(fontSize: 36, fontWeight: FontWeight.w900)),
          Text(w.meaning, textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 23, fontWeight: FontWeight.w800)),
          Text(w.unit > 0 ? 'وحدة ${w.unit} • ${w.source}' : w.source,
              textAlign: TextAlign.center, style: const TextStyle(color: kMuted, fontWeight: FontWeight.w700)),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(color: const Color(0xFF7C3AED).withValues(alpha: .09),
                borderRadius: BorderRadius.circular(18), border: Border.all(color: kLine, width: 1.6)),
            child: Column(children: [
              const Text('جملة واحدة تثبّتها', style: TextStyle(fontWeight: FontWeight.w900, color: Color(0xFF7C3AED))),
              const SizedBox(height: 4),
              Text(sentence, textAlign: TextAlign.center, textDirection: TextDirection.ltr,
                  style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800)),
            ]),
          ),
          const SizedBox(height: 14),
          Row(children: [
            Expanded(child: GameButton(icon: Icons.edit_note, label: 'سمّعها', color: const Color(0xFFEC4899),
                onTap: () { Navigator.pop(sheetCtx);
                  openWordSession(context, data, state, 'تسميع: ${w.word}', 'one', [w]); })),
            const SizedBox(width: 10),
            Expanded(child: GameButton(icon: Icons.volume_up, label: 'اسمعها', color: const Color(0xFF0891B2),
                onTap: () async {
                  final asset = data.audioMap[w.word];
                  if (asset == null || !await state.playAsset(asset)) await state.speak(w.word);
                })),
          ]),
          const SizedBox(height: 10),
          Row(children: [
            Expanded(child: GameButton(icon: Icons.bookmark_add, label: 'مش عارفها', color: const Color(0xFFEA580C),
                onTap: () { state.addUnknown(w.word); state.srsAnswer(w.word, false);
                  ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('اتحفظت، هترجع لك بكرة في المراجعة'))); })),
            const SizedBox(width: 10),
            Expanded(child: GameButton(icon: Icons.psychology, label: 'اشرحها بسرعة', color: const Color(0xFF7C3AED),
                onTap: () async {
                  final t = await AiHelper.wordStory(w.word, w.meaning);
                  if (sheetCtx.mounted) {
                    showDialog<void>(context: sheetCtx, builder: (_) => AlertDialog(
                        title: Text(w.word), content: Text(t),
                        actions: [FilledButton(onPressed: () => Navigator.pop(sheetCtx), child: const Text('تمام'))]));
                  }
                })),
          ]),
        ]),
      )),
    ),
  );
}

/// Instant search over everything (unit words + 8,115 dictionary).
/// Local ranked results appear as he types; AI only enriches, never blocks.
class SearchPage extends StatefulWidget {
  final AppData data;
  final GameState state;
  const SearchPage({super.key, required this.data, required this.state});
  @override
  State<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends State<SearchPage> {
  List<WordItem> results = const [];
  Timer? _debounce;
  String _q = '';

  void _onChanged(String v) {
    _q = v;
    _debounce?.cancel();
    // 60ms debounce: fast enough to feel instant, no rebuild per keystroke storm
    _debounce = Timer(const Duration(milliseconds: 60), () {
      if (mounted) setState(() => results = widget.data.search(_q));
    });
  }

  @override
  void dispose() { _debounce?.cancel(); super.dispose(); }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('بحث سريع')),
        body: Column(children: [
          Padding(padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
            child: TextField(
              autofocus: true, autocorrect: false, enableSuggestions: false,
              decoration: InputDecoration(
                  hintText: 'اكتب كلمة إنجليزي أو معنى عربي…', contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                  prefixIcon: const Icon(Icons.search),
                  filled: true, fillColor: Colors.white,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(99))),
              onChanged: _onChanged,
            )),
          if (_q.trim().isNotEmpty)
            Padding(padding: const EdgeInsets.symmetric(horizontal: 18),
              child: Align(alignment: AlignmentDirectional.centerStart,
                  child: Text('${results.length} نتيجة — دوس على أي كلمة تتسمّع وتتعلّم',
                      style: const TextStyle(fontWeight: FontWeight.w800, color: kMuted)))),
          Expanded(child: results.isEmpty
              ? Center(child: Text(_q.trim().isEmpty
                  ? 'ابحث في ${widget.data.allWords.length} كلمة'
                  : 'مفيش نتيجة محلية، جرّب حروف أقل',
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: kMuted)))
              : ListView.builder(
                  padding: const EdgeInsets.all(14),
                  itemCount: results.length,
                  itemBuilder: (_, i) {
                    final w = results[i];
                    return Card(
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
                      child: ListTile(
                        leading: SizedBox(width: 74, child: WordImage(word: w, height: 56)),
                        title: Text(w.word, textDirection: TextDirection.ltr,
                            style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w900)),
                        subtitle: Text('${w.meaning}${w.unit > 0 ? ' • وحدة ${w.unit}' : ' • قاموس'}',
                            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                        trailing: IconButton.filledTonal(
                            icon: const Icon(Icons.edit_note),
                            tooltip: 'تسميع',
                            onPressed: () => openWordSession(context, widget.data, widget.state,
                                'تسميع: ${w.word}', 'one', [w])),
                        onTap: () => showWordSheet(context, widget.data, widget.state, w),
                      ),
                    );
                  })),
        ]),
      );
}

class SectionDef {
  final String id, title, sub;
  final IconData icon;
  final Color color;
  const SectionDef(this.id, this.title, this.sub, this.icon, this.color);
}

const sectionDefs = <SectionDef>[
  SectionDef('tenses', 'الأزمنة', '20 زمن بخلاصة وأمثلة', Icons.schedule, Color(0xFF0891B2)),
  SectionDef('object', 'المفعول والروابط', 'المفعول وروابط الجملة والاستنتاج', Icons.link, Color(0xFFDB2777)),
  SectionDef('passages', 'حل قطع', '111 قطعة كقصة وأسئلة', Icons.auto_stories, Color(0xFF0F766E)),
  SectionDef('grammar', 'جرامر وتريكات', 'استنتاج وشفرات حل', Icons.psychology, Color(0xFF7C3AED)),
  SectionDef('pairs', 'كلمات بتتلخبط', 'ship ولا sheep؟', Icons.compare_arrows, Color(0xFFEA580C)),
  SectionDef('defs', 'تعريفات الكتب', '728 تعريف بجملة', Icons.menu_book, Color(0xFF0369A1)),
  SectionDef('episodes', 'حلقات التأسيس', '18 حلقة من الصفر', Icons.school, Color(0xFF16A34A)),
  SectionDef('lessons', 'إزاي تحل', 'دروس حل قصيرة', Icons.lightbulb, Color(0xFFD97706)),
  SectionDef('dict', 'القاموس الكامل', '8,115 كلمة', Icons.library_books, Color(0xFF9333EA)),
  SectionDef('templates', 'قوالب الكتابة', '12 قالب مقالي', Icons.edit_document, Color(0xFF2563EB)),
];

SectionDef dailySection() =>
    sectionDefs[DateTime.now().difference(DateTime(DateTime.now().year)).inDays % sectionDefs.length];

void openSection(BuildContext context, AppData data, GameState state, SectionDef s) {
  pushPage(context, SectionPage(data: data, state: state, section: s));
}

/// Unified content sections: every item links back to words/dictation/quiz.
class SectionPage extends StatelessWidget {
  final AppData data;
  final GameState state;
  final SectionDef section;
  const SectionPage({super.key, required this.data, required this.state, required this.section});

  List<(String, String, VoidCallback?)> _items(BuildContext context) {
    switch (section.id) {
      case 'tenses':
        return [for (final t in data.tenses)
          ('${t['name_ar']} — ${t['name_en']}', '${t['meaning_ar']}\n${t['formation']}', null)];
      case 'object':
        final out = <(String, String, VoidCallback?)>[];
        for (final l in (data.pron['lesson'] as List? ?? [])) {
          out.add(('${l['title']}', '${l['desc'] ?? ''}', null));
        }
        for (final s in (data.pron['sections'] as List? ?? [])) {
          for (final e in (s['entries'] as List? ?? [])) {
            final w = data.lookup('${e['en']}') ??
                WordItem('${e['en']}', '${e['ar']}', 0, '${s['title']}');
            out.add(('${e['en']} — ${s['title']}', '${e['ar']}\n${e['note'] ?? e['confusion'] ?? ''}',
                () => showWordSheet(context, data, state, w)));
          }
        }
        return out;
      case 'passages':
        return [for (final p in data.passages)
          (p.title, 'وحدة ${p.unit} • ${p.source} • ${p.questions.length} سؤال',
              () => pushPage(context, PassageDetail(data: data, state: state, passage: p)))];
      case 'grammar':
        return [for (final g in data.grammar) ('${g['title']}', '${g['rule']}', null)];
      case 'pairs':
        return [for (final p in data.pairs)
          ('${p['a']} ولا ${p['b']}؟', '${p['n']}\n${p['s']}', null)];
      case 'defs':
        return [for (final d in data.defs)
          ('${d[0]}', '${d[3]}\n${d[1]}\n${d[2]}', () {
            final w = data.lookup('${d[0]}'.replaceAll(RegExp(r'\s*\(.*\)'), ''));
            if (w != null) showWordSheet(context, data, state, w);
          })];
      case 'episodes':
        return [for (final e in data.episodes)
          ('حلقة ${e['n']}', '${(e['questions'] as List).length} سؤال تأسيس', null)];
      case 'lessons':
        return [for (final l in data.lessons) ('${l[0]}', '${l[1]}', null)];
      case 'dict':
        return [for (final w in data.dictWords.take(300))
          (w.word, w.meaning, () => showWordSheet(context, data, state, w))];
      case 'templates':
        return [for (final t in data.templates)
          ('${t['title']}', '${t['source_book']} • وحدة ${t['unit']} • ص${t['page']}', null)];
      default:
        return const [];
    }
  }

  @override
  Widget build(BuildContext context) {
    final items = _items(context);
    return Scaffold(
      appBar: AppBar(title: Text(section.title), actions: [
        IconButton(icon: const Icon(Icons.search),
            onPressed: () => pushPage(context, SearchPage(data: data, state: state))),
      ]),
      body: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: items.length + 1,
        itemBuilder: (_, i) {
          if (i == 0) {
            return Padding(padding: const EdgeInsets.only(bottom: 12),
              child: GameButton(icon: Icons.play_arrow_rounded,
                  label: 'اتدرب على قسم النهاردة', sub: 'كلمات وحل وتسميع مربوطين ببعض',
                  color: section.color,
                  onTap: () {
                    final words = [for (var u = 1; u <= 6; u++) ...data.dailyPart(u, DateTime.now().day)];
                    final qs = [for (var u = 1; u <= 6; u++) ...data.playableOfUnit(u).take(3)];
                    openWordSession(context, data, state, section.title, 'today', words, qs);
                  }));
          }
          final it = items[i - 1];
          return Card(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
            child: ListTile(
              title: Text(it.$1, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w900)),
              subtitle: Text(it.$2, style: const TextStyle(fontSize: 15.5, height: 1.45)),
              trailing: it.$3 == null ? null : const Icon(Icons.edit_note),
              onTap: it.$3,
            ),
          );
        },
      ),
    );
  }
}

class PassageDetail extends StatelessWidget {
  final AppData data;
  final GameState state;
  final Passage passage;
  const PassageDetail({super.key, required this.data, required this.state, required this.passage});
  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(passage.title)),
        body: ListView(padding: const EdgeInsets.all(16), children: [
          Text(passage.source, style: const TextStyle(color: kMuted, fontWeight: FontWeight.w700)),
          const SizedBox(height: 10),
          for (final p in passage.paragraphs)
            Padding(padding: const EdgeInsets.only(bottom: 12),
                child: Text(p, textDirection: TextDirection.ltr,
                    style: const TextStyle(fontSize: 19, height: 1.55))),
          const SectionTitle('أسئلة القطعة', Icons.quiz),
          for (final q in passage.questions)
            Card(child: Padding(padding: const EdgeInsets.all(14),
                child: Text('${q is Map ? (q['q'] ?? q['question'] ?? q) : q}',
                    style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)))),
        ]),
      );
}
