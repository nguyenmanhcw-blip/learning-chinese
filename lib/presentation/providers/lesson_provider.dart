import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/repositories/lesson_repository.dart';
import '../../data/models/lesson.dart';

final lessonRepositoryProvider = Provider<LessonRepository>((ref) {
  return LessonRepository();
});

final lessonListProvider = FutureProvider<List<Lesson>>((ref) async {
  final repository = ref.read(lessonRepositoryProvider);
  return repository.loadAllLessons();
});

final currentLessonProvider = FutureProvider.family<Lesson, int>((ref, lessonNumber) async {
  final repository = ref.read(lessonRepositoryProvider);
  return repository.loadLesson(lessonNumber);
});
