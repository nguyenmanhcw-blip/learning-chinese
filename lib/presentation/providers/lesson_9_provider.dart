import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../data/models/test_question.dart';
import '../../data/models/lesson.dart';

class Lesson9State {
  final List<TestQuestion> originalQuestions;
  final List<TestQuestion> quizQuestions;
  final int currentIndex;
  final int score;
  final bool isCompleted;
  final String? selectedAnswer;
  final bool? isAnswerCorrect;
  final List<TestQuestion> incorrectQuestions;
  final bool isLoading;
  final String? mode; // 'short_15', 'short_30', 'comprehensive_105', 'retry_failed'
  final int bestScore;
  final int bestTotal;

  Lesson9State({
    required this.originalQuestions,
    required this.quizQuestions,
    required this.currentIndex,
    required this.score,
    required this.isCompleted,
    this.selectedAnswer,
    this.isAnswerCorrect,
    required this.incorrectQuestions,
    required this.isLoading,
    this.mode,
    required this.bestScore,
    required this.bestTotal,
  });

  factory Lesson9State.initial() {
    return Lesson9State(
      originalQuestions: [],
      quizQuestions: [],
      currentIndex: 0,
      score: 0,
      isCompleted: false,
      incorrectQuestions: [],
      isLoading: true,
      mode: null,
      bestScore: 0,
      bestTotal: 0,
    );
  }

  Lesson9State copyWith({
    List<TestQuestion>? originalQuestions,
    List<TestQuestion>? quizQuestions,
    int? currentIndex,
    int? score,
    bool? isCompleted,
    String? selectedAnswer,
    bool? isAnswerCorrect,
    List<TestQuestion>? incorrectQuestions,
    bool? isLoading,
    String? mode,
    int? bestScore,
    int? bestTotal,
    bool clearAnswer = false,
  }) {
    return Lesson9State(
      originalQuestions: originalQuestions ?? this.originalQuestions,
      quizQuestions: quizQuestions ?? this.quizQuestions,
      currentIndex: currentIndex ?? this.currentIndex,
      score: score ?? this.score,
      isCompleted: isCompleted ?? this.isCompleted,
      selectedAnswer: clearAnswer ? null : (selectedAnswer ?? this.selectedAnswer),
      isAnswerCorrect: clearAnswer ? null : (isAnswerCorrect ?? this.isAnswerCorrect),
      incorrectQuestions: incorrectQuestions ?? this.incorrectQuestions,
      isLoading: isLoading ?? this.isLoading,
      mode: mode ?? this.mode,
      bestScore: bestScore ?? this.bestScore,
      bestTotal: bestTotal ?? this.bestTotal,
    );
  }
}

class Lesson9Notifier extends StateNotifier<Lesson9State> {
  Lesson9Notifier() : super(Lesson9State.initial()) {
    loadQuestions();
  }

  Future<void> loadQuestions() async {
    try {
      state = state.copyWith(isLoading: true);
      
      // Load lesson_9.json
      final response = await rootBundle.loadString('assets/json/lesson_9.json');
      final Map<String, dynamic> data = json.decode(response);
      final lesson = Lesson.fromJson(data);
      
      // Load best score from SharedPreferences
      final prefs = await SharedPreferences.getInstance();
      final bestScore = prefs.getInt('lesson_9_best_score') ?? 0;
      final bestTotal = prefs.getInt('lesson_9_best_total') ?? 0;

      state = state.copyWith(
        originalQuestions: lesson.testQuestions,
        isLoading: false,
        bestScore: bestScore,
        bestTotal: bestTotal,
      );
    } catch (e) {
      state = state.copyWith(isLoading: false);
      print('Error loading Lesson 9 questions: $e');
    }
  }

  void startQuiz(String quizMode) {
    if (state.originalQuestions.isEmpty) return;

    // Create a copy and shuffle it
    final allShuffled = List<TestQuestion>.from(state.originalQuestions)..shuffle();

    int limit = 15;
    if (quizMode == 'short_30') {
      limit = 30;
    } else if (quizMode == 'comprehensive_105') {
      limit = allShuffled.length;
    }
    
    // Take subset
    final subset = allShuffled.take(limit).map((q) {
      if (q.type == 'multiple_choice') {
        // Shuffle the options for multiple choice questions
        final shuffledOptions = List<String>.from(q.options)..shuffle();
        return TestQuestion(
          questionId: q.questionId,
          type: q.type,
          questionText: q.questionText,
          options: shuffledOptions,
          correctAnswer: q.correctAnswer,
          pinyinHint: q.pinyinHint,
        );
      }
      return q;
    }).toList();

    state = state.copyWith(
      quizQuestions: subset,
      currentIndex: 0,
      score: 0,
      isCompleted: false,
      incorrectQuestions: [],
      mode: quizMode,
      clearAnswer: true,
    );
  }

