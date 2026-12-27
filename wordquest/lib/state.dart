import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Game state: points, hearts, streak, SRS (+1/+3/+7/+14/+30), unknown words,
/// mistakes, badges, inventory, themes, calendar. Autosaved on every change.
class GameState extends ChangeNotifier {
  static const _channel = MethodChannel('word_adventure/native');
  SharedPreferences? _p;
  int points = 0, stars = 0, hearts = 5, gems = 0, combo = 0, bestCombo = 0;
  int correct = 0, wrong = 0, sessions = 0, dailyGoal = 30, todayDone = 0;
  String todayKey = '', theme = 'violet';
  bool dark = false, sound = true, vibration = true, bigText = false, focusMode = false;
  Set<String> unknown = {}, badges = {}, inventory = {}, playedDays = {};
  Map<String, int> srsStage = {}; // word -> stage 0..5
  Map<String, String> srsDue = {}; // word -> yyyy-mm-dd
  List<String> mistakes = []; // question stems
  Map<String, int> unitCorrect = {};
  String avatar = 'hero', pet = 'none', roomColor = 'violet';
  int freeze = 0, shield = 0, hints = 3;

  static String dayKey([DateTime? d]) {
    final t = d ?? DateTime.now();
    return '${t.year}-${t.month.toString().padLeft(2, '0')}-${t.day.toString().padLeft(2, '0')}';
  }

  int get level => 1 + points ~/ 500;
  int get levelProgress => points % 500;
  int get streak {
    var s = 0;
    var d = DateTime.now();
    if (!playedDays.contains(dayKey(d))) d = d.subtract(const Duration(days: 1));
    while (playedDays.contains(dayKey(d))) {
      s++;
      d = d.subtract(const Duration(days: 1));
    }
    return s;
  }

  Future<void> load() async {
    _p = await SharedPreferences.getInstance();
    final raw = _p!.getString('wa_state_v1');
    if (raw != null) {
      final m = jsonDecode(raw) as Map<String, dynamic>;
      points = m['points'] ?? 0; stars = m['stars'] ?? 0; hearts = m['hearts'] ?? 5;
      gems = m['gems'] ?? 0; correct = m['correct'] ?? 0; wrong = m['wrong'] ?? 0;
      sessions = m['sessions'] ?? 0; dailyGoal = m['dailyGoal'] ?? 30;
      todayDone = m['todayDone'] ?? 0; todayKey = m['todayKey'] ?? '';
      theme = m['theme'] ?? 'violet'; dark = m['dark'] ?? false;
      sound = m['sound'] ?? true; vibration = m['vibration'] ?? true;
      bigText = m['bigText'] ?? false; focusMode = m['focusMode'] ?? false;
      unknown = {...(m['unknown'] as List? ?? [])};
      badges = {...(m['badges'] as List? ?? [])};
      inventory = {...(m['inventory'] as List? ?? [])};
      playedDays = {...(m['playedDays'] as List? ?? [])};
      srsStage = (m['srsStage'] as Map? ?? {}).map((k, v) => MapEntry('$k', (v as num).toInt()));
      srsDue = (m['srsDue'] as Map? ?? {}).map((k, v) => MapEntry('$k', '$v'));
      mistakes = [...(m['mistakes'] as List? ?? [])].map((e) => '$e').toList();
      unitCorrect = (m['unitCorrect'] as Map? ?? {}).map((k, v) => MapEntry('$k', (v as num).toInt()));
      avatar = m['avatar'] ?? 'hero'; pet = m['pet'] ?? 'none'; roomColor = m['roomColor'] ?? 'violet';
      freeze = m['freeze'] ?? 0; shield = m['shield'] ?? 0; hints = m['hints'] ?? 3;
      bestCombo = m['bestCombo'] ?? 0;
    }
    if (todayKey != dayKey()) {
      todayKey = dayKey();
      todayDone = 0;
      hearts = 5;
    }
    notifyListeners();
  }

