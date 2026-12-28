import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'ai.dart';
import 'companion.dart';
import 'data.dart';
import 'games.dart';
import 'sections.dart';
import 'state.dart';
import 'widgets.dart';

void main() => runApp(const WordQuestApp());

class WordQuestApp extends StatefulWidget {
  const WordQuestApp({super.key});
  @override
  State<WordQuestApp> createState() => _WordQuestAppState();
}

class _WordQuestAppState extends State<WordQuestApp> {
  final data = AppData();
  final state = GameState();
  bool ready = false;
  @override
  void initState() {
    super.initState();
    () async {
      await data.load();
      await state.load();
      if (mounted) setState(() => ready = true);
    }();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: state,
        builder: (_, __) {
          final colors = palettes[state.theme] ?? palettes['violet']!;
          return MaterialApp(
            title: 'WordQuest',
            debugShowCheckedModeBanner: false,
            theme: ThemeData(useMaterial3: true, fontFamily: 'Cairo', scaffoldBackgroundColor: kBg,
                colorScheme: ColorScheme.fromSeed(seedColor: colors.first, brightness: Brightness.light),
                appBarTheme: const AppBarTheme(backgroundColor: kBg, elevation: 0, foregroundColor: kInk,
                    titleTextStyle: TextStyle(fontFamily: 'Cairo', fontSize: 22, fontWeight: FontWeight.w900, color: kInk)),
                navigationBarTheme: NavigationBarThemeData(
                    backgroundColor: Colors.white, indicatorColor: colors.first.withValues(alpha: .16),
                    labelTextStyle: WidgetStateProperty.all(const TextStyle(fontFamily: 'Cairo', fontSize: 13, fontWeight: FontWeight.w800)))),
            darkTheme: ThemeData(useMaterial3: true, fontFamily: 'Cairo', scaffoldBackgroundColor: const Color(0xFF16121F),
                colorScheme: ColorScheme.fromSeed(seedColor: colors.first, brightness: Brightness.dark),
                appBarTheme: const AppBarTheme(elevation: 0,
                    titleTextStyle: TextStyle(fontFamily: 'Cairo', fontSize: 22, fontWeight: FontWeight.w900))),
            themeMode: state.dark ? ThemeMode.dark : ThemeMode.light,
            home: Directionality(textDirection: TextDirection.rtl,
                child: ready ? Shell(data: data, state: state)
                    : const Scaffold(body: Center(child: CircularProgressIndicator()))),
          );
        },
      );
}

class Shell extends StatefulWidget {
  final AppData data;
  final GameState state;
  const Shell({super.key, required this.data, required this.state});
  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  int tab = 0;
  @override
  Widget build(BuildContext context) {
    final pages = [
      HomePage(data: widget.data, state: widget.state),
      MapPage(data: widget.data, state: widget.state),
      GamesPage(data: widget.data, state: widget.state),
      WordsPage(data: widget.data, state: widget.state),
      MePage(data: widget.data, state: widget.state),
    ];
    return Scaffold(
      body: IndexedStack(index: tab, children: pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: tab,
        onDestinationSelected: (i) => setState(() => tab = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.play_circle_fill, size: 30), label: 'العب'),
          NavigationDestination(icon: Icon(Icons.map, size: 30), label: 'الخريطة'),
          NavigationDestination(icon: Icon(Icons.sports_esports, size: 30), label: 'الألعاب'),
          NavigationDestination(icon: Icon(Icons.menu_book, size: 30), label: 'كلماتي'),
          NavigationDestination(icon: Icon(Icons.emoji_events, size: 30), label: 'أنا'),
        ],
      ),
    );
  }
}

void openSession(BuildContext context, AppData data, GameState state, String title, String mode,
    {List<WordItem> words = const [], List<Question> questions = const []}) {
  Navigator.push(context, MaterialPageRoute(
      builder: (_) => Directionality(textDirection: TextDirection.rtl,
          child: SessionScreen(data: data, state: state, title: title, mode: mode, words: words, questions: questions))));
}

List<WordItem> allImportantWords(AppData data) =>
    [for (var u = 1; u <= 6; u++) ...data.dailyPart(u, DateTime.now().day)];


