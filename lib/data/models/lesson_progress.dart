
class M1Progress {
  final int currentIndex;
  final String phase; // 'learning', 'testing', 'completed'
  final List<String> knownVocabIds;
  final List<String> testingQueueIds;
  final bool completed;

  M1Progress({
    required this.currentIndex,
    required this.phase,
    required this.knownVocabIds,
    required this.testingQueueIds,
    required this.completed,
  });

  factory M1Progress.empty() {
    return M1Progress(
      currentIndex: 0,
      phase: 'learning',
      knownVocabIds: [],
      testingQueueIds: [],
      completed: false,
    );
  }

  factory M1Progress.fromJson(Map<String, dynamic> json) {
    return M1Progress(
      currentIndex: json['currentIndex'] as int? ?? 0,
      phase: json['phase'] as String? ?? 'learning',
      knownVocabIds: List<String>.from(json['knownVocabIds'] ?? []),
      testingQueueIds: List<String>.from(json['testingQueueIds'] ?? []),
      completed: json['completed'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toJson() => {
        'currentIndex': currentIndex,
        'phase': phase,
        'knownVocabIds': knownVocabIds,
        'testingQueueIds': testingQueueIds,
        'completed': completed,
      };

  M1Progress copyWith({
    int? currentIndex,
    String? phase,
    List<String>? knownVocabIds,
    List<String>? testingQueueIds,
    bool? completed,
  }) {
    return M1Progress(
      currentIndex: currentIndex ?? this.currentIndex,
      phase: phase ?? this.phase,
      knownVocabIds: knownVocabIds ?? this.knownVocabIds,
      testingQueueIds: testingQueueIds ?? this.testingQueueIds,
      completed: completed ?? this.completed,
    );
  }
}

class M2Progress {
  final int currentIndex;
  final bool completed;
  final List<int> scores; // -1 if not graded yet, 0-100 if graded

  M2Progress({
    required this.currentIndex,
    required this.completed,
    required this.scores,
  });

  factory M2Progress.empty(int totalSentences) {
    return M2Progress(
      currentIndex: 0,
      completed: false,
      scores: List<int>.filled(totalSentences, -1),
    );
  }

  factory M2Progress.fromJson(Map<String, dynamic> json, int totalSentences) {
    var rawScores = List<int>.from(json['scores'] ?? []);
    if (rawScores.length < totalSentences) {
      rawScores.addAll(List<int>.filled(totalSentences - rawScores.length, -1));
    } else if (rawScores.length > totalSentences) {
      rawScores = rawScores.sublist(0, totalSentences);
    }
    return M2Progress(
      currentIndex: json['currentIndex'] as int? ?? 0,
      completed: json['completed'] as bool? ?? false,
      scores: rawScores,
    );
  }

  Map<String, dynamic> toJson() => {
        'currentIndex': currentIndex,
        'completed': completed,
        'scores': scores,
      };

  M2Progress copyWith({
    int? currentIndex,
    bool? completed,
    List<int>? scores,
  }) {
    return M2Progress(
      currentIndex: currentIndex ?? this.currentIndex,
      completed: completed ?? this.completed,
      scores: scores ?? this.scores,
    );
  }
}

class M3Progress {
  final int currentIndex;
  final bool completed;
  final int score;
  final List<bool> history; // true for correct, false for incorrect

  M3Progress({
    required this.currentIndex,
    required this.completed,
    required this.score,
    required this.history,
  });

  factory M3Progress.empty(int totalQuestions) {
    return M3Progress(
      currentIndex: 0,
      completed: false,
      score: 0,
      history: List<bool>.filled(totalQuestions, false),
    );
  }

  factory M3Progress.fromJson(Map<String, dynamic> json, int totalQuestions) {
    var rawHistory = List<bool>.from(json['history'] ?? []);
    if (rawHistory.length < totalQuestions) {
      rawHistory.addAll(List<bool>.filled(totalQuestions - rawHistory.length, false));
    } else if (rawHistory.length > totalQuestions) {
      rawHistory = rawHistory.sublist(0, totalQuestions);
    }
    return M3Progress(
      currentIndex: json['currentIndex'] as int? ?? 0,
      completed: json['completed'] as bool? ?? false,
      score: json['score'] as int? ?? 0,
      history: rawHistory,
    );
  }

  Map<String, dynamic> toJson() => {
        'currentIndex': currentIndex,
        'completed': completed,
        'score': score,
        'history': history,
      };

  M3Progress copyWith({
    int? currentIndex,
    bool? completed,
    int? score,
    List<bool>? history,
  }) {
    return M3Progress(
      currentIndex: currentIndex ?? this.currentIndex,
      completed: completed ?? this.completed,
      score: score ?? this.score,
      history: history ?? this.history,
    );
  }
}

class M4Progress {
  final int currentIndex;
  final bool completed;
  final List<String> shuffledSentenceIds;

  M4Progress({
    required this.currentIndex,
    required this.completed,
    required this.shuffledSentenceIds,
  });

  factory M4Progress.empty() {
    return M4Progress(
      currentIndex: 0,
      completed: false,
      shuffledSentenceIds: [],
    );
  }

  factory M4Progress.fromJson(Map<String, dynamic> json) {
    return M4Progress(
      currentIndex: json['currentIndex'] as int? ?? 0,
      completed: json['completed'] as bool? ?? false,
      shuffledSentenceIds: List<String>.from(json['shuffledSentenceIds'] ?? []),
    );
  }

  Map<String, dynamic> toJson() => {
        'currentIndex': currentIndex,
        'completed': completed,
        'shuffledSentenceIds': shuffledSentenceIds,
      };

  M4Progress copyWith({
    int? currentIndex,
    bool? completed,
    List<String>? shuffledSentenceIds,
  }) {
    return M4Progress(
      currentIndex: currentIndex ?? this.currentIndex,
      completed: completed ?? this.completed,
      shuffledSentenceIds: shuffledSentenceIds ?? this.shuffledSentenceIds,
    );
  }
}

class LessonProgress {
  final String lessonId;
  final M1Progress m1;
  final M2Progress m2;
  final M3Progress m3;
  final M4Progress m4;

  LessonProgress({
    required this.lessonId,
    required this.m1,
    required this.m2,
    required this.m3,
    required this.m4,
  });

  factory LessonProgress.empty(String lessonId, int totalV, int totalS, int totalQ) {
    return LessonProgress(
      lessonId: lessonId,
      m1: M1Progress.empty(),
      m2: M2Progress.empty(totalS),
      m3: M3Progress.empty(totalQ),
      m4: M4Progress.empty(),
    );
  }

  factory LessonProgress.fromJson(
    String lessonId,
    Map<String, dynamic> json,
    int totalV,
    int totalS,
    int totalQ,
  ) {
    return LessonProgress(
      lessonId: lessonId,
      m1: json['m1'] != null ? M1Progress.fromJson(json['m1']) : M1Progress.empty(),
      m2: json['m2'] != null ? M2Progress.fromJson(json['m2'], totalS) : M2Progress.empty(totalS),
      m3: json['m3'] != null ? M3Progress.fromJson(json['m3'], totalQ) : M3Progress.empty(totalQ),
      m4: json['m4'] != null ? M4Progress.fromJson(json['m4']) : M4Progress.empty(),
    );
  }

  Map<String, dynamic> toJson() => {
        'lessonId': lessonId,
        'm1': m1.toJson(),
        'm2': m2.toJson(),
        'm3': m3.toJson(),
        'm4': m4.toJson(),
      };

  LessonProgress copyWith({
    M1Progress? m1,
    M2Progress? m2,
    M3Progress? m3,
    M4Progress? m4,
  }) {
    return LessonProgress(
      lessonId: lessonId,
      m1: m1 ?? this.m1,
      m2: m2 ?? this.m2,
      m3: m3 ?? this.m3,
      m4: m4 ?? this.m4,
    );
  }
}
