import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:confetti/confetti.dart';
import '../../../core/constants/colors.dart';
import '../../providers/lesson_9_provider.dart';
import 'lesson_9_quiz_view.dart';

class Lesson9ResultView extends ConsumerStatefulWidget {
  const Lesson9ResultView({Key? key}) : super(key: key);

  @override
  ConsumerState<Lesson9ResultView> createState() => _Lesson9ResultViewState();
}

class _Lesson9ResultViewState extends ConsumerState<Lesson9ResultView> {
  late ConfettiController _confettiController;

  @override
  void initState() {
    super.initState();
    _confettiController = ConfettiController(duration: const Duration(seconds: 4));
  }

  @override
  void dispose() {
    _confettiController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(lesson9Provider);
    final notifier = ref.read(lesson9Provider.notifier);

    // Total questions in this session
    final int total = state.quizQuestions.length;
    final int score = state.score;
    final double percentage = total > 0 ? (score / total) * 100 : 0.0;

    // Evaluation
    String gradeTitle;
    String gradeDescription;
    IconData gradeIcon;
    Color gradeColor;

    if (percentage >= 80) {
      gradeTitle = "Xuất sắc 🌟";
      gradeDescription = "Chúc mừng bạn! Bạn đã nắm vững toàn bộ kiến thức cơ bản từ Bài 1 đến Bài 7.";
      gradeIcon = Icons.stars_rounded;
      gradeColor = AppColors.primary;
      // Start confetti immediately
      _confettiController.play();
    } else if (percentage >= 50) {
      gradeTitle = "Khá 👍";
      gradeDescription = "Rất tốt! Bạn đạt mức khá, hãy ôn tập thêm các từ vựng khó để đạt điểm tối đa.";
      gradeIcon = Icons.thumb_up_alt_rounded;
      gradeColor = AppColors.secondary;
    } else {
      gradeTitle = "Cần ôn tập lại 📋";
      gradeDescription = "Bạn cần cố gắng thêm. Hãy luyện tập lại những câu đã làm sai để củng cố kiến thức.";
      gradeIcon = Icons.error_outline_rounded;
      gradeColor = AppColors.error;
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Stack(
        children: [
          // Confetti Animation Layer
          Align(
            alignment: Alignment.topCenter,
            child: ConfettiWidget(
              confettiController: _confettiController,
              blastDirectionality: BlastDirectionality.explosive,
              shouldLoop: false,
              colors: const [
                AppColors.primary,
                AppColors.secondary,
                AppColors.warning,
                Colors.pink,
                Colors.purple,
              ],
            ),
          ),

          // Main Scrollable Content
          SafeArea(
            child: Center(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  double maxWidth = constraints.maxWidth > 600 ? 500 : double.infinity;

                  return SingleChildScrollView(
                    padding: const EdgeInsets.all(24.0),
                    child: Center(
                      child: Container(
                        width: maxWidth,
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const SizedBox(height: 24),
                            // Grade Icon & Title
                            Center(
                              child: Column(
                                children: [
                                  Icon(gradeIcon, size: 96, color: gradeColor),
                                  const SizedBox(height: 16),
                                  Text(
                                    gradeTitle,
                                    style: TextStyle(
                                      fontSize: 32,
                                      fontWeight: FontWeight.bold,
                                      color: gradeColor,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 36),

                            // Circular Score Indicator
                            Center(
                              child: Stack(
                                alignment: Alignment.center,
                                children: [
                                  SizedBox(
                                    width: 160,
                                    height: 160,
                                    child: CircularProgressIndicator(
                                      value: percentage / 100,
                                      strokeWidth: 14,
                                      backgroundColor: Colors.grey.shade100,
                                      valueColor: AlwaysStoppedAnimation<Color>(gradeColor),
                                    ),
                                  ),
                                  Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        "${percentage.toInt()}%",
                                        style: const TextStyle(
                                          fontSize: 36,
                                          fontWeight: FontWeight.w900,
                                          color: AppColors.textPrimary,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        "$score / $total Câu Đúng",
                                        style: const TextStyle(
                                          fontSize: 13,
                                          color: AppColors.textSecondary,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 36),

                            // Evaluation Description Card
                            Container(
                              padding: const EdgeInsets.all(20),
                              decoration: BoxDecoration(
                                color: AppColors.surface,
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(color: Colors.grey.shade200, width: 2),
                              ),
                              child: Text(
                                gradeDescription,
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  fontSize: 16,
                                  color: AppColors.textPrimary,
                                  height: 1.5,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                            const SizedBox(height: 48),

                            // Retry Failed Questions Button (Only if failed questions exist and score is low)
                            if (percentage < 80 && state.incorrectQuestions.isNotEmpty)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 16.0),
                                child: ElevatedButton.icon(
                                  onPressed: () {
                                    notifier.retryFailedQuestions();
                                    Navigator.pushReplacement(
                                      context,
                                      MaterialPageRoute(builder: (_) => const Lesson9QuizView()),
                                    );
                                  },
                                  icon: const Icon(Icons.refresh_rounded, color: Colors.white),
                                  label: Text(
                                    "Làm Lại ${state.incorrectQuestions.length} Câu Sai",
                                    style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
                                  ),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: AppColors.secondary,
                                    padding: const EdgeInsets.symmetric(vertical: 16),
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                                    elevation: 1,
                                  ),
                                ),
                              ),

                            // Re-take full exam button
                            ElevatedButton(
                              onPressed: () {
                                notifier.resetQuiz();
                                Navigator.pop(context); // Go back to Setup screen
                              },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.primary,
                                padding: const EdgeInsets.symmetric(vertical: 18),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                                elevation: 1,
                              ),
                              child: const Text(
                                "Làm Đề Khác",
                                style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
                              ),
                            ),
                            const SizedBox(height: 12),

                            // Return Home Button
                            OutlinedButton(
                              onPressed: () {
                                notifier.resetQuiz();
                                Navigator.popUntil(context, (route) => route.isFirst);
                              },
                              style: OutlinedButton.styleFrom(
                                side: BorderSide(color: Colors.grey.shade300, width: 2),
                                padding: const EdgeInsets.symmetric(vertical: 18),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                              ),
                              child: const Text(
                                "Về Trang Chủ",
                                style: TextStyle(color: AppColors.textPrimary, fontSize: 18, fontWeight: FontWeight.bold),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}
