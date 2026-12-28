import 'dart:convert';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

class WordItem {
  final String word, meaning, source;
  final int unit;
  const WordItem(this.word, this.meaning, this.unit, this.source);
}

class Question {
  final int unit;
  final String source, stem, answer, topic, model;
  final List<String> options;
  const Question(this.unit, this.source, this.stem, this.options, this.answer, this.topic,
      [this.model = '']);
  bool get playable => options.length >= 2 && options.contains(answer) && stem.isNotEmpty;
}

class Passage {
  final String title, source;
  final int unit;
  final List<String> paragraphs;
  final List<dynamic> questions;
  const Passage(this.title, this.unit, this.source, this.paragraphs, this.questions);
}

String norm(String s) => s.toLowerCase().trim()
    .replaceAll(RegExp(r'[ً-ٰٟ]'), '')
    .replaceAll('إ', 'ا').replaceAll('أ', 'ا').replaceAll('آ', 'ا')
    .replaceAll('ة', 'ه').replaceAll('ى', 'ي');

class SearchHit {
  final WordItem word;
  final int score;
  const SearchHit(this.word, this.score);
}

/// All Kalimati content, restored: 9,443 questions, 5,496 unit words,
/// 5,627 book words, 8,115 dictionary, 111 passages, 20 tenses, object/
/// connectors, grammar, pairs, 728 definitions, 18 foundation episodes,
/// solve lessons, 12 templates, full 14,731 audio map (clips subset in APK).
/// Indexes are precomputed once so search/sessions never scan everything.
class AppData {
  List<WordItem> words = [];
  List<WordItem> dictWords = [];
  List<Question> questions = [];
  List<Passage> passages = [];
  List<dynamic> templates = [], tenses = [], grammar = [], pairs = [], defs = [],
      episodes = [], lessons = [], topics = [], bookWords = [];
  Map<String, dynamic> pron = {};
  Map<String, String> audioMap = {};

  final _byUnitWords = <int, List<WordItem>>{};
  final _byUnitPlayable = <int, List<Question>>{};
  final _wordByKey = <String, WordItem>{};
  final _prefix = <String, List<WordItem>>{};
  List<WordItem> _allWords = [];
  List<WordItem> get allWords { if (_allWords.isEmpty && words.isNotEmpty) _index(); return _allWords; }
  set allWords(List<WordItem> v) => _allWords = v;

  Future<dynamic> _json(String name) async =>
      compute(jsonDecode, await rootBundle.loadString('assets/data/$name'));

  Future<void> load() async {
    final r = await Future.wait([
      _json('words.json'), _json('questions.json'), _json('passages.json'),
      _json('templates.json'), _json('audio_map.json'), _json('dict.json'),
      _json('tenses.json'), _json('pron.json'), _json('grammar.json'),
      _json('pairs.json'), _json('defs.json'), _json('episodes.json'),
      _json('lessons.json'), _json('topics.json'), _json('bookwords.json'),
    ]);
    words = [for (final e in r[0] as List)
      WordItem('${e[0]}', '${e[1]}', (e[2] as num).toInt(), '${e[3]}')];
    questions = [for (final e in r[1] as List)
      // QBANK: [unit, kind, source, model, stem, options, answer, topic]
      Question((e[0] as num).toInt(), '${e[2]}', '${e[4]}',
          (e[5] as List).map((x) => '$x').toList(), '${e[6]}', '${e[7]}', '${e[3]}')];
    passages = [for (final e in r[2] as List)
      Passage('${e['title']}', (e['unit'] as num?)?.toInt() ?? 0, '${e['source']}',
          (e['paragraphs'] as List).map((x) => '$x').toList(), (e['questions'] as List?) ?? [])];
    templates = r[3] as List;
    audioMap = (r[4] as Map).map((k, v) => MapEntry('$k', '$v'));
    dictWords = [for (final e in r[5] as List) WordItem('${e[0]}', '${e[1]}', 0, 'القاموس')];
    tenses = r[6] as List; pron = (r[7] as Map).cast<String, dynamic>();
    grammar = r[8] as List; pairs = r[9] as List; defs = r[10] as List;
    episodes = r[11] as List; lessons = r[12] as List; topics = r[13] as List;
    bookWords = r[14] as List;
    _index();
  }

