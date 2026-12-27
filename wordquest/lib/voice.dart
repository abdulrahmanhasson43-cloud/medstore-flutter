import 'dart:convert';
import 'dart:io';
import 'package:flutter/services.dart';
import 'ai_keys.dart';

/// Natural human-like voice via Gemini TTS (Egyptian Arabic friendly).
/// Hard rule: never substitute robotic phone TTS for the companion.
/// If natural voice is unavailable (offline/quota), returns false and the
/// UI says so honestly instead of speaking robotically.
class AiVoice {
  static const _channel = MethodChannel('word_adventure/native');
  static bool lastAvailable = true;

  static Future<bool> speak(String text) async {
    if (geminiKeys.isEmpty) {
      lastAvailable = false;
      return false;
    }
    for (final key in geminiKeys) {
      try {
        final client = HttpClient()..connectionTimeout = const Duration(seconds: 12);
        final uri = Uri.parse(
            'https://generativelanguage.googleapis.com/v1beta/models/gemini-2.5-flash-preview-tts:generateContent?key=$key');
        final req = await client.postUrl(uri);
        req.headers.contentType = ContentType.json;
        req.write(jsonEncode({
          'contents': [
            {
              'parts': [
                {'text': 'اتكلم بعربي مصري ودود وطبيعي زي صاحب بيكلم صاحبه، بسرعة معقولة:\n$text'}
              ]
            }
          ],
          'generationConfig': {
            'responseModalities': ['AUDIO'],
            'speechConfig': {
              'voiceConfig': {
                'prebuiltVoiceConfig': {'voiceName': 'Aoede'}
              }
            }
          }
        }));
        final res = await req.close().timeout(const Duration(seconds: 40));
        final body = await res.transform(utf8.decoder).join();
        client.close();
        if (res.statusCode != 200) continue;
        final m = jsonDecode(body) as Map<String, dynamic>;
        final parts = (((m['candidates'] as List?)?.first as Map?)?['content'] as Map?)?['parts'] as List?;
        for (final part in parts ?? []) {
          final inline = (part as Map)['inlineData'] as Map?;
          final data = inline?['data'] as String?;
          if (data != null && data.isNotEmpty) {
            final ok = await _channel.invokeMethod('playPcm', {'base64': data, 'rate': 24000});
            lastAvailable = ok == true;
            return lastAvailable;
          }
        }
      } catch (_) {
        // try next key
      }
    }
    lastAvailable = false;
    return false;
  }
}