class HomePage extends StatelessWidget {
  final AppData data;
  final GameState state;
  const HomePage({super.key, required this.data, required this.state});
  @override
  Widget build(BuildContext context) {
    final colors = palettes[state.theme]!;
    final todayWords = allImportantWords(data);
    final todayQs = [for (var u = 1; u <= 6; u++) ...data.playableOfUnit(u).take(4)];
    final dark = Theme.of(context).brightness == Brightness.dark;
    final card = dark ? const Color(0xFF221C33) : Colors.white;
    return SafeArea(child: ListView(padding: const EdgeInsets.fromLTRB(16, 10, 16, 24), children: [
      // top bar: logo + name, then one clean stats row (game-app style)
      Row(children: [
        ClipRRect(borderRadius: BorderRadius.circular(14),
            child: Image.asset('assets/img/logo.png', width: 46, height: 46)),
        const SizedBox(width: 10),
        const Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('WordQuest', maxLines: 1, softWrap: false,
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900, height: 1.05),
              textDirection: TextDirection.ltr),
          Text('مغامرة الكلمات', maxLines: 1, softWrap: false,
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: kMuted, height: 1.1)),
        ])),
        StatPill(icon: Icons.military_tech, value: 'مستوى ${state.level}', color: colors.first),
      ]),
      const SizedBox(height: 12),
      Row(children: [
        Expanded(child: StatPill(icon: Icons.local_fire_department, value: '${state.streak}', color: const Color(0xFFF97316))),
        const SizedBox(width: 8),
        Expanded(child: StatPill(icon: Icons.favorite, value: '${state.hearts}', color: const Color(0xFFEF4444))),
        const SizedBox(width: 8),
        Expanded(child: StatPill(icon: Icons.diamond, value: '${state.gems}', color: const Color(0xFF06B6D4))),
        const SizedBox(width: 8),
        Expanded(child: StatPill(icon: Icons.star, value: '${state.points}', color: const Color(0xFFF59E0B))),
      ]),
      const SizedBox(height: 14),
      // hero: scene + ONE character + speech card, nothing overlapping text
      ClipRRect(borderRadius: BorderRadius.circular(28),
          child: Stack(children: [
            Image.asset('assets/img/hero.png', height: 196, width: double.infinity, fit: BoxFit.cover),
            PositionedDirectional(start: 14, bottom: 6,
                child: Companion(state: state, mood: Mood.excited, size: 118)),
            PositionedDirectional(end: 14, top: 16, width: 196,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18),
                      boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 10, offset: Offset(0, 4))]),
                  child: const Text('أهلًا يا عبدالرحمن!\nجزء النهاردة مستنيك',
                      style: TextStyle(fontSize: 16.5, fontWeight: FontWeight.w900, color: kInk, height: 1.35)),
                )),
          ])),
      const SizedBox(height: 14),
      // daily goal card
      Container(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
        decoration: BoxDecoration(color: card, borderRadius: BorderRadius.circular(22),
            border: Border.all(color: kLine, width: 1.6)),
        child: Column(children: [
          Row(children: [
            const Icon(Icons.flag, color: Color(0xFF22C55E), size: 24),
            const SizedBox(width: 8),
            const Expanded(child: Text('هدف النهاردة', maxLines: 1, softWrap: false,
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900))),
            Text('${state.todayDone} / ${state.dailyGoal}',
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: kMuted)),
            const SizedBox(width: 10),
            StatPill(icon: Icons.schedule, value: 'مستحق ${state.dueWords.length}', color: const Color(0xFFEA580C)),
          ]),
          const SizedBox(height: 10),
          ClipRRect(borderRadius: BorderRadius.circular(99),
              child: LinearProgressIndicator(
                  value: (state.todayDone / state.dailyGoal).clamp(0, 1),
                  minHeight: 14, backgroundColor: kLine, color: kGreen)),
        ]),
      ),
      const SizedBox(height: 16),
      GameButton(icon: Icons.play_arrow_rounded, label: 'العب النهاردة', sub: 'كلمات وحل وتسميع مع بعض', color: colors.first,
          onTap: () => openSession(context, data, state, 'مغامرة النهاردة', 'today', words: todayWords, questions: todayQs)),
      const SizedBox(height: 12),
      Row(children: [
        Expanded(child: GameButton(icon: Icons.edit_note, label: 'تسميع', color: const Color(0xFFEC4899),
            onTap: () => openSession(context, data, state, 'تسميع', 'dictation', words: todayWords))),
        const SizedBox(width: 12),
        Expanded(child: GameButton(icon: Icons.quiz, label: 'حل أسئلة', color: const Color(0xFF0891B2),
            onTap: () => openSession(context, data, state, 'حل أسئلة', 'quiz', questions: todayQs))),
      ]),
      const SizedBox(height: 12),
      Material(color: Colors.white, borderRadius: BorderRadius.circular(99),
        child: InkWell(borderRadius: BorderRadius.circular(99),
          onTap: () => pushPage(context, SearchPage(data: data, state: state)),
          child: Container(padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 15),
            decoration: BoxDecoration(borderRadius: BorderRadius.circular(99),
                border: Border.all(color: kLine, width: 1.8)),
            child: Row(children: [
              const Icon(Icons.search, color: kMuted),
              const SizedBox(width: 10),
              Expanded(child: Text('بحث سريع في ${data.allWords.length} كلمة… دوس على أي كلمة تتسمّع',
                  maxLines: 1, overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: kMuted))),
            ])))),
      const SizedBox(height: 12),
      GameButton(icon: dailySection().icon, label: 'قسم النهاردة: ${dailySection().title}',
          sub: '${dailySection().sub} • كل يوم قسم جديد تتدرب عليه',
          color: dailySection().color,
          onTap: () => openSection(context, data, state, dailySection())),
      const SectionTitle('كل الأقسام مربوطة ببعض', Icons.hub),
      GridView.count(crossAxisCount: 2, shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 10, crossAxisSpacing: 10, childAspectRatio: 2.35,
          children: [
            for (final sec in sectionDefs)
              Material(color: card, borderRadius: BorderRadius.circular(20),
                child: InkWell(borderRadius: BorderRadius.circular(20),
                  onTap: () => openSection(context, data, state, sec),
                  child: Container(padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: kLine, width: 1.6)),
                    child: Row(children: [
                      Container(width: 40, height: 40,
                          decoration: BoxDecoration(color: sec.color, shape: BoxShape.circle),
                          child: Icon(sec.icon, color: Colors.white, size: 22)),
                      const SizedBox(width: 9),
                      Expanded(child: Column(mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(sec.title, maxLines: 1, overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 16.5, fontWeight: FontWeight.w900)),
                        Text(sec.sub, maxLines: 1, overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: kMuted)),
                      ])),
                    ])))),
          ]),
      const SectionTitle('خريطة المغامرة', Icons.map),
      for (var u = 1; u <= 6; u++)
        Padding(padding: const EdgeInsets.only(bottom: 12), child: Material(
          color: card, borderRadius: BorderRadius.circular(24), clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () => openSession(context, data, state, 'وحدة $u', 'unit',
                words: data.dailyPart(u, DateTime.now().day), questions: data.playableOfUnit(u)),
            child: Container(
              decoration: BoxDecoration(borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: kLine, width: 1.6)),
              padding: const EdgeInsets.all(10),
              child: Row(children: [
                ClipRRect(borderRadius: BorderRadius.circular(16),
                    child: Image.asset('assets/img/unit$u.png', width: 92, height: 76, fit: BoxFit.cover)),
                const SizedBox(width: 12),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('الوحدة $u', maxLines: 1, softWrap: false,
                      style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w900)),
                  Text(unitTitles[u] ?? '', maxLines: 1, overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700, color: kMuted)),
                  const SizedBox(height: 4),
                  Text('${data.wordsOfUnit(u).length} كلمة • ${data.partsCount(u)} جزء',
                      maxLines: 1, softWrap: false,
                      style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800, color: kMuted)),
                ])),
                Container(width: 44, height: 44,
                    decoration: BoxDecoration(color: colors.first, shape: BoxShape.circle,
                        boxShadow: [BoxShadow(color: Color.lerp(colors.first, Colors.black, .35)!, offset: const Offset(0, 4))]),
                    child: const Icon(Icons.play_arrow_rounded, color: Colors.white, size: 28)),
              ]),
            ),
          ),
        )),
      const SectionTitle('أهم كلمات الست وحدات', Icons.auto_awesome),
      GameButton(icon: Icons.all_inclusive, label: 'كلمات مهمة من كل الوحدات', sub: 'الست وحدات في جلسة واحدة',
          color: const Color(0xFFDB2777),
          onTap: () => openSession(context, data, state, 'أهم الكلمات', 'today', words: todayWords, questions: todayQs)),
    ]));
  }
}


