import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:word_adventure/data.dart';
import 'package:word_adventure/main.dart';
import 'package:word_adventure/state.dart';
import 'package:word_adventure/widgets.dart';

Future<void> shot(WidgetTester t, Widget page, String name) async {
  final key = GlobalKey();
  await t.pumpWidget(MaterialApp(
    theme: ThemeData(useMaterial3: true, fontFamily: 'Cairo',
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF7C3AED), brightness: Brightness.dark)),
    home: Directionality(textDirection: TextDirection.rtl,
        child: RepaintBoundary(key: key, child: Scaffold(body: page))),
  ));
  await t.pump(const Duration(milliseconds: 600));
  final boundary = key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  final image = await boundary.toImage(pixelRatio: 2);
  final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
  File('screenshots/$name.png').writeAsBytesSync(bytes!.buffer.asUint8List());
}

void main() {
  testWidgets('screenshots', (t) async {
    t.view.physicalSize = const Size(390, 844);
    t.view.devicePixelRatio = 1;
    final data = AppData();
    data.words = [for (var u = 1; u <= 6; u++) for (var i = 0; i < 24; i++)
      WordItem('word${u}_$i', 'معنى كلمة $i', u, 'المعاصر')];
    data.words[0] = const WordItem('victim', 'ضحية', 1, 'المعاصر');
    data.questions = [for (var u = 1; u <= 6; u++)
      Question(u, 'المعاصر', 'Mazen is a ............ of his bad habits.',
          const ['view', 'value', 'victim', 'villain'], 'victim', 'Vocabulary')];
    final state = GameState()..points = 850..streak;
    await shot(t, HomePage(data: data, state: state), 'home');
    await shot(t, GamesPage(data: data, state: state), 'games');
    await shot(t, WordsPage(data: data, state: state), 'words');
    await shot(t, MePage(data: data, state: state), 'me');
    await shot(t, const Column(children: [
      WordImage(word: WordItem('victim', 'ضحية', 1, 'المعاصر'), height: 220),
      SizedBox(height: 16),
      Text('victim = ضحية', style: TextStyle(fontSize: 30, fontWeight: FontWeight.w900)),
      SizedBox(height: 16),
      LetterCorrection(typed: 'viktim', correct: 'victim'),
    ]), 'word-correction');
  });
}
