import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_tts/flutter_tts.dart';
import '../../data/models/sentence.dart';
import '../../core/services/progress_service.dart';
import '../../core/services/gemini_service.dart';
import '../../data/models/lesson_progress.dart';
import 'lesson_provider.dart';
import 'gemini_provider.dart';

class ListeningState {
  final List<Sentence> sentences; // original sentences
  final List<String> shuffledSentenceIds; // current shuffled order
  final int currentIndex;
  final bool isAnswerVisible;
  final double speechRate;
  final bool isCompleted;
  final bool isLoading;
  final GeminiGradingResult? lastResult;

  ListeningState({
    required this.sentences,
    required this.shuffledSentenceIds,
    required this.currentIndex,
    this.isAnswerVisible = false,
    this.speechRate = 0.5,
    this.isCompleted = false,
    this.isLoading = false,
    this.lastResult,
  });

  Sentence? get currentSentence {
    if (sentences.isEmpty || shuffledSentenceIds.isEmpty || currentIndex >= shuffledSentenceIds.length) {
      return null;
    }
    final currentId = shuffledSentenceIds[currentIndex];
    try {
      return sentences.firstWhere((s) => s.id == currentId);
    } catch (e) {
      return null;
    }
  }

  ListeningState copyWith({
    List<Sentence>? sentences,
    List<String>? shuffledSentenceIds,
    int? currentIndex,
    bool? isAnswerVisible,
    double? speechRate,
    bool? isCompleted,
    bool? isLoading,
    GeminiGradingResult? lastResult,
    bool clearResult = false,
  }) {
    return ListeningState(
      sentences: sentences ?? this.sentences,
      shuffledSentenceIds: shuffledSentenceIds ?? this.shuffledSentenceIds,
      currentIndex: currentIndex ?? this.currentIndex,
      isAnswerVisible: isAnswerVisible ?? this.isAnswerVisible,
      speechRate: speechRate ?? this.speechRate,
      isCompleted: isCompleted ?? this.isCompleted,
      isLoading: isLoading ?? this.isLoading,
      lastResult: clearResult ? null : (lastResult ?? this.lastResult),
    );
  }
}

class ListeningNotifier extends StateNotifier<ListeningState> {
  final String lessonId;
  final ProgressService _progressService;
  final GeminiService _geminiService;
  final FlutterTts flutterTts = FlutterTts();

  ListeningNotifier(this.lessonId, List<Sentence> sentences, this._progressService, this._geminiService)
      : super(ListeningState(
          sentences: sentences,
          shuffledSentenceIds: [],
          currentIndex: 0,
        )) {
    _initTts();
    _loadProgress();
  }

  Future<void> _initTts() async {
    await flutterTts.setLanguage("zh-CN");
  }

  Future<void> _loadProgress() async {
    final progress = await _progressService.getProgress(lessonId, 0, state.sentences.length, 0);
    final m4 = progress.m4;

    List<String> shuffledIds = m4.shuffledSentenceIds;
    int currentIndex = m4.currentIndex;
    bool isCompleted = m4.completed;

    // If no progress, initialize shuffled queue
    if (shuffledIds.isEmpty && state.sentences.isNotEmpty) {
      shuffledIds = state.sentences.map((e) => e.id).toList();
      shuffledIds.shuffle();
      currentIndex = 0;
      isCompleted = false;
    }

    state = state.copyWith(
      shuffledSentenceIds: shuffledIds,
      currentIndex: currentIndex,
      isCompleted: isCompleted,
    );

    // If starting a new session or not completed, play current
    if (!state.isCompleted) {
      _saveProgress();
      playCurrentAudio();
    }
  }

  Future<void> _saveProgress() async {
    final progress = await _progressService.getProgress(lessonId, 0, state.sentences.length, 0);
    final m4 = M4Progress(
      currentIndex: state.currentIndex,
      completed: state.isCompleted,
      shuffledSentenceIds: state.shuffledSentenceIds,
    );
    await _progressService.saveProgress(progress.copyWith(m4: m4));
  }

  void resetProgressAndShuffle() {
    List<String> shuffledIds = state.sentences.map((e) => e.id).toList();
    shuffledIds.shuffle();

    state = state.copyWith(
      currentIndex: 0,
      isAnswerVisible: false,
      isCompleted: false,
      shuffledSentenceIds: shuffledIds,
    );
    _saveProgress();
    playCurrentAudio();
  }

  void showAnswer() {
    state = state.copyWith(isAnswerVisible: true, clearResult: true);
  }

  Future<void> submitAnswer(String userInput) async {
    if (userInput.trim().isEmpty) {
      showAnswer();
      return;
    }

    final currentSentence = state.currentSentence;
    if (currentSentence == null) return;

    state = state.copyWith(isLoading: true, clearResult: true, isAnswerVisible: false);

    final result = await _geminiService.gradeVietnameseTranslation(
      originalChinese: currentSentence.hanzi,
      userVietnameseInput: userInput,
      sampleVietnamese: currentSentence.vietnamese,
    );

    state = state.copyWith(
      isLoading: false,
      lastResult: result,
      isAnswerVisible: true,
    );
  }

  void setSpeechRate(double rate) {
    state = state.copyWith(speechRate: rate);
    flutterTts.setSpeechRate(rate);
    playCurrentAudio();
  }

  Future<void> playCurrentAudio() async {
    final sentence = state.currentSentence;
    if (sentence != null) {
      await flutterTts.setSpeechRate(state.speechRate);
      await flutterTts.speak(sentence.hanzi);
    }
  }

  void nextSentence() {
    if (state.currentIndex < state.shuffledSentenceIds.length - 1) {
      state = state.copyWith(
        currentIndex: state.currentIndex + 1,
        isAnswerVisible: false,
        clearResult: true,
      );
      playCurrentAudio();
    } else {
      state = state.copyWith(isCompleted: true);
    }
    _saveProgress();
  }

  void previousSentence() {
    if (state.currentIndex > 0) {
      state = state.copyWith(
        currentIndex: state.currentIndex - 1,
        isAnswerVisible: false,
        clearResult: true,
      );
      playCurrentAudio();
      _saveProgress();
    }
  }

  @override
  void dispose() {
    flutterTts.stop();
    super.dispose();
  }
}

final listeningProvider = StateNotifierProvider.autoDispose.family<ListeningNotifier, ListeningState, String>((ref, lessonId) {
  final progressService = ref.read(progressServiceProvider);
  final geminiService = ref.read(geminiServiceProvider);
  final lessons = ref.read(lessonListProvider).value ?? [];
  final lesson = lessons.firstWhere((l) => l.id == lessonId);
  return ListeningNotifier(lessonId, lesson.sentences, progressService, geminiService);
});
