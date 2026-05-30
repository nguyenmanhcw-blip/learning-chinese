import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/models/test_question.dart';
import '../../core/services/progress_service.dart';
import '../../data/models/lesson_progress.dart';
import 'lesson_provider.dart';

class TestState {
  final List<TestQuestion> questions;
  final int currentIndex;
  final int score;
  final bool isCompleted;
  final String? selectedAnswer;
  final bool? isAnswerCorrect;
  final List<bool> history; // true for correct, false for incorrect/unanswered

  TestState({
    required this.questions,
    required this.currentIndex,
    this.score = 0,
    this.isCompleted = false,
    this.selectedAnswer,
    this.isAnswerCorrect,
    required this.history,
  });

  TestState copyWith({
    List<TestQuestion>? questions,
    int? currentIndex,
    int? score,
    bool? isCompleted,
    String? selectedAnswer,
    bool? isAnswerCorrect,
    List<bool>? history,
    bool clearAnswer = false,
  }) {
    return TestState(
      questions: questions ?? this.questions,
      currentIndex: currentIndex ?? this.currentIndex,
      score: score ?? this.score,
      isCompleted: isCompleted ?? this.isCompleted,
      selectedAnswer: clearAnswer ? null : (selectedAnswer ?? this.selectedAnswer),
      isAnswerCorrect: clearAnswer ? null : (isAnswerCorrect ?? this.isAnswerCorrect),
      history: history ?? this.history,
    );
  }
}

class TestNotifier extends StateNotifier<TestState> {
  final String lessonId;
  final ProgressService _progressService;

  TestNotifier(this.lessonId, List<TestQuestion> questions, this._progressService)
      : super(TestState(
          questions: questions,
          currentIndex: 0,
          history: List<bool>.filled(questions.length, false),
        )) {
    _loadProgress();
  }

  Future<void> _loadProgress() async {
    final progress = await _progressService.getProgress(lessonId, 0, 0, state.questions.length);
    final m3 = progress.m3;

    state = state.copyWith(
      currentIndex: m3.currentIndex,
      isCompleted: m3.completed,
      score: m3.score,
      history: m3.history,
    );
  }

  Future<void> _saveProgress() async {
    final progress = await _progressService.getProgress(lessonId, 0, 0, state.questions.length);
    final m3 = M3Progress(
      currentIndex: state.currentIndex,
      completed: state.isCompleted,
      score: state.score,
      history: state.history,
    );
    await _progressService.saveProgress(progress.copyWith(m3: m3));
  }

  void submitMultipleChoice(String answer) {
    if (state.selectedAnswer != null) return;

    final currentQ = state.questions[state.currentIndex];
    final bool isCorrect = answer == currentQ.correctAnswer;
    
    final newHistory = [...state.history];
    newHistory[state.currentIndex] = isCorrect;

    state = state.copyWith(
      selectedAnswer: answer,
      isAnswerCorrect: isCorrect,
      score: isCorrect ? state.score + 1 : state.score,
      history: newHistory,
    );

    _saveProgress();
  }

  void submitTyping(String answer) {
    if (state.selectedAnswer != null) return;

    final currentQ = state.questions[state.currentIndex];
    final cleanInput = answer.replaceAll(RegExp(r'[^\w\s\u4e00-\u9fa5]'), '').trim().toLowerCase();
    final cleanCorrect = currentQ.correctAnswer.replaceAll(RegExp(r'[^\w\s\u4e00-\u9fa5]'), '').trim().toLowerCase();

    final bool isCorrect = cleanInput == cleanCorrect;

    final newHistory = [...state.history];
    newHistory[state.currentIndex] = isCorrect;

    state = state.copyWith(
      selectedAnswer: answer,
      isAnswerCorrect: isCorrect,
      score: isCorrect ? state.score + 1 : state.score,
      history: newHistory,
    );

    _saveProgress();
  }

  void nextQuestion() {
    if (state.currentIndex < state.questions.length - 1) {
      state = state.copyWith(
        currentIndex: state.currentIndex + 1,
        clearAnswer: true,
      );
    } else {
      state = state.copyWith(isCompleted: true);
    }
    _saveProgress();
  }

  void resetProgress() {
    state = state.copyWith(
      currentIndex: 0,
      clearAnswer: true,
      isCompleted: false,
      score: 0,
      history: List<bool>.filled(state.questions.length, false),
    );
    _saveProgress();
  }
}

final testProvider = StateNotifierProvider.autoDispose.family<TestNotifier, TestState, String>((ref, lessonId) {
  final progressService = ref.read(progressServiceProvider);
  final lessons = ref.read(lessonListProvider).value ?? [];
  final lesson = lessons.firstWhere((l) => l.id == lessonId);
  final shuffledQuestions = List<TestQuestion>.from(lesson.testQuestions)..shuffle();
  return TestNotifier(lessonId, shuffledQuestions, progressService);
});
