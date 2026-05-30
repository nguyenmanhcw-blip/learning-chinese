import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../data/models/lesson.dart';
import '../../../core/constants/colors.dart';
import '../../../core/services/progress_service.dart';
import '../../providers/flashcard_provider.dart';
import '../../providers/writing_provider.dart';
import '../../providers/test_provider.dart';
import '../flashcard/flashcard_screen.dart';
import '../writing/writing_screen.dart';
import '../test/test_screen.dart';
import '../listening/listening_screen.dart';
import '../../providers/listening_provider.dart';

class LessonDetailScreen extends ConsumerWidget {
  final Lesson lesson;
  const LessonDetailScreen({Key? key, required this.lesson}) : super(key: key);

  Future<void> _handleModuleTap(
    BuildContext context,
    WidgetRef ref, {
    required int moduleId,
    required String title,
    required Widget screen,
    required ProviderOrFamily provider,
  }) async {
    final progressService = ref.read(progressServiceProvider);
    final progress = await progressService.getProgress(
      lesson.id,
      lesson.vocabulary.length,
      lesson.sentences.length,
      lesson.testQuestions.length,
    );

    bool hasProgress = false;
    if (moduleId == 1) {
      hasProgress = progress.m1.currentIndex > 0 ||
          progress.m1.completed ||
          progress.m1.phase != 'learning' ||
          progress.m1.knownVocabIds.isNotEmpty;
    } else if (moduleId == 2) {
      hasProgress = progress.m2.currentIndex > 0 ||
          progress.m2.completed ||
          progress.m2.scores.any((s) => s >= 0);
    } else if (moduleId == 3) {
      hasProgress = progress.m3.currentIndex > 0 ||
          progress.m3.completed ||
          progress.m3.score > 0 ||
          progress.m3.history.any((h) => h);
    } else if (moduleId == 4) {
      hasProgress = progress.m4.currentIndex > 0 ||
          progress.m4.completed;
    }

    if (!context.mounted) return;

    if (!hasProgress) {
      // Mới hoàn toàn, chuyển màn hình luôn
      Navigator.push(context, MaterialPageRoute(builder: (_) => screen));
      return;
    }

    // Hiển thị Dialog hỏi người dùng
    showDialog(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Text(
            "Tiếp tục kĩ năng?",
            style: TextStyle(fontWeight: FontWeight.bold, color: Colors.blue.shade800),
          ),
          content: const Text(
            "Chúng tôi tìm thấy tiến độ học dở dang của bạn ở phần này. Bạn muốn tiếp tục học hay muốn làm lại từ đầu?",
            style: TextStyle(fontSize: 16, height: 1.4),
          ),
          actionsPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          actions: [
            OutlinedButton(
              onPressed: () async {
                Navigator.of(dialogContext).pop(); // Đóng dialog

                // Reset tiến độ
                if (moduleId == 1) {
                  await progressService.resetM1(lesson.id, lesson.vocabulary.length, lesson.sentences.length, lesson.testQuestions.length);
                  ref.invalidate(flashcardProvider(lesson.id));
                } else if (moduleId == 2) {
                  await progressService.resetM2(lesson.id, lesson.vocabulary.length, lesson.sentences.length, lesson.testQuestions.length);
                  ref.invalidate(writingProvider(lesson.id));
                } else if (moduleId == 3) {
                  await progressService.resetM3(lesson.id, lesson.vocabulary.length, lesson.sentences.length, lesson.testQuestions.length);
                  ref.invalidate(testProvider(lesson.id));
                } else if (moduleId == 4) {
                  await progressService.resetM4(lesson.id, lesson.vocabulary.length, lesson.sentences.length, lesson.testQuestions.length);
                  ref.invalidate(listeningProvider(lesson.id));
                }

                // Điều hướng
                if (!context.mounted) return;
                Navigator.push(context, MaterialPageRoute(builder: (_) => screen));
              },
              style: OutlinedButton.styleFrom(
                side: BorderSide(color: AppColors.error, width: 2),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              child: const Text("Học lại từ đầu", style: TextStyle(color: AppColors.error, fontWeight: FontWeight.bold)),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.of(dialogContext).pop(); // Đóng dialog
                Navigator.push(context, MaterialPageRoute(builder: (_) => screen));
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              child: const Text("Tiếp tục học", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(lesson.title, style: const TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.bold)),
        backgroundColor: AppColors.background,
        elevation: 0,
        iconTheme: const IconThemeData(color: AppColors.textPrimary),
      ),
      body: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              "Chọn kỹ năng để luyện tập:",
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
            ),
            const SizedBox(height: 32),
            _buildModuleCard(
              context,
              title: "Module 1: Học Từ Mới (Flashcard)",
              icon: Icons.style,
              color: AppColors.primary,
              onTap: () => _handleModuleTap(
                context,
                ref,
                moduleId: 1,
                title: "Module 1",
                screen: FlashcardScreen(lessonId: lesson.id),
                provider: flashcardProvider(lesson.id),
              ),
            ),
            const SizedBox(height: 16),
            _buildModuleCard(
              context,
              title: "Module 2: Luyện Viết Câu (AI)",
              icon: Icons.edit_note,
              color: AppColors.secondary,
              onTap: () => _handleModuleTap(
                context,
                ref,
                moduleId: 2,
                title: "Module 2",
                screen: WritingScreen(lessonId: lesson.id),
                provider: writingProvider(lesson.id),
              ),
            ),
            const SizedBox(height: 16),
            _buildModuleCard(
              context,
              title: "Module 3: Bài Test Tổng Hợp",
              icon: Icons.assignment_turned_in,
              color: AppColors.warning,
              onTap: () => _handleModuleTap(
                context,
                ref,
                moduleId: 3,
                title: "Module 3",
                screen: TestScreen(lessonId: lesson.id),
                provider: testProvider(lesson.id),
              ),
            ),
            const SizedBox(height: 16),
            _buildModuleCard(
              context,
              title: "Module 4: Luyện Nghe (AI)",
              icon: Icons.headphones_rounded,
              color: Colors.purple,
              onTap: () => _handleModuleTap(
                context,
                ref,
                moduleId: 4,
                title: "Module 4",
                screen: ListeningScreen(lessonId: lesson.id),
                provider: listeningProvider(lesson.id),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildModuleCard(BuildContext context, {required String title, required IconData icon, required Color color, required VoidCallback onTap}) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: color, width: 2),
        ),
        child: Row(
          children: [
            Icon(icon, color: color, size: 36),
            const SizedBox(width: 20),
            Expanded(
              child: Text(
                title,
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: color),
              ),
            ),
            Icon(Icons.arrow_forward_ios, color: color, size: 20),
          ],
        ),
      ),
    );
  }
}
