import 'dart:convert';
import 'package:flutter/services.dart';
import '../models/lesson.dart';

class LessonRepository {
  Future<Lesson> loadLesson(int lessonNumber) async {
    final String response = await rootBundle.loadString('assets/json/lesson_$lessonNumber.json');
    final Map<String, dynamic> data = json.decode(response);
    return Lesson.fromJson(data);
  }

  Future<List<Lesson>> loadAllLessons() async {
    List<Lesson> lessons = [];
    // Currently we try to load 9 lessons
    for (int i = 1; i <= 9; i++) {
      try {
        final lesson = await loadLesson(i);
        lessons.add(lesson);
      } catch (e) {
        print('Error loading lesson $i: $e');
        // Continue loading other lessons if one fails (more robust than breaking)
        continue;
      }
    }
    return lessons;
  }
}
