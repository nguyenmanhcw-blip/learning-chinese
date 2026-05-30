import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/models/vocabulary.dart';
import '../../core/services/progress_service.dart';
import '../../data/models/lesson_progress.dart';
import 'lesson_provider.dart';

enum FlashcardPhase { learning, testing, completed }

class FlashcardState {
  final List<Vocabulary> vocabularies;
  final int currentIndex;
  final FlashcardPhase phase;
  final List<Vocabulary> knownVocabs;
  final List<Vocabulary> testingQueue;

  FlashcardState({
    required this.vocabularies,
    required this.currentIndex,
    required this.phase,
    required this.knownVocabs,
    required this.testingQueue,
  });

  FlashcardState copyWith({
    List<Vocabulary>? vocabularies,
    int? currentIndex,
    FlashcardPhase? phase,
    List<Vocabulary>? knownVocabs,
    List<Vocabulary>? testingQueue,
  }) {
    return FlashcardState(
      vocabularies: vocabularies ?? this.vocabularies,
      currentIndex: currentIndex ?? this.currentIndex,
      phase: phase ?? this.phase,
      knownVocabs: knownVocabs ?? this.knownVocabs,
      testingQueue: testingQueue ?? this.testingQueue,
    );
  }
}

class FlashcardNotifier extends StateNotifier<FlashcardState> {
  final String lessonId;
  final ProgressService _progressService;

  FlashcardNotifier(this.lessonId, List<Vocabulary> initialVocabs, this._progressService)
      : super(FlashcardState(
          vocabularies: initialVocabs,
          currentIndex: 0,
          phase: FlashcardPhase.learning,
          knownVocabs: [],
          testingQueue: [],
        )) {
    _loadProgress();
  }

  Future<void> _loadProgress() async {
    final progress = await _progressService.getProgress(lessonId, state.vocabularies.length, 0, 0);
    final m1 = progress.m1;

    final known = state.vocabularies.where((v) => m1.knownVocabIds.contains(v.id)).toList();
    final testing = state.vocabularies.where((v) => m1.testingQueueIds.contains(v.id)).toList();

    FlashcardPhase phase;
    if (m1.completed) {
      phase = FlashcardPhase.completed;
    } else if (m1.phase == 'testing') {
      phase = FlashcardPhase.testing;
    } else {
      phase = FlashcardPhase.learning;
    }

    state = state.copyWith(
      currentIndex: m1.currentIndex,
      phase: phase,
      knownVocabs: known,
      testingQueue: testing.isEmpty && phase == FlashcardPhase.testing ? known : testing,
    );
  }

  Future<void> _saveProgress() async {
    final progress = await _progressService.getProgress(lessonId, state.vocabularies.length, 0, 0);
    final m1 = M1Progress(
      currentIndex: state.currentIndex,
      phase: state.phase == FlashcardPhase.learning 
          ? 'learning' 
          : (state.phase == FlashcardPhase.testing ? 'testing' : 'completed'),
      knownVocabIds: state.knownVocabs.map((v) => v.id).toList(),
      testingQueueIds: state.testingQueue.map((v) => v.id).toList(),
      completed: state.phase == FlashcardPhase.completed,
    );
    await _progressService.saveProgress(progress.copyWith(m1: m1));
  }

  void setIndex(int index) {
    if (index < 0 || index >= (state.phase == FlashcardPhase.learning ? state.vocabularies.length : state.testingQueue.length)) return;
    state = state.copyWith(currentIndex: index);
    _saveProgress();
  }

  void toggleKnown(Vocabulary vocab) {
    List<Vocabulary> newKnown;
    if (state.knownVocabs.any((v) => v.id == vocab.id)) {
      newKnown = state.knownVocabs.where((v) => v.id != vocab.id).toList();
    } else {
      newKnown = [...state.knownVocabs, vocab];
    }
    state = state.copyWith(knownVocabs: newKnown);
    _saveProgress();
  }

  void markAsKnown() {
    if (state.vocabularies.isEmpty) return;
    final currentVocab = state.vocabularies[state.currentIndex];
    
    // Đảm bảo có trong danh sách đã thuộc
    if (!state.knownVocabs.any((v) => v.id == currentVocab.id)) {
      state = state.copyWith(knownVocabs: [...state.knownVocabs, currentVocab]);
    }
    
    _nextCard();
  }

  void markAsUnknown() {
    if (state.vocabularies.isEmpty) return;
    final currentVocab = state.vocabularies[state.currentIndex];
    
    // Loại bỏ khỏi danh sách đã thuộc nếu có
    final newKnown = state.knownVocabs.where((v) => v.id != currentVocab.id).toList();
    
    // Thêm lại từ vào cuối danh sách học để user ôn lại ở cuối
    final newVocabs = List<Vocabulary>.from(state.vocabularies)..add(currentVocab);
    
    state = state.copyWith(
      vocabularies: newVocabs,
      knownVocabs: newKnown,
    );
    
    _nextCard();
  }

  void _nextCard() {
    if (state.currentIndex < state.vocabularies.length - 1) {
      state = state.copyWith(currentIndex: state.currentIndex + 1);
    }
    _saveProgress();
  }

  void startTesting() {
    if (state.knownVocabs.isEmpty) {
      // Nếu chưa đánh dấu từ nào đã thuộc, mặc định kiểm tra toàn bộ
      state = state.copyWith(
        phase: FlashcardPhase.testing,
        testingQueue: state.vocabularies,
        currentIndex: 0,
      );
    } else {
      state = state.copyWith(
        phase: FlashcardPhase.testing,
        testingQueue: state.knownVocabs,
        currentIndex: 0,
      );
    }
    _saveProgress();
  }

  void resetProgress() {
    state = state.copyWith(
      currentIndex: 0,
      phase: FlashcardPhase.learning,
      knownVocabs: [],
      testingQueue: [],
    );
    _saveProgress();
  }

  bool checkAnswer(String input) {
    if (state.testingQueue.isEmpty) return false;
    final currentVocab = state.testingQueue[state.currentIndex];
    final normalizedInput = input.trim().toLowerCase();

    bool isCorrect = currentVocab.acceptedKeywords.any((kw) => normalizedInput.contains(kw.toLowerCase()));

    if (isCorrect) {
      if (state.currentIndex < state.testingQueue.length - 1) {
        state = state.copyWith(currentIndex: state.currentIndex + 1);
      } else {
        state = state.copyWith(phase: FlashcardPhase.completed);
      }
    } else {
      // Nếu sai, thêm lại vào cuối testingQueue và next luôn
      final newQueue = List<Vocabulary>.from(state.testingQueue)..add(currentVocab);
      if (state.currentIndex < newQueue.length - 1) {
        state = state.copyWith(
          testingQueue: newQueue,
          currentIndex: state.currentIndex + 1,
        );
      }
    }
    
    _saveProgress();
    return isCorrect;
  }
}

final flashcardProvider = StateNotifierProvider.autoDispose.family<FlashcardNotifier, FlashcardState, String>((ref, lessonId) {
  final progressService = ref.read(progressServiceProvider);
  final lessons = ref.read(lessonListProvider).value ?? [];
  final lesson = lessons.firstWhere((l) => l.id == lessonId);
  final shuffledVocab = List<Vocabulary>.from(lesson.vocabulary)..shuffle();
  return FlashcardNotifier(lessonId, shuffledVocab, progressService);
});