  void _index() {
    for (var u = 1; u <= 6; u++) {
      _byUnitWords[u] = words.where((w) => w.unit == u).toList();
      _byUnitPlayable[u] = questions.where((q) => q.unit == u && q.playable).toList();
    }
    final seen = <String>{};
    _allWords = [];
    for (final w in [...words, ...dictWords]) {
      final k = norm(w.word);
      if (k.isEmpty || !seen.add(k)) continue;
      _allWords.add(w);
      _wordByKey[k] = w;
      for (var n = 1; n <= min(3, k.length); n++) {
        (_prefix[k.substring(0, n)] ??= []).add(w);
      }
      final m = norm(w.meaning);
      if (m.isNotEmpty) (_prefix[m.substring(0, min(2, m.length))] ??= []).add(w);
    }
  }

  /// Instant ranked search over unit words + full dictionary (13k+ entries):
  /// exact > prefix > contains, English or Arabic. No AI wait needed.
  List<WordItem> search(String query, {int limit = 40}) {
    final q = norm(query);
    if (q.isEmpty) return const [];
    if (_allWords.isEmpty) _index();
    final pool = <WordItem>{...?_prefix[q.substring(0, min(3, q.length))]};
    if (pool.length < limit) pool.addAll(_allWords);
    final hits = <SearchHit>[];
    for (final w in pool) {
      final k = norm(w.word), m = norm(w.meaning);
      var s = 0;
      if (k == q || m == q) { s = 100; }
      else if (k.startsWith(q)) { s = 80 - min(20, k.length - q.length); }
      else if (m.startsWith(q)) { s = 70; }
      else if (k.contains(q)) { s = 50; }
      else if (m.contains(q)) { s = 40; }
      if (s > 0) hits.add(SearchHit(w, s + (w.unit > 0 ? 5 : 0)));
    }
    hits.sort((a, b) => b.score.compareTo(a.score));
    return hits.take(limit).map((h) => h.word).toList();
  }

  WordItem? lookup(String word) => _wordByKey[norm(word)];

  /// One sentence that teaches the word: real example from definitions,
  /// else a real book question containing it, else a simple frame.
  String oneSentence(WordItem w) {
    final k = norm(w.word);
    for (final d in defs) {
      if (d is List && d.length > 2 && norm('${d[0]}').startsWith(k)) return '${d[2]}';
    }
    for (final q in questions) {
      if (norm(q.answer) == k && q.stem.contains('....')) {
        return q.stem.replaceAll(RegExp(r'\.+'), w.word);
      }
    }
    return 'I remember the word "${w.word}" because it means ${w.meaning}.';
  }

  List<WordItem> wordsOfUnit(int unit) =>
      _byUnitWords[unit] ??= words.where((w) => w.unit == unit).toList();
  List<Question> playableOfUnit(int unit) =>
      _byUnitPlayable[unit] ??= questions.where((q) => q.unit == unit && q.playable).toList();

  int partsCount(int unit) => max(1, (wordsOfUnit(unit).length / 12).ceil());
  List<WordItem> dailyPart(int unit, int part) {
    final all = wordsOfUnit(unit);
    if (all.isEmpty) return [];
    final start = (part % partsCount(unit)) * 12;
    return all.sublist(start, min(start + 12, all.length));
  }

  /// O(n) sampling without shuffling the whole pool every question.
  List<WordItem> distractors(WordItem w, int n, Random r) {
    final out = <WordItem>[];
    final pool = w.unit > 0 ? wordsOfUnit(w.unit) : dictWords;
    var guard = 0;
    while (out.length < n && guard++ < 60 && pool.isNotEmpty) {
      final c = pool[r.nextInt(pool.length)];
      if (c.word != w.word && c.meaning != w.meaning && !out.contains(c)) out.add(c);
    }
    return out;
  }
}

const unitTitles = {
  1: 'Health & Habits', 2: 'Work & Jobs', 3: 'Technology',
  4: 'Environment', 5: 'Education', 6: 'Story & Culture',
};