  Future<void> save() async {
    await _p?.setString('wa_state_v1', jsonEncode({
      'points': points, 'stars': stars, 'hearts': hearts, 'gems': gems,
      'correct': correct, 'wrong': wrong, 'sessions': sessions,
      'dailyGoal': dailyGoal, 'todayDone': todayDone, 'todayKey': todayKey,
      'theme': theme, 'dark': dark, 'sound': sound, 'vibration': vibration,
      'bigText': bigText, 'focusMode': focusMode,
      'unknown': unknown.toList(), 'badges': badges.toList(),
      'inventory': inventory.toList(), 'playedDays': playedDays.toList(),
      'srsStage': srsStage, 'srsDue': srsDue, 'mistakes': mistakes,
      'unitCorrect': unitCorrect, 'avatar': avatar, 'pet': pet,
      'roomColor': roomColor, 'freeze': freeze, 'shield': shield,
      'hints': hints, 'bestCombo': bestCombo,
    }));
  }

  void _touch() {
    playedDays.add(dayKey());
    todayDone++;
    save();
    notifyListeners();
  }

  void reward({int pts = 10, int unit = 0}) {
    combo++;
    if (combo > bestCombo) bestCombo = combo;
    points += pts + (combo >= 5 ? 5 : 0);
    if (combo % 10 == 0) stars++;
    correct++;
    if (unit > 0) unitCorrect['$unit'] = (unitCorrect['$unit'] ?? 0) + 1;
    _checkBadges();
    _touch();
  }

  void penalize() {
    combo = 0;
    wrong++;
    if (shield > 0) {
      shield--;
    } else if (hearts > 0) {
      hearts--;
    }
    if (vibration) _channel.invokeMethod('vibrate').catchError((_) => null);
    _touch();
  }

  static const srsDays = [1, 3, 7, 14, 30];
  void srsAnswer(String word, bool ok) {
    if (ok) {
      final stage = ((srsStage[word] ?? 0) + 1).clamp(0, 5);
      srsStage[word] = stage;
      final days = srsDays[(stage - 1).clamp(0, 4)];
      srsDue[word] = dayKey(DateTime.now().add(Duration(days: days)));
      if (stage >= 4) unknown.remove(word);
    } else {
      srsStage[word] = 0;
      srsDue[word] = dayKey(DateTime.now().add(const Duration(days: 1)));
      unknown.add(word);
    }
    save();
    notifyListeners();
  }

  List<String> get dueWords =>
      srsDue.entries.where((e) => e.value.compareTo(dayKey()) <= 0).map((e) => e.key).toList();

  void addUnknown(String word) {
    unknown.add(word);
    srsDue[word] = dayKey(DateTime.now().add(const Duration(days: 1)));
    save();
    notifyListeners();
  }

  void addMistake(String stem) {
    if (!mistakes.contains(stem)) mistakes.add(stem);
    save();
  }

  void _checkBadges() {
    if (correct >= 10) badges.add('أول 10 صح');
    if (correct >= 100) badges.add('100 إجابة صح');
    if (correct >= 500) badges.add('500 إجابة صح');
    if (bestCombo >= 10) badges.add('كومبو 10');
    if (streak >= 3) badges.add('3 أيام ورا بعض');
    if (streak >= 7) badges.add('أسبوع كامل');
    if (level >= 5) badges.add('مستوى 5');
    if (unknown.length >= 20) badges.add('صياد الكلمات الصعبة');
  }

  Future<void> speak(String text, {bool slow = false}) async {
    if (!sound) return;
    try {
      await _channel.invokeMethod('speak', {'text': text, 'slow': slow});
    } catch (_) {}
  }

  Future<bool> playAsset(String path) async {
    if (!sound) return false;
    try {
      return await _channel.invokeMethod('playAsset', {'path': path}) == true;
    } catch (_) {
      return false;
    }
  }

  void refresh() { save(); notifyListeners(); }
  String exportJson() => jsonEncode({'points': points, 'unknown': unknown.toList(), 'badges': badges.toList()});
}