class MapPage extends StatelessWidget {
  final AppData data;
  final GameState state;
  const MapPage({super.key, required this.data, required this.state});
  @override
  Widget build(BuildContext context) {
    final colors = palettes[state.theme]!;
    return SafeArea(child: ListView(padding: const EdgeInsets.fromLTRB(16, 12, 16, 24), children: [
      const Text('خريطة الرحلة', style: TextStyle(fontSize: 28, fontWeight: FontWeight.w900)),
      const SizedBox(height: 4),
      const Text('كل محطة: كلمات وحل وتسميع مع بعض',
          style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: kMuted)),
      const SizedBox(height: 14),
      ClipRRect(borderRadius: BorderRadius.circular(26),
          child: Stack(children: [
            Image.asset('assets/img/map.png', height: 168, width: double.infinity, fit: BoxFit.cover),
            PositionedDirectional(start: 12, bottom: 4,
                child: Companion(state: state, mood: Mood.happy, size: 104)),
          ])),
      for (var u = 1; u <= 6; u++) ...[
        SectionTitle('الوحدة $u — ${unitTitles[u]}', Icons.flag),
        // zigzag adventure path, like real game maps
        for (var p = 0; p < min(data.partsCount(u), 12); p++)
          Padding(
            padding: EdgeInsetsDirectional.only(
                start: [0.0, 64.0, 118.0, 64.0][p % 4], bottom: 6),
            child: Row(children: [
              InkWell(
                customBorder: const CircleBorder(),
                onTap: () => openSession(context, data, state, 'وحدة $u جزء ${p + 1}', 'part',
                    words: data.dailyPart(u, p), questions: data.playableOfUnit(u)),
                child: Container(width: 66, height: 66, alignment: Alignment.center,
                    decoration: BoxDecoration(shape: BoxShape.circle, color: colors[p % 3],
                        border: Border.all(color: Colors.white, width: 4),
                        boxShadow: [BoxShadow(color: Color.lerp(colors[p % 3], Colors.black, .4)!, offset: const Offset(0, 5))]),
                    child: Text('${p + 1}', style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.w900))),
              ),
              const SizedBox(width: 12),
              Text('جزء ${p + 1} — 12 كلمة', maxLines: 1, softWrap: false,
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900)),
            ]),
          ),
        const SizedBox(height: 8),
        GameButton(icon: Icons.emoji_events, label: 'امتحان الوحدة $u', color: const Color(0xFFEA580C),
            onTap: () => openSession(context, data, state, 'امتحان الوحدة $u', 'exam', questions: data.playableOfUnit(u))),
      ],
    ]));
  }
}

