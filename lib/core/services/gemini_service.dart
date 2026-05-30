import 'dart:convert';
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

    final keys = await apiKeyService.getKeys();
    final validKeys = keys.where((k) => k.trim().isNotEmpty).toList();
    
    if (validKeys.isEmpty) {
      return GeminiGradingResult(
        isCorrect: false,
        score: 0,
        comment: 'Chưa có API Key nào được cấu hình.',
        correctSentence: '',
      );
    }

    String lastError = '';

    for (int i = 0; i < validKeys.length; i++) {
      try {
        final model = GenerativeModel(
          model: 'gemini-2.5-flash',
          apiKey: validKeys[i],
        );
        
        final content = [Content.text(prompt)];
        final response = await model.generateContent(content);
        
        String text = response.text ?? '{}';
        text = text.replaceAll('```json', '').replaceAll('```', '').trim();
        
        final Map<String, dynamic> jsonResult = jsonDecode(text);
        return GeminiGradingResult.fromJson(jsonResult);
      } catch (e) {
        lastError = e.toString();
        print('Gemini API Key ${i + 1} failed: $e');
        // Nếu là key cuối cùng thì thoát vòng lặp và trả về lỗi
        if (i == validKeys.length - 1) {
          return GeminiGradingResult(
            isCorrect: false,
            score: 0,
            comment: 'Lỗi hệ thống hoặc API Key hết hạn ngạch. Chi tiết: $lastError',
            correctSentence: '',
          );
        }
      }
    }

    return GeminiGradingResult(
      isCorrect: false,
      score: 0,
      comment: 'Lỗi không xác định khi gọi AI.',
      correctSentence: '',
    );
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

    final keys = await apiKeyService.getKeys();
    final validKeys = keys.where((k) => k.trim().isNotEmpty).toList();
    
    if (validKeys.isEmpty) {
      return GeminiGradingResult(
        isCorrect: false,
        score: 0,
        comment: 'Chưa có API Key nào được cấu hình.',
        correctSentence: '',
      );
    }

    String lastError = '';

    for (int i = 0; i < validKeys.length; i++) {
      try {
        final model = GenerativeModel(
          model: 'gemini-2.5-flash',
          apiKey: validKeys[i],
        );
        
        final content = [Content.text(prompt)];
        final response = await model.generateContent(content);
        
        String text = response.text ?? '{}';
        text = text.replaceAll('```json', '').replaceAll('```', '').trim();
        
        final Map<String, dynamic> jsonResult = jsonDecode(text);
        return GeminiGradingResult.fromJson(jsonResult);
      } catch (e) {
        lastError = e.toString();
        print('Gemini API Key ${i + 1} failed: $e');
        if (i == validKeys.length - 1) {
          return GeminiGradingResult(
            isCorrect: false,
            score: 0,
            comment: 'Lỗi hệ thống hoặc API Key hết hạn ngạch. Chi tiết: $lastError',
            correctSentence: '',
          );
        }
      }
    }

    return GeminiGradingResult(
      isCorrect: false,
      score: 0,
      comment: 'Lỗi không xác định khi gọi AI.',
      correctSentence: '',
    );
  }
}
