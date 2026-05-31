import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:google_generative_ai/google_generative_ai.dart';
import 'api_key_service.dart';

class GeminiGradingResult {
  final bool isCorrect;
  final int score;
  final String comment;
  final String correctSentence;

  GeminiGradingResult({
    required this.isCorrect,
    required this.score,
    required this.comment,
    required this.correctSentence,
  });

  factory GeminiGradingResult.fromJson(Map<String, dynamic> json) {
    return GeminiGradingResult(
      isCorrect: json['is_correct'] ?? false,
      score: json['score'] ?? 0,
      comment: json['comment'] ?? '',
      correctSentence: json['correct_sentence'] ?? json['correct_answer'] ?? json['sample_chinese'] ?? '',
    );
  }
}

class GeminiService {
  final ApiKeyService apiKeyService;

  GeminiService({required this.apiKeyService});

  Future<GeminiGradingResult> gradeSentence({
    required String originalVietnamese,
    required String userChineseInput,
  }) async {
    final prompt = '''
Bạn là giáo viên tiếng Trung. Hãy chấm điểm câu tiếng Trung do học sinh viết dựa trên nghĩa tiếng Việt.
Nghĩa tiếng Việt: "$originalVietnamese"
Câu học sinh viết: "$userChineseInput"

Hãy dịch nghĩa câu tiếng Việt trên sang câu tiếng Trung chuẩn mẫu tốt nhất, tự nhiên nhất để học sinh tham khảo.
Hãy trả về ĐÚNG 1 JSON object, KHÔNG CHỨA markdown code block, KHÔNG CHỨA text bên ngoài, với định dạng:
{"is_correct": boolean, "score": int (thang điểm 100), "comment": "nhận xét ngắn gọn bằng tiếng Việt", "correct_sentence": "câu tiếng Trung chuẩn mẫu tốt nhất phù hợp nhất với nghĩa tiếng Việt"}
''';
    return _executeOrchestrator(prompt);
  }

  Future<GeminiGradingResult> gradeVietnameseTranslation({
    required String originalChinese,
    required String userVietnameseInput,
    required String sampleVietnamese,
  }) async {
    final prompt = '''
Bạn là giáo viên ngoại ngữ. Hãy chấm điểm câu dịch tiếng Việt do học sinh viết dựa trên câu gốc tiếng Trung.
Câu gốc tiếng Trung: "$originalChinese"
Câu dịch của học sinh: "$userVietnameseInput"

Hãy dịch nghĩa câu tiếng Trung trên sang câu tiếng Việt chuẩn mẫu tốt nhất, tự nhiên nhất để học sinh tham khảo (hoặc sử dụng câu gợi ý này nếu phù hợp: "$sampleVietnamese").
Hãy trả về ĐÚNG 1 JSON object, KHÔNG CHỨA markdown code block, KHÔNG CHỨA text bên ngoài, với định dạng:
{"is_correct": boolean, "score": int (thang điểm 100), "comment": "nhận xét ngắn gọn bằng tiếng Việt", "correct_sentence": "câu dịch tiếng Việt chuẩn mẫu tốt nhất"}
''';
    return _executeOrchestrator(prompt);
  }

  Future<GeminiGradingResult> _executeOrchestrator(String prompt) async {
    final config = await apiKeyService.getConfig();
    String lastError = '';

    // 1. Try Groq
    if (config.isGroqEnabled && config.groqKey.trim().isNotEmpty) {
      try {
        print('Trying Groq API...');
        final result = await _callOpenAiCompatible(
          apiUrl: 'https://api.groq.com/openai/v1/chat/completions',
          apiKey: config.groqKey.trim(),
          model: 'llama-3.1-8b-instant',
          prompt: prompt,
          isGroq: true,
        );
        return result;
      } catch (e) {
        lastError = 'Groq failed: $e';
        print(lastError);
      }
    }

    // 2. Try Deepseek
    if (config.isDeepseekEnabled && config.deepseekKey.trim().isNotEmpty) {
      try {
        print('Trying Deepseek API...');
        final result = await _callOpenAiCompatible(
          apiUrl: 'https://api.deepseek.com/chat/completions',
          apiKey: config.deepseekKey.trim(),
          model: 'deepseek-chat',
          prompt: prompt,
        );
        return result;
      } catch (e) {
        lastError += '\nDeepseek failed: $e';
        print('Deepseek error: $e');
      }
    }

    // 3. Try Gemini
    if (config.isGeminiEnabled) {
      final validKeys = config.geminiKeys.where((k) => k.trim().isNotEmpty).toList();
      for (int i = 0; i < validKeys.length; i++) {
        try {
          print('Trying Gemini API (Key ${i+1})...');
          final model = GenerativeModel(
            model: 'gemini-2.5-flash',
            apiKey: validKeys[i],
          );
          final content = [Content.text(prompt)];
          final response = await model.generateContent(content);
          return _parseResponse(response.text ?? '{}');
        } catch (e) {
          lastError += '\nGemini Key ${i + 1} failed: $e';
          print('Gemini Key ${i + 1} failed: $e');
        }
      }
    }

    return GeminiGradingResult(
      isCorrect: false,
      score: 0,
      comment: 'Tất cả AI đều lỗi hoặc bị tắt. Chi tiết lỗi: $lastError',
      correctSentence: '',
    );
  }

  Future<GeminiGradingResult> _callOpenAiCompatible({
    required String apiUrl,
    required String apiKey,
    required String model,
    required String prompt,
    bool isGroq = false,
  }) async {
    final response = await http.post(
      Uri.parse(apiUrl),
      headers: {
        'Content-Type': 'application/json; charset=utf-8',
        'Authorization': 'Bearer $apiKey',
      },
      body: jsonEncode({
        "model": model,
        "messages": [
          {"role": "user", "content": prompt}
        ],
        "temperature": 0.2,
      }),
    );

    if (response.statusCode == 200) {
      if (isGroq) {
        final remainingRequests = int.tryParse(response.headers['x-ratelimit-remaining-requests'] ?? '') ?? -1;
        final remainingTokens = int.tryParse(response.headers['x-ratelimit-remaining-tokens'] ?? '') ?? -1;
        if (remainingRequests != -1 && remainingTokens != -1) {
          apiKeyService.saveGroqQuota(remainingRequests, remainingTokens);
        }
      }
      final data = jsonDecode(utf8.decode(response.bodyBytes));
      final content = data['choices'][0]['message']['content'];
      return _parseResponse(content);
    } else {
      throw Exception('HTTP ${response.statusCode}: ${response.body}');
    }
  }

  GeminiGradingResult _parseResponse(String text) {
    try {
      String cleanText = text.replaceAll('```json', '').replaceAll('```', '').trim();
      // Tìm vị trí của dấu { và } đầu/cuối để parse trong trường hợp AI trả về text linh tinh
      int startIndex = cleanText.indexOf('{');
      int endIndex = cleanText.lastIndexOf('}');
      if (startIndex != -1 && endIndex != -1 && endIndex >= startIndex) {
        cleanText = cleanText.substring(startIndex, endIndex + 1);
      }
      final Map<String, dynamic> jsonResult = jsonDecode(cleanText);
      return GeminiGradingResult.fromJson(jsonResult);
    } catch (e) {
      throw Exception('Lỗi parse JSON từ kết quả AI. Text thô: $text');
    }
  }
}