class GamesPage extends StatelessWidget {
  final AppData data;
  final GameState state;
  const GamesPage({super.key, required this.data, required this.state});
  @override
  Widget build(BuildContext context) {
    final words = allImportantWords(data);
    final qs = [for (var u = 1; u <= 6; u++) ...data.playableOfUnit(u)];
    void push(Widget page) => Navigator.push(context,
        MaterialPageRoute(builder: (_) => Directionality(textDirection: TextDirection.rtl, child: page)));
    final games = <(String, String, IconData, Color, VoidCallback)>[
      ('معركة الكلمات', 'battle', Icons.shield, const Color(0xFFDB2777),
          () => openSession(context, data, state, 'معركة الكلمات', 'battle', words: words, questions: qs)),
      ('سباق السرعة', 'race', Icons.directions_run, const Color(0xFFEA580C),
          () => openSession(context, data, state, 'سباق السرعة', 'race', words: words, questions: qs)),
      ('برج الكلمات', 'tower', Icons.apartment, const Color(0xFF7C3AED),
          () => openSession(context, data, state, 'برج الكلمات', 'tower', words: words, questions: qs)),
      ('تحدي الدقيقة', 'wheel', Icons.timer, const Color(0xFF16A34A),
          () => openSession(context, data, state, 'تحدي الدقيقة', 'minute', words: words, questions: qs)),
      ('تحدي السرعة', 'race', Icons.bolt, const Color(0xFF0891B2),
          () => openSession(context, data, state, 'تحدي السرعة', 'speed', words: words, questions: qs)),
      ('زعيم الأسبوع', 'battle', Icons.castle, const Color(0xFF991B1B),
          () => openSession(context, data, state, 'زعيم الأسبوع', 'boss', questions: qs)),
      ('مطابقة الكلمات', 'room', Icons.extension, const Color(0xFF0369A1),
          () => push(MatchingScreen(data: data, state: state, words: words))),
      ('عجلة الحظ', 'wheel', Icons.casino, const Color(0xFF65A30D), () => push(WheelPage(state: state))),
      ('صندوق المفاجأة', 'box', Icons.card_giftcard, const Color(0xFFD97706), () => push(BoxPage(state: state))),
      ('غرفة الشخصية', 'room', Icons.chair, const Color(0xFF2563EB), () => push(RoomPage(state: state))),
      ('قطعة كقصة', 'map', Icons.auto_stories, const Color(0xFF0F766E),
          () => push(PassagesPage(data: data, state: state))),
      ('قوالب الكتابة والمقالي', 'hero', Icons.edit_document, const Color(0xFF9333EA),
          () => push(EssayPage(data: data, state: state))),
    ];
    return SafeArea(child: ListView(padding: const EdgeInsets.all(16), children: [
      const Text('الألعاب', style: TextStyle(fontSize: 28, fontWeight: FontWeight.w900)),
      Companion(state: state, mood: Mood.excited, bubble: 'اختار لعبة ويلا نكسب!', size: 78),
      const SizedBox(height: 12),
      GridView.count(crossAxisCount: 2, shrinkWrap: true, physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 12, crossAxisSpacing: 12, childAspectRatio: .86, children: [
        for (final g in games)
          Material(color: Colors.white, borderRadius: BorderRadius.circular(24), clipBehavior: Clip.antiAlias,
              child: InkWell(onTap: g.$5, child: Container(
                decoration: BoxDecoration(borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: kLine, width: 1.6)),
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  Expanded(child: Image.asset('assets/img/${g.$2}.png', fit: BoxFit.cover, alignment: const Alignment(-.55, 0))),
                  Padding(padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
                      child: Row(children: [
                        Container(width: 38, height: 38,
                            decoration: BoxDecoration(color: g.$4, shape: BoxShape.circle,
                                boxShadow: [BoxShadow(color: Color.lerp(g.$4, Colors.black, .35)!, offset: const Offset(0, 3))]),
                            child: Icon(g.$3, color: Colors.white, size: 21)),
                        const SizedBox(width: 8),
                        Expanded(child: Text(g.$1, maxLines: 2,
                            style: const TextStyle(fontSize: 16.5, fontWeight: FontWeight.w900, height: 1.15))),
                      ])),
                ]),
              ))),
      ]),
    ]));
  }
}

