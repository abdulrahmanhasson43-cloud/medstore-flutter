import 'dart:convert';
import 'dart:io';
import 'ai_keys.dart';

/// AI helper (Gemini) with honest offline fallback.
/// Explains mistakes, hints, word stories, essay check, extra practice, chat.
class AiHelper {
  static int _keyIndex = 0;

  static Future<String> ask(String prompt, {required String fallback}) async {
    if (geminiKeys.isEmpty) return fallback;
    for (var attempt = 0; attempt < geminiKeys.length; attempt++) {
      final key = geminiKeys[(_keyIndex + attempt) % geminiKeys.length];
      try {
        final client = HttpClient()..connectionTimeout = const Duration(seconds: 12);
        final uri = Uri.parse(
            'https://generativelanguage.googleapis.com/v1beta/models/gemini-2.0-flash:generateContent?key=$key');
        final req = await client.postUrl(uri);
        req.headers.contentType = ContentType.json;
        req.write(jsonEncode({
          'contents': [
            {
              'parts': [
                {'text': 'انت مساعد إنجليزي لطالب ثالثة ثانوي مصري. رد بعربي مصري بسيط وقصير جدًا.\n$prompt'}
              ]
            }
          ]
        }));
        final res = await req.close().timeout(const Duration(seconds: 25));
        final body = await res.transform(utf8.decoder).join();
        client.close();
        if (res.statusCode == 200) {
          final m = jsonDecode(body) as Map<String, dynamic>;
          final text = (((m['candidates'] as List?)?.first as Map?)?['content'] as Map?)?['parts'] as List?;
          final out = text?.map((e) => '${e['text'] ?? ''}').join().trim() ?? '';
          if (out.isNotEmpty) {
            _keyIndex = (_keyIndex + attempt) % geminiKeys.length;
            return out;
          }
        }
      } catch (_) {
        // offline / quota -> try next key, then fallback
      }
    }
    return fallback;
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
        'اعمل قصة قصيرة مضحكة من سطرين تربط كلمة "$word" بمعناها "$meaning" عشان الطالب يفتكرها، واكتب وصف صورة للكلمة.',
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
