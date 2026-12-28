import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:word_adventure/data.dart';
import 'package:word_adventure/games.dart';
import 'package:word_adventure/main.dart';
import 'package:word_adventure/sections.dart';
import 'package:word_adventure/state.dart';
import 'package:word_adventure/widgets.dart';

Future<void> shot(WidgetTester t, Widget page, String name) async {
  debugPrint('SHOT $name');
  final key = GlobalKey();
  await t.pumpWidget(MaterialApp(
    theme: ThemeData(useMaterial3: true, fontFamily: 'Cairo', scaffoldBackgroundColor: kBg,
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF7C3AED), brightness: Brightness.light),
        appBarTheme: const AppBarTheme(backgroundColor: kBg, elevation: 0, foregroundColor: kInk,
            titleTextStyle: TextStyle(fontFamily: 'Cairo', fontSize: 22, fontWeight: FontWeight.w900, color: kInk)),
        navigationBarTheme: NavigationBarThemeData(backgroundColor: Colors.white,
            indicatorColor: const Color(0xFF7C3AED).withValues(alpha: .16),
            labelTextStyle: WidgetStateProperty.all(
                const TextStyle(fontFamily: 'Cairo', fontSize: 13, fontWeight: FontWeight.w800)))),
    home: Directionality(textDirection: TextDirection.rtl,
        child: RepaintBoundary(key: key, child: page)),
  ));
  await t.runAsync(() async {
    for (final img in ['hero','map','unit1','unit2','unit3','unit4','unit5','unit6','battle','race','tower','wheel','box','room','logo']) {
      await precacheImage(AssetImage('assets/img/$img.png'), key.currentContext!);
    }
    await Future<void>.delayed(const Duration(milliseconds: 60));
  });
  await t.pump(const Duration(milliseconds: 400));
  final boundary = key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  final image = await boundary.toImage(pixelRatio: 2);
  final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
  File('screenshots/$name.png').writeAsBytesSync(bytes!.buffer.asUint8List());
}

void main() {
  // Screenshot capture is a local design tool, not a CI test: it can hang
  // headless runners. Run it only when explicitly requested.
  if (Platform.environment['WORDQUEST_SHOTS'] != '1') {
    test('screenshots skipped in CI', () {});
    return;
  }
  for (final which in ['home','map','games','words','me','shell','session-quiz','session-dictation','search','sections'])
  testWidgets('shot $which', (t) async {
    t.view.physicalSize = const Size(390, 844);
    t.view.devicePixelRatio = 1;
    for (final (family, path) in [
      ('Cairo', 'assets/fonts/Cairo.ttf'),
      ('MaterialIcons', 'assets/fonts/MaterialIcons-Regular.otf'),
    ]) {
      final data = File(path).readAsBytesSync();
      final loader = FontLoader(family)
        ..addFont(Future.value(ByteData.view(data.buffer)));
      await loader.load();
    }
    final data = AppData();
    data.words = [for (var u = 1; u <= 6; u++) for (var i = 0; i < 24; i++)
      WordItem('word${u}_$i', 'معنى كلمة $i', u, 'المعاصر')];
    data.words[0] = const WordItem('victim', 'ضحية', 1, 'المعاصر');
    data.questions = [for (var u = 1; u <= 6; u++)
      Question(u, 'المعاصر', 'Mazen is a ............ of his bad habits.',
          const ['view', 'value', 'victim', 'villain'], 'victim', 'Vocabulary')];
    final state = GameState()
      ..points = 850 ..gems = 120 ..todayDone = 12 ..dark = false;
    state.playedDays.add(GameState.dayKey());
    final pages = <String, Widget>{
      'home': Scaffold(body: HomePage(data: data, state: state)),
      'map': Scaffold(body: MapPage(data: data, state: state)),
      'games': Scaffold(body: GamesPage(data: data, state: state)),
      'words': Scaffold(body: WordsPage(data: data, state: state)),
      'me': Scaffold(body: MePage(data: data, state: state)),
      'shell': Shell(data: data, state: state),
      'session-quiz': SessionScreen(data: data, state: state, title: 'حل أسئلة', mode: 'quiz',
          questions: data.questions),
      'session-dictation': SessionScreen(data: data, state: state, title: 'تسميع', mode: 'dictation',
          words: data.words.take(6).toList()),
      'search': SearchPage(data: data, state: state),
      'sections': SectionPage(data: data, state: state, section: sectionDefs[1]),
    };
    data.dictWords = const [WordItem('habit', 'عادة', 0, 'القاموس')];
    data.pron = {'lesson': [{'title': 'يعني إيه مفعول؟', 'desc': 'نبدأ بالعربي'}],
      'sections': [{'title': 'كلمات بتربط الجملة', 'entries': [
        {'en': 'because', 'ar': 'علشان / لأن', 'note': 'بعدها جملة كاملة'},
        {'en': 'although', 'ar': 'رغم إن', 'note': 'بعدها جملة كاملة'}]}]};
    await shot(t, pages[which]!, which);
  });
}