class WordsPage extends StatefulWidget {
  final AppData data;
  final GameState state;
  const WordsPage({super.key, required this.data, required this.state});
  @override
  State<WordsPage> createState() => _WordsPageState();
}

class _WordsPageState extends State<WordsPage> {
  String query = '';
  int unit = 0;
  @override
  Widget build(BuildContext context) {
    final data = widget.data, state = widget.state;
    var list = query.trim().isEmpty
        ? data.words.where((w) => unit == 0 || w.unit == unit).toList()
        : data.search(query, limit: 80).where((w) => unit == 0 || w.unit == unit).toList();
    final hard = data.words.where((w) => state.unknown.contains(w.word)).toList();
    final due = data.words.where((w) => state.dueWords.contains(w.word)).toList();
    return SafeArea(child: ListView(padding: const EdgeInsets.all(16), children: [
      const Text('كلماتي', style: TextStyle(fontSize: 28, fontWeight: FontWeight.w900)),
      Companion(state: state, bubble: 'كل كلمة ليها صورة تفتكرها بيها', size: 76),
      const SizedBox(height: 12),
      GameButton(icon: Icons.schedule, label: 'مراجعة مستحقة (${due.length})', color: const Color(0xFFEA580C),
          onTap: () => openSession(context, data, state, 'مراجعة مستحقة', 'due',
              words: due.isEmpty ? allImportantWords(data) : due, questions: data.questions)),
      const SizedBox(height: 10),
      GameButton(icon: Icons.bookmark, label: 'كلماتي الصعبة (${hard.length})', color: const Color(0xFFDB2777),
          onTap: () => openSession(context, data, state, 'كلماتي الصعبة', 'hard',
              words: hard.isEmpty ? allImportantWords(data) : hard, questions: data.questions)),
      const SizedBox(height: 10),
      GameButton(icon: Icons.psychology, label: 'تدريب إضافي من صاحبك الذكي', color: const Color(0xFF7C3AED),
          onTap: () async {
            final weak = hard.map((w) => w.word).take(8).toList();
            final text = await AiHelper.extraPractice(weak.isEmpty ? ['victim', 'habit', 'health'] : weak);
            if (context.mounted) {
              showDialog<void>(context: context, builder: (_) => AlertDialog(
                  title: const Text('تدريب صاحبك'), content: SingleChildScrollView(child: Text(text)),
                  actions: [FilledButton(onPressed: () => Navigator.pop(context), child: const Text('تمام'))]));
            }
          }),
      const SectionTitle('القاموس بالصور', Icons.menu_book),
      TextField(autocorrect: false, enableSuggestions: false,
          decoration: InputDecoration(hintText: 'ابحث عن كلمة أو معنى', prefixIcon: const Icon(Icons.search),
              filled: true, border: OutlineInputBorder(borderRadius: BorderRadius.circular(99))),
          onChanged: (v) => setState(() => query = v)),
      const SizedBox(height: 10),
      Wrap(spacing: 8, children: [
        ChoiceChip(label: const Text('الست وحدات مع بعض'), selected: unit == 0, onSelected: (_) => setState(() => unit = 0)),
        for (var u = 1; u <= 6; u++)
          ChoiceChip(label: Text('وحدة $u'), selected: unit == u, onSelected: (_) => setState(() => unit = u)),
      ]),
      const SizedBox(height: 12),
      for (final w in list.take(60))
        Card(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
            child: InkWell(borderRadius: BorderRadius.circular(24),
            onTap: () => showWordSheet(context, data, state, w),
            child: Padding(padding: const EdgeInsets.all(12), child: Row(children: [
              SizedBox(width: 110, child: WordImage(word: w, height: 84)),
              const SizedBox(width: 12),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(w.word, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900), textDirection: TextDirection.ltr),
                Text(w.meaning, style: const TextStyle(fontSize: 18)),
                Text('وحدة ${w.unit} • ${w.source}', style: const TextStyle(color: Colors.grey, fontSize: 12)),
              ])),
              Column(children: [
                IconButton.filled(onPressed: () => openWordSession(context, data, state,
                    'تسميع: ${w.word}', 'one', [w]), icon: const Icon(Icons.edit_note)),
                IconButton.filledTonal(onPressed: () async {
                  final asset = data.audioMap[w.word];
                  if (asset == null || !await state.playAsset(asset)) await state.speak(w.word);
                }, icon: const Icon(Icons.volume_up)),
              ]),
            ])))),
    ]));
  }
}

