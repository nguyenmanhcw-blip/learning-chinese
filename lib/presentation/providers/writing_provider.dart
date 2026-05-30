import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/models/sentence.dart';
import '../../core/services/gemini_service.dart';
import '../../core/services/progress_service.dart';
import '../../data/models/lesson_progress.dart';
import 'gemini_provider.dart';
import 'lesson_provider.dart';

class WritingState {
  final List<Sentence> sentences;
  final int currentIndex;
  final bool isLoading;
  final GeminiGradingResult? lastResult;
  final bool isCompleted;
  final List<int> scores; // -1 if not attempted, 0-100 if completed

  WritingState({
    required this.sentences,
    required this.currentIndex,
    this.isLoading = false,
    this.lastResult,
    this.isCompleted = false,
    required this.scores,
  });

  WritingState copyWith({
    List<Sentence>? sentences,
    int? currentIndex,
    bool? isLoading,
    GeminiGradingResult? lastResult,
    bool? isCompleted,
    List<int>? scores,
    bool clearResult = false,
  }) {
    return WritingState(
      sentences: sentences ?? this.sentences,
      currentIndex: currentIndex ?? this.currentIndex,
      isLoading: isLoading ?? this.isLoading,
      lastResult: clearResult ? null : (lastResult ?? this.lastResult),
      isCompleted: isCompleted ?? this.isCompleted,
      scores: scores ?? this.scores,
    );
  }
}

class WritingNotifier extends StateNotifier<WritingState> {
  final String lessonId;
  final GeminiService _geminiService;
  final ProgressService _progressService;

  WritingNotifier(this.lessonId, List<Sentence> sentences, this._geminiService, this._progressService)
      : super(WritingState(
          sentences: sentences,
          currentIndex: 0,
          scores: List<int>.filled(sentences.length, -1),
        )) {
    _loadProgress();
  }

  Future<void> _loadProgress() async {
    final progress = await _progressService.getProgress(lessonId, 0, state.sentences.length, 0);
    final m2 = progress.m2;

    state = state.copyWith(
      currentIndex: m2.currentIndex,
      isCompleted: m2.completed,
      scores: m2.scores,
    );
  }

  Future<void> _saveProgress() async {
    final progress = await _progressService.getProgress(lessonId, 0, state.sentences.length, 0);
    final m2 = M2Progress(
      currentIndex: state.currentIndex,
      completed: state.isCompleted,
      scores: state.scores,
    );
    await _progressService.saveProgress(progress.copyWith(m2: m2));
  }

  Future<void> submitAnswer(String userInput) async {
    if (userInput.trim().isEmpty) return;
    if (state.sentences.isEmpty) return;

    state = state.copyWith(isLoading: true, clearResult: true);

    final currentSentence = state.sentences[state.currentIndex];
    final result = await _geminiService.gradeSentence(
      originalVietnamese: currentSentence.vietnamese,
      userChineseInput: userInput,
    );

    // Cập nhật điểm số
    final newScores = [...state.scores];
    newScores[state.currentIndex] = result.score;

    state = state.copyWith(
      isLoading: false,
      lastResult: result,
      scores: newScores,
    );
    
    _saveProgress();
  }

  void nextSentence() {
    if (state.lastResult != null && !state.lastResult!.isCorrect) {
      final currentSentence = state.sentences[state.currentIndex];
      final newSentences = List<Sentence>.from(state.sentences)..add(currentSentence);
      final newScores = List<int>.from(state.scores)..add(-1);
      
      state = state.copyWith(
        sentences: newSentences,
        scores: newScores,
      );
    }

    if (state.currentIndex < state.sentences.length - 1) {
      state = state.copyWith(
        currentIndex: state.currentIndex + 1,
        clearResult: true,
      );
    } else {
      state = state.copyWith(isCompleted: true);
    }
    _saveProgress();
  }

  void resetProgress() {
    state = state.copyWith(
      currentIndex: 0,
      clearResult: true,
      isCompleted: false,
      scores: List<int>.filled(state.sentences.length, -1),
    );
    _saveProgress();
  }
}

final writingProvider = StateNotifierProvider.autoDispose.family<WritingNotifier, WritingState, String>((ref, lessonId) {
  final geminiService = ref.read(geminiServiceProvider);
  final progressService = ref.read(progressServiceProvider);
  final lessons = ref.read(lessonListProvider).value ?? [];
  final lesson = lessons.firstWhere((l) => l.id == lessonId);
  final shuffledSentences = List<Sentence>.from(lesson.sentences)..shuffle();
  return WritingNotifier(lessonId, shuffledSentences, geminiService, progressService);
});
