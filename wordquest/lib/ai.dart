import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'ai_keys.dart';

/// Fast AI: races up to 3 keys in parallel, 8s hard timeout, cached answers,
/// low temperature for accuracy. Never hangs the UI; honest fallback offline.
/// Keys in CI come from GitHub Secrets via --dart-define=GEMINI_KEYS=a,b,c
/// (never committed). Local dev keys stay in ai_keys.dart (not pushed).
class AiHelper {
  static final _cache = <String, String>{};
  static int _round = 0;

  static List<String> get _keys {
    const env = String.fromEnvironment('GEMINI_KEYS');
    if (env.isNotEmpty) return env.split(',').map((e) => e.trim()).where((e) => e.isNotEmpty).toList();
    return geminiKeys;
  }

  static bool get available => _keys.isNotEmpty;

  static Future<String?> _one(String key, String prompt) async {
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 5);
    try {
      final uri = Uri.parse(
          'https://generativelanguage.googleapis.com/v1beta/models/gemini-2.0-flash:generateContent?key=$key');
      final req = await client.postUrl(uri).timeout(const Duration(seconds: 8));
      req.headers.contentType = ContentType.json;
      req.write(jsonEncode({
        'contents': [{'parts': [{'text': 'انت مساعد إنجليزي لطالب ثالثة ثانوي مصري. رد بعربي مصري بسيط وقصير جدًا ودقيق.\n$prompt'}]}],
        'generationConfig': {'temperature': 0.2, 'maxOutputTokens': 220},
      }));
      final res = await req.close().timeout(const Duration(seconds: 8));
      final body = await res.transform(utf8.decoder).join().timeout(const Duration(seconds: 8));
      if (res.statusCode != 200) return null;
      final m = jsonDecode(body) as Map<String, dynamic>;
      final parts = (((m['candidates'] as List?)?.first as Map?)?['content'] as Map?)?['parts'] as List?;
      final out = parts?.map((e) => '${e['text'] ?? ''}').join().trim() ?? '';
      return out.isEmpty ? null : out;
    } catch (_) {
      return null;
    } finally {
      client.close(force: true);
    }
  }

  static Future<String> ask(String prompt, {required String fallback}) async {
    final cached = _cache[prompt];
    if (cached != null) return cached;
    final keys = _keys;
    if (keys.isEmpty) return fallback;
    final start = _round++ % keys.length;
    final racers = [for (var i = 0; i < 3 && i < keys.length; i++) keys[(start + i) % keys.length]];
    // First success wins; all fail/timeout -> fallback within ~8s, never minutes.
    final completer = Completer<String?>();
    var pending = racers.length;
    for (final k in racers) {
      _one(k, prompt).then((v) {
        if (v != null && !completer.isCompleted) completer.complete(v);
        if (--pending == 0 && !completer.isCompleted) completer.complete(null);
      });
    }
    final out = await completer.future.timeout(const Duration(seconds: 9), onTimeout: () => null);
    if (out == null) return fallback;
    _cache[prompt] = out;
    return out;
  }

  static Future<String> explainMistake(String stem, String chosen, String correct) => ask(
        'السؤال: $stem\nالطالب اختار: $chosen\nالصح: $correct\nاشرح في سطرين ليه الصح صح وازاي يفتكرها.',
        fallback: 'الصح هو "$correct". بص على الكلمة اللي قبل الفراغ وبعده، هي اللي بتحدد الاختيار. جرّب تاني وهتثبت.',
      );

  static Future<String> hint(String stem, List<String> options) => ask(
        'السؤال: $stem\nالاختيارات: ${options.join(' / ')}\nادّي تلميح صغير من غير ما تقول الإجابة.',
        fallback: 'تلميح: استبعد اختيارين مستحيلين الأول، وبعدين قارن الاتنين الباقيين بمعنى الجملة.',
      );

  static Future<String> wordStory(String word, String meaning) => ask(
        'اعمل جملة واحدة قصيرة تثبّت كلمة "$word" بمعناها "$meaning" في دماغ الطالب، مع ترجمتها.',
        fallback: 'تخيّل صورة الكلمة "$word" قدامك واربطها بمعناها "$meaning" في موقف من حياتك، هتفتكرها على طول.',
      );

  static Future<String> checkEssay(String text) => ask(
        'صحح النص الإنجليزي ده لطالب ثانوي: ادّي درجة من 10، أهم 3 غلطات وتصحيحهم، وجملة تشجيع.\n$text',
        fallback: 'من غير نت مش قادر أصحح دلوقتي. راجع: كل جملة تبدأ بحرف كبير وتنتهي بنقطة، والفعل مع الفاعل.',
      );

  static Future<String> extraPractice(List<String> weakWords) => ask(
        'اعمل 3 أسئلة اختيار من متعدد سهلة على الكلمات دي: ${weakWords.join(', ')} مع الإجابات في الآخر.',
        fallback: 'راجع كلماتك الصعبة من قسم "كلماتي" والعب عليها تسميع، ده أحسن تدريب دلوقتي.',
      );

  static Future<String> chat(String message) => ask(message,
      fallback: 'أنا معاك حتى من غير نت: العب جزء النهاردة، وراجع كلماتك الصعبة، وأي سؤال إنجليزي اسألني لما النت يرجع.');
}