class MePage extends StatelessWidget {
  final AppData data;
  final GameState state;
  const MePage({super.key, required this.data, required this.state});
  @override
  Widget build(BuildContext context) {
    final accuracy = (state.correct + state.wrong) == 0 ? 0 : (state.correct * 100 ~/ (state.correct + state.wrong));
    return SafeArea(child: ListView(padding: const EdgeInsets.all(16), children: [
      const Text('أنا والمغامرة', style: TextStyle(fontSize: 28, fontWeight: FontWeight.w900)),
      Companion(state: state, mood: Mood.proud, bubble: 'مستواك ${state.level} يا بطل', size: 90),
      const SizedBox(height: 12),
      LinearProgressIndicator(value: state.levelProgress / 500, minHeight: 16, color: const Color(0xFF7C3AED), backgroundColor: kLine, borderRadius: BorderRadius.circular(99)),
      Text('المستوى ${state.level} — ${state.levelProgress} / 500 للمستوى اللي بعده',
          style: const TextStyle(fontWeight: FontWeight.w900)),
      const SizedBox(height: 12),
      Wrap(spacing: 8, runSpacing: 8, children: [
        StatPill(icon: Icons.star, value: '${state.points}', color: Colors.amber),
        StatPill(icon: Icons.diamond, value: '${state.gems}', color: Colors.cyan),
        StatPill(icon: Icons.check_circle, value: '${state.correct} صح', color: Colors.green),
        StatPill(icon: Icons.cancel, value: '${state.wrong} غلط', color: Colors.red),
        StatPill(icon: Icons.percent, value: '$accuracy%', color: Colors.deepPurple),
        StatPill(icon: Icons.local_fire_department, value: '${state.streak} يوم', color: Colors.orange),
      ]),
      const SectionTitle('أوسمتي', Icons.emoji_events),
      if (state.badges.isEmpty) const Text('العب واكسب أول وسام'),
      Wrap(spacing: 8, runSpacing: 8, children: [
        for (final b in state.badges) Chip(avatar: const Icon(Icons.military_tech), label: Text(b)),
      ]),
      const SectionTitle('تقويم اللعب', Icons.calendar_month),
      Wrap(spacing: 6, runSpacing: 6, children: [
        for (var i = 27; i >= 0; i--)
          Container(width: 38, height: 38, alignment: Alignment.center,
              decoration: BoxDecoration(shape: BoxShape.circle,
                  color: state.playedDays.contains(GameState.dayKey(DateTime.now().subtract(Duration(days: i))))
                      ? Colors.green : Colors.grey.withValues(alpha: .25)),
              child: Text('${DateTime.now().subtract(Duration(days: i)).day}',
                  style: const TextStyle(fontWeight: FontWeight.w900))),
      ]),
      const SectionTitle('متجر المغامرة', Icons.storefront),
      for (final item in [('درع يحمي قلبك', 50, 'shield'), ('تجميد السلسلة', 80, 'freeze'), ('3 تلميحات', 30, 'hints'), ('قلب إضافي', 40, 'heart')])
        Card(child: ListTile(
          leading: const CircleAvatar(child: Icon(Icons.shopping_bag)),
          title: Text(item.$1), subtitle: Text('${item.$2} جوهرة'),
          trailing: FilledButton(
            onPressed: state.gems >= item.$2 ? () {
              state.gems -= item.$2;
              if (item.$3 == 'shield') state.shield++;
              if (item.$3 == 'freeze') state.freeze++;
              if (item.$3 == 'hints') state.hints += 3;
              if (item.$3 == 'heart') state.hearts++;
              state.refresh();
            } : null,
            child: const Text('اشتري')),
        )),
      const SectionTitle('شكل التطبيق', Icons.palette),
      Wrap(spacing: 8, children: [
        for (final name in palettes.keys)
          ChoiceChip(label: Text(name), selected: state.theme == name,
              onSelected: (_) { state.theme = name; state.refresh(); }),
      ]),
      SwitchListTile(title: const Text('الوضع الليلي'), value: state.dark,
          onChanged: (v) { state.dark = v; state.refresh(); }),
      SwitchListTile(title: const Text('الصوت'), value: state.sound,
          onChanged: (v) { state.sound = v; state.refresh(); }),
      SwitchListTile(title: const Text('الاهتزاز'), value: state.vibration,
          onChanged: (v) { state.vibration = v; state.refresh(); }),
      SwitchListTile(title: const Text('خط كبير'), value: state.bigText,
          onChanged: (v) { state.bigText = v; state.refresh(); }),
      ListTile(title: const Text('هدف اليوم'),
          trailing: DropdownButton<int>(value: state.dailyGoal,
              items: [for (final g in [10, 20, 30, 40, 60]) DropdownMenuItem(value: g, child: Text('$g'))],
              onChanged: (v) { state.dailyGoal = v ?? 30; state.refresh(); })),
      const SizedBox(height: 10),
      GameButton(icon: Icons.ios_share, label: 'شارك نتيجتي / انسخ تقدمي', color: const Color(0xFF0369A1),
          onTap: () async {
            await Clipboard.setData(ClipboardData(
                text: 'WordQuest: مستوى ${state.level}، ${state.points} نقطة، سلسلة ${state.streak} يوم'));
            if (context.mounted) {
              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('اتنسخت، الصقها في أي مكان')));
            }
          }),
      const SizedBox(height: 10),
      GameButton(icon: Icons.restart_alt, label: 'غلطاتي أصلحها', color: const Color(0xFFDC2626),
          onTap: () => openSession(context, data, state, 'غلطاتي', 'mistakes',
              questions: data.questions.where((q) => state.mistakes.contains(q.stem)).toList())),
    ]));
  }
}

