import 'dart:convert';
import 'dart:math';
import 'package:flutter/services.dart';

class WordItem {
  final String word, meaning, source;
  final int unit;
  const WordItem(this.word, this.meaning, this.unit, this.source);
}

class Question {
  final int unit;
  final String source, stem, answer, topic;
  final List<String> options;
  const Question(this.unit, this.source, this.stem, this.options, this.answer, this.topic);
  bool get playable => options.length >= 2 && options.contains(answer) && stem.isNotEmpty;
}

class Passage {
  final String title, source;
  final int unit;
  final List<String> paragraphs;
  final List<dynamic> questions;
  const Passage(this.title, this.unit, this.source, this.paragraphs, this.questions);
}

class AppData {
  List<WordItem> words = [];
  List<Question> questions = [];
  List<Passage> passages = [];
  List<dynamic> templates = [];
  Map<String, String> audioMap = {};

  Future<void> load() async {
    final w = jsonDecode(await rootBundle.loadString('assets/data/words.json')) as List;
    words = w.map((e) => WordItem('${e[0]}', '${e[1]}', (e[2] as num).toInt(), '${e[3]}')).toList();
    final q = jsonDecode(await rootBundle.loadString('assets/data/questions.json')) as List;
    questions = q.map((e) => Question((e[0] as num).toInt(), '${e[1]}', '${e[2]}',
        (e[3] as List).map((x) => '$x').toList(), '${e[4]}', '${e[5]}')).toList();
    final p = jsonDecode(await rootBundle.loadString('assets/data/passages.json')) as List;
    passages = p.map((e) => Passage('${e['title']}', (e['unit'] as num?)?.toInt() ?? 0, '${e['source']}',
        (e['paragraphs'] as List).map((x) => '$x').toList(), (e['questions'] as List?) ?? [])).toList();
    templates = jsonDecode(await rootBundle.loadString('assets/data/templates.json')) as List;
    audioMap = (jsonDecode(await rootBundle.loadString('assets/data/audio_map.json')) as Map)
        .map((k, v) => MapEntry('$k', '$v'));
  }

  List<WordItem> wordsOfUnit(int unit) => words.where((w) => w.unit == unit).toList();
  List<Question> playableOfUnit(int unit) =>
      questions.where((q) => q.unit == unit && q.playable).toList();

  /// Daily parts: each unit split into parts of 12 words; part index advances by day.
  int partsCount(int unit) => max(1, (wordsOfUnit(unit).length / 12).ceil());
  List<WordItem> dailyPart(int unit, int part) {
    final all = wordsOfUnit(unit);
    if (all.isEmpty) return [];
    final start = (part % partsCount(unit)) * 12;
    return all.sublist(start, min(start + 12, all.length));
  }

  List<WordItem> distractors(WordItem w, int n, Random r) {
    final pool = words.where((x) => x.word != w.word && x.meaning != w.meaning).toList()..shuffle(r);
    return pool.take(n).toList();
  }
}

const unitTitles = {
  1: 'Health & Habits', 2: 'Work & Jobs', 3: 'Technology',
  4: 'Environment', 5: 'Education', 6: 'Story & Culture',
};
