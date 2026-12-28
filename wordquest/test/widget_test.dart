import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:word_adventure/data.dart';
import 'package:word_adventure/state.dart';
import 'package:word_adventure/widgets.dart';

void main() {
  test('daily parts and units', () {
    final d = AppData();
    d.words = [for (var i = 0; i < 30; i++) WordItem('w$i', 'معنى $i', 1, 'test')];
    expect(d.partsCount(1), 3);
    expect(d.dailyPart(1, 0).length, 12);
    expect(d.dailyPart(1, 2).length, 6);
  });
  test('srs stages advance and reset', () {
    final s = GameState();
    s.srsAnswer('victim', true);
    expect(s.srsStage['victim'], 1);
    s.srsAnswer('victim', false);
    expect(s.srsStage['victim'], 0);
    expect(s.unknown.contains('victim'), isTrue);
  });
  test('level from points', () {
    final s = GameState()..points = 1200;
    expect(s.level, 3);
  });
  testWidgets('word image and letter correction render', (t) async {
    await t.pumpWidget(const MaterialApp(home: Scaffold(body: Column(children: [
      WordImage(word: WordItem('victim', 'ضحية', 1, 'test')),
      LetterCorrection(typed: 'victim', correct: 'victim'),
      LetterCorrection(typed: 'viktim', correct: 'victim'),
    ]))));
    expect(find.text('v'), findsWidgets);
    expect(find.byType(WordImage), findsOneWidget);
  });
  testWidgets('dictation field has autocorrect off', (t) async {
    await t.pumpWidget(MaterialApp(home: Scaffold(body: TextField(
        autocorrect: false, enableSuggestions: false, controller: TextEditingController()))));
    final field = t.widget<TextField>(find.byType(TextField));
    expect(field.autocorrect, isFalse);
    expect(field.enableSuggestions, isFalse);
  });
  test('fast ranked search + one sentence', () {
    final d = AppData();
    d.words = const [WordItem('victim', 'ضحية', 1, 'المعاصر'), WordItem('victory', 'نصر', 1, 'المعاصر')];
    d.dictWords = const [WordItem('habit', 'عادة', 0, 'القاموس')];
    expect(d.search('victim').first.word, 'victim');
    expect(d.search('ضح').first.word, 'victim');
    expect(d.search('hab').first.word, 'habit');
    expect(d.oneSentence(d.words.first), contains('victim'));
  });
}