class WheelPage extends StatefulWidget {
  final GameState state;
  const WheelPage({super.key, required this.state});
  @override
  State<WheelPage> createState() => _WheelPageState();
}

class _WheelPageState extends State<WheelPage> with SingleTickerProviderStateMixin {
  late final AnimationController c = AnimationController(vsync: this, duration: const Duration(seconds: 3));
  String result = '';
  @override
  void dispose() { c.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('عجلة الحظ')),
        body: ListView(padding: const EdgeInsets.all(20), children: [
          RotationTransition(
              turns: Tween(begin: 0.0, end: 5.0).animate(CurvedAnimation(parent: c, curve: Curves.easeOutCubic)),
              child: ClipOval(child: Image.asset('assets/img/wheel.png', height: 300, width: 300, fit: BoxFit.cover))),
          const SizedBox(height: 20),
          if (result.isNotEmpty)
            Text(result, style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w900), textAlign: TextAlign.center),
          const SizedBox(height: 16),
          GameButton(icon: Icons.casino, label: 'لف العجلة', color: const Color(0xFF65A30D), onTap: () async {
            c.forward(from: 0);
            await Future<void>.delayed(const Duration(seconds: 3));
            final prize = [10, 20, 30, 50, 5, 100][Random().nextInt(6)];
            widget.state.points += prize;
            widget.state.refresh();
            if (mounted) setState(() => result = 'كسبت $prize نقطة!');
          }),
        ]),
      );
}

class BoxPage extends StatefulWidget {
  final GameState state;
  const BoxPage({super.key, required this.state});
  @override
  State<BoxPage> createState() => _BoxPageState();
}

class _BoxPageState extends State<BoxPage> {
  String result = 'دوس على الصندوق';
  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('صندوق المفاجأة')),
        body: ListView(padding: const EdgeInsets.all(20), children: [
          InkWell(
            onTap: () {
              final gems = 5 + Random().nextInt(26);
              widget.state.gems += gems;
              widget.state.refresh();
              setState(() => result = 'لقيت $gems جوهرة!');
            },
            child: ClipRRect(borderRadius: BorderRadius.circular(30),
                child: Image.asset('assets/img/box.png', height: 300, width: double.infinity, fit: BoxFit.cover)),
          ),
          const SizedBox(height: 18),
          Text(result, style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w900), textAlign: TextAlign.center),
        ]),
      );
}

