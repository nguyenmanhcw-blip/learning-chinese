import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../data/models/lesson_progress.dart';

class ProgressService {
  static const String _prefix = 'lesson_progress_';

  Future<LessonProgress> getProgress(
    String lessonId,
    int totalV,
    int totalS,
    int totalQ,
  ) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final jsonStr = prefs.getString('$_prefix$lessonId');
      if (jsonStr == null) {
        return LessonProgress.empty(lessonId, totalV, totalS, totalQ);
      }
      final Map<String, dynamic> map = jsonDecode(jsonStr);
      return LessonProgress.fromJson(lessonId, map, totalV, totalS, totalQ);
    } catch (e) {
      print('Error getting progress for $lessonId: $e');
      return LessonProgress.empty(lessonId, totalV, totalS, totalQ);
    }
  }

  Future<void> saveProgress(LessonProgress progress) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final jsonStr = jsonEncode(progress.toJson());
      await prefs.setString('$_prefix${progress.lessonId}', jsonStr);
    } catch (e) {
      print('Error saving progress for ${progress.lessonId}: $e');
    }
  }

  Future<void> resetM1(String lessonId, int totalV, int totalS, int totalQ) async {
    final progress = await getProgress(lessonId, totalV, totalS, totalQ);
    final updated = progress.copyWith(m1: M1Progress.empty());
    await saveProgress(updated);
  }

  Future<void> resetM2(String lessonId, int totalV, int totalS, int totalQ) async {
    final progress = await getProgress(lessonId, totalV, totalS, totalQ);
    final updated = progress.copyWith(m2: M2Progress.empty(totalS));
    await saveProgress(updated);
  }

  Future<void> resetM3(String lessonId, int totalV, int totalS, int totalQ) async {
    final progress = await getProgress(lessonId, totalV, totalS, totalQ);
    final updated = progress.copyWith(m3: M3Progress.empty(totalQ));
    await saveProgress(updated);
  }

  Future<void> resetM4(String lessonId, int totalV, int totalS, int totalQ) async {
    final progress = await getProgress(lessonId, totalV, totalS, totalQ);
    final updated = progress.copyWith(m4: M4Progress.empty());
    await saveProgress(updated);
  }
}

final progressServiceProvider = Provider<ProgressService>((ref) {
  return ProgressService();
});
