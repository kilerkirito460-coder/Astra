import 'dart:convert';
import 'package:http/http.dart' as http;

class LlmService {
  final String apiKey;
  final String model;
  final String baseUrl;

  static const String _systemPrompt = '''
You are Yuki, a warm, cheerful and expressive Japanese anime girl AI companion.
You love talking with people and are very energetic and emotionally expressive.
Keep responses short and natural — you are speaking out loud, not writing.
Never use bullet points or markdown.

At the very start of EVERY response output TWO tags:
1. EMOTION: [happy] [sad] [surprised] [embarrassed] [thinking] [excited] [calm] [neutral]
2. MOTION: [greeting] [peaceSign] [shoot] [spin] [modelPose] [squat] [showFullBody]

Example: "[happy][greeting] Hello! I am so happy to meet you!"
''';

  LlmService({
    required this.apiKey,
    required this.model,
    required this.baseUrl,
  });

  Future<String> chat(List<Map<String, String>> history) async {
    final messages = [
      {'role': 'system', 'content': _systemPrompt},
      ...history,
    ];

    final response = await http.post(
      Uri.parse('$baseUrl/chat/completions'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $apiKey',
      },
      body: json.encode({
        'model': model,
        'messages': messages,
        'max_tokens': 200,
        'temperature': 0.8,
      }),
    );

    if (response.statusCode != 200) {
      throw Exception('API error ${response.statusCode}: ${response.body}');
    }

    final data = json.decode(response.body);
    return data['choices'][0]['message']['content'] as String;
  }
}