  void submitMultipleChoice(String answer) {
    if (state.selectedAnswer != null) return;

    final currentQ = state.quizQuestions[state.currentIndex];
    final bool isCorrect = answer == currentQ.correctAnswer;
    
    final updatedIncorrect = List<TestQuestion>.from(state.incorrectQuestions);
    if (!isCorrect) {
      updatedIncorrect.add(currentQ);
    }

    state = state.copyWith(
      selectedAnswer: answer,
      isAnswerCorrect: isCorrect,
      score: isCorrect ? state.score + 1 : state.score,
      incorrectQuestions: updatedIncorrect,
    );
  }

  void submitTyping(String answer) {
    if (state.selectedAnswer != null) return;

    final currentQ = state.quizQuestions[state.currentIndex];
    
    // Sanitization rule: .trim(), lowercase, and removing [，。？！、.,?!]
    final String cleanInput = _sanitize(answer);
    final String cleanCorrect = _sanitize(currentQ.correctAnswer);

    final bool isCorrect = cleanInput == cleanCorrect;

    final updatedIncorrect = List<TestQuestion>.from(state.incorrectQuestions);
    if (!isCorrect) {
      updatedIncorrect.add(currentQ);
    }

    state = state.copyWith(
      selectedAnswer: answer,
      isAnswerCorrect: isCorrect,
      score: isCorrect ? state.score + 1 : state.score,
      incorrectQuestions: updatedIncorrect,
    );
  }

  String _sanitize(String text) {
    return text
        .trim()
        .toLowerCase()
        .replaceAll(RegExp(r'[，。？！、\.,\?!]'), '');
  }

  void nextQuestion() {
    if (state.currentIndex < state.quizQuestions.length - 1) {
      state = state.copyWith(
        currentIndex: state.currentIndex + 1,
        clearAnswer: true,
      );
    } else {
      // Completed! Persist high score if it is the best percentage
      _saveBestScore();
      state = state.copyWith(isCompleted: true);
    }
  }

  Future<void> _saveBestScore() async {
    // We do not save high score if we are retrying failed questions
    if (state.mode == 'retry_failed') return;

    try {
      final prefs = await SharedPreferences.getInstance();
      final double currentPercentage = (state.score / state.quizQuestions.length) * 100;

      final double bestPercentage = state.bestTotal > 0
          ? (state.bestScore / state.bestTotal) * 100
          : 0.0;

      if (currentPercentage >= bestPercentage) {
        await prefs.setInt('lesson_9_best_score', state.score);
        await prefs.setInt('lesson_9_best_total', state.quizQuestions.length);
        
        state = state.copyWith(
          bestScore: state.score,
          bestTotal: state.quizQuestions.length,
        );
      }
    } catch (e) {
      print('Error saving Lesson 9 best score: $e');
    }
  }

  void retryFailedQuestions() {
    if (state.incorrectQuestions.isEmpty) return;

    // Retry only failed questions
    final failedQuestionsShuffled = List<TestQuestion>.from(state.incorrectQuestions)..shuffle();
    
    final subset = failedQuestionsShuffled.map((q) {
      if (q.type == 'multiple_choice') {
        final shuffledOptions = List<String>.from(q.options)..shuffle();
        return TestQuestion(
          questionId: q.questionId,
          type: q.type,
          questionText: q.questionText,
          options: shuffledOptions,
          correctAnswer: q.correctAnswer,
          pinyinHint: q.pinyinHint,
        );
      }
      return q;
    }).toList();

    state = state.copyWith(
      quizQuestions: subset,
      currentIndex: 0,
      score: 0,
      isCompleted: false,
      incorrectQuestions: [], // Reset incorrect list for the retry session
      mode: 'retry_failed',
      clearAnswer: true,
    );
  }

  void resetQuiz() {
    state = state.copyWith(
      quizQuestions: [],
      currentIndex: 0,
      score: 0,
      isCompleted: false,
      incorrectQuestions: [],
      mode: null,
      clearAnswer: true,
    );
  }
}

final lesson9Provider = StateNotifierProvider<Lesson9Notifier, Lesson9State>((ref) {
  return Lesson9Notifier();
});
