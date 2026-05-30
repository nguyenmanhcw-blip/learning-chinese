import 'vocabulary.dart';
import 'sentence.dart';
import 'test_question.dart';

class Lesson {
  final String id;
  final String title;
  final List<Vocabulary> vocabulary;
  final List<Sentence> sentences;
  final List<TestQuestion> testQuestions;

  Lesson({
    required this.id,
    required this.title,
    required this.vocabulary,
    required this.sentences,
    required this.testQuestions,
  });

  factory Lesson.fromJson(Map<String, dynamic> json) {
    return Lesson(
      id: (json['id'] ?? json['lesson'] ?? '').toString(),
      title: (json['title'] ?? '').toString(),
      vocabulary: (json['vocabulary'] as List?)
              ?.map((e) => Vocabulary.fromJson(e))
              .toList() ??
          [],
      sentences: (json['sentences'] as List?)
              ?.map((e) => Sentence.fromJson(e))
              .toList() ??
          [],
      testQuestions: ((json['test_questions'] ?? json['questions']) as List?)
              ?.map((e) => TestQuestion.fromJson(e))
              .toList() ??
          [],
    );
  }
}