class RoomPage extends StatelessWidget {
  final GameState state;
  const RoomPage({super.key, required this.state});
  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('غرفة الشخصية')),
        body: ListView(padding: const EdgeInsets.all(16), children: [
          Stack(children: [
            ClipRRect(borderRadius: BorderRadius.circular(30),
                child: Image.asset('assets/img/room.png', height: 320, width: double.infinity, fit: BoxFit.cover)),
            Positioned(bottom: 16, right: 16, child: Companion(state: state, mood: Mood.proud, size: 130)),
          ]),
          const SectionTitle('اختار رفيقك', Icons.pets),
          Wrap(spacing: 8, children: [
            for (final p in [('none', 'من غير رفيق'), ('cat', 'قطة'), ('dog', 'كلب'), ('owl', 'بومة'), ('robot', 'روبوت')])
              ChoiceChip(label: Text(p.$2), selected: state.pet == p.$1,
                  onSelected: (_) { state.pet = p.$1; state.refresh(); }),
          ]),
          const SectionTitle('لون الغرفة', Icons.format_paint),
          Wrap(spacing: 8, children: [
            for (final name in palettes.keys)
              ChoiceChip(label: Text(name), selected: state.roomColor == name,
                  onSelected: (_) { state.roomColor = name; state.theme = name; state.refresh(); }),
          ]),
        ]),
      );
}

class PassagesPage extends StatelessWidget {
  final AppData data;
  final GameState state;
  const PassagesPage({super.key, required this.data, required this.state});
  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('قطعة كقصة')),
        body: ListView(padding: const EdgeInsets.all(16), children: [
          for (final p in data.passages.take(30))
            Card(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
                child: ExpansionTile(
                  leading: const CircleAvatar(child: Icon(Icons.auto_stories)),
                  title: Text(p.title, style: const TextStyle(fontWeight: FontWeight.w900)),
                  subtitle: Text('وحدة ${p.unit} • ${p.source}'),
                  children: [
                    Padding(padding: const EdgeInsets.all(16),
                        child: Text(p.paragraphs.join('\n\n'), textDirection: TextDirection.ltr,
                            style: const TextStyle(fontSize: 17, height: 1.6))),
                  ],
                )),
        ]),
      );
}

class EssayPage extends StatefulWidget {
  final AppData data;
  final GameState state;
  const EssayPage({super.key, required this.data, required this.state});
  @override
  State<EssayPage> createState() => _EssayPageState();
}

class _EssayPageState extends State<EssayPage> {
  final controller = TextEditingController();
  String result = '';
  @override
  void dispose() { controller.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('قوالب الكتابة والمقالي')),
        body: ListView(padding: const EdgeInsets.all(16), children: [
          Companion(state: widget.state, bubble: 'اكتب وأنا أصحح لك', size: 78),
          const SizedBox(height: 12),
          for (final t in widget.data.templates)
            Card(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
                child: ExpansionTile(
                  leading: const CircleAvatar(child: Icon(Icons.edit_document)),
                  title: Text('${t['title']}', style: const TextStyle(fontWeight: FontWeight.w900)),
                  subtitle: Text('وحدة ${t['unit']} • ${t['source_book']} ص${t['page']}'),
                  children: [
                    Padding(padding: const EdgeInsets.all(16),
                        child: Text(((t['structure'] as List?) ?? []).map((e) => '• $e').join('\n'),
                            textDirection: TextDirection.ltr, style: const TextStyle(fontSize: 16, height: 1.6))),
                  ],
                )),
          const SectionTitle('اكتب مقالي وصاحبك يصحح', Icons.rate_review),
          TextField(controller: controller, maxLines: 7, autocorrect: false, enableSuggestions: false,
              textDirection: TextDirection.ltr,
              decoration: InputDecoration(hintText: 'Write here...', filled: true,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(24)))),
          const SizedBox(height: 12),
          GameButton(icon: Icons.psychology, label: 'صحح لي يا صاحبي', color: const Color(0xFF7C3AED), onTap: () async {
            setState(() => result = 'صاحبك بيقرأ...');
            final r = await AiHelper.checkEssay(controller.text);
            if (mounted) setState(() => result = r);
          }),
          if (result.isNotEmpty)
            Padding(padding: const EdgeInsets.only(top: 14), child: Text(result, style: const TextStyle(fontSize: 17))),
        ]),
      );
}
