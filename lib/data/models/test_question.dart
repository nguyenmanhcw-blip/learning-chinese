class TestQuestion {
  final String questionId;
  final String type; // "multiple_choice" or "typing"
  final String questionText;
  final List<String> options;
  final String correctAnswer;
  final String pinyinHint;

  TestQuestion({
    required this.questionId,
    required this.type,
    required this.questionText,
    required this.options,
    required this.correctAnswer,
    required this.pinyinHint,
  });

  factory TestQuestion.fromJson(Map<String, dynamic> json) {
    return TestQuestion(
      questionId: (json['question_id'] ?? json['id'] ?? '').toString(),
      type: (json['type'] ?? '').toString(),
      questionText: (json['question_text'] ?? '').toString(),
      options: (json['options'] as List?)
              ?.map((e) => e.toString())
              .toList() ??
          [],
      correctAnswer: (json['correct_answer'] ?? '').toString(),
      pinyinHint: (json['pinyin_hint'] ?? '').toString(),
    );
  }
}
