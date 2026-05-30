import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/colors.dart';
import '../../providers/lesson_9_provider.dart';
import 'lesson_9_quiz_view.dart';

class Lesson9SetupScreen extends ConsumerStatefulWidget {
  const Lesson9SetupScreen({Key? key}) : super(key: key);

  @override
  ConsumerState<Lesson9SetupScreen> createState() => _Lesson9SetupScreenState();
}

class _Lesson9SetupScreenState extends ConsumerState<Lesson9SetupScreen> {
  String _selectedMode = 'short_15'; // Default mode: 15 questions

  @override
  void initState() {
    super.initState();
    // Reset any ongoing quiz to return to setup state
    Future.microtask(() {
      ref.read(lesson9Provider.notifier).resetQuiz();
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(lesson9Provider);
    final notifier = ref.read(lesson9Provider.notifier);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text(
          'Bài Thi Cuối Khóa',
          style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.textPrimary),
        ),
        centerTitle: true,
        backgroundColor: AppColors.background,
        elevation: 0,
        iconTheme: const IconThemeData(color: AppColors.textPrimary),
      ),
      body: state.isLoading
          ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
          : SafeArea(
              child: Center(
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    // Responsive width limit for tablets & foldables
                    double cardWidth = constraints.maxWidth > 600 ? 500 : double.infinity;

                    return SingleChildScrollView(
                      padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 24.0),
                      child: Center(
                        child: Container(
                          width: cardWidth,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              // Decorative Header
                              Container(
                                padding: const EdgeInsets.all(24),
                                decoration: BoxDecoration(
                                  color: AppColors.primary.withOpacity(0.1),
                                  borderRadius: BorderRadius.circular(24),
                                  border: Border.all(color: AppColors.primary.withOpacity(0.3), width: 2),
                                ),
                                child: Column(
                                  children: [
                                    const Icon(
                                      Icons.workspace_premium_rounded,
                                      size: 72,
                                      color: AppColors.warning,
                                    ),
                                    const SizedBox(height: 16),
                                    const Text(
                                      "ĐÁNH GIÁ NĂNG LỰC",
                                      style: TextStyle(
                                        fontSize: 22,
                                        fontWeight: FontWeight.bold,
                                        color: AppColors.textPrimary,
                                        letterSpacing: 1.2,
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    const Text(
                                      "Tổng hợp toàn bộ kiến thức từ Bài 1 đến Bài 7. Bài thi gồm cả trắc nghiệm và tự luận dịch câu viết.",
                                      textAlign: TextAlign.center,
                                      style: TextStyle(fontSize: 14, color: AppColors.textSecondary, height: 1.4),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 32),

                              // High Score Info Box
                              _buildHighScoreBox(state),
                              const SizedBox(height: 32),

                              const Text(
                                "Chọn chế độ thi:",
                                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                              ),
                              const SizedBox(height: 16),

                              // Selection Cards
                              _buildModeCard(
                                mode: 'short_15',
                                title: "Thi ngắn gọn (15 câu)",
                                subtitle: "Trích ngẫu nhiên 15 câu hỏi ôn nhanh.",
                                icon: Icons.bolt,
                                color: AppColors.secondary,
                              ),
                              const SizedBox(height: 16),
                              _buildModeCard(
                                mode: 'short_30',
                                title: "Thi bán phần (30 câu)",
                                subtitle: "Trích ngẫu nhiên 30 câu hỏi kiểm tra nhanh.",
                                icon: Icons.speed,
                                color: AppColors.warning,
                              ),
                              const SizedBox(height: 16),
                              _buildModeCard(
                                mode: 'comprehensive_105',
                                title: "Thi toàn diện (105 câu)",
                                subtitle: "Kiểm tra toàn bộ kho đề 105 câu để lấy chứng nhận.",
                                icon: Icons.stars_rounded,
                                color: AppColors.primary,
                              ),
                              const SizedBox(height: 48),

                              // Start Button
                              ElevatedButton(
                                onPressed: () {
                                  notifier.startQuiz(_selectedMode);
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(builder: (_) => const Lesson9QuizView()),
                                  );
                                },
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppColors.primary,
                                  padding: const EdgeInsets.symmetric(vertical: 18),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  elevation: 2,
                                  shadowColor: AppColors.primary.withOpacity(0.4),
                                ),
                                child: const Text(
                                  "BẮT ĐẦU THI",
                                  style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold, letterSpacing: 1.1),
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
    );
  }

  Widget _buildHighScoreBox(Lesson9State state) {
    if (state.bestTotal == 0) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        decoration: BoxDecoration(
          color: Colors.grey.shade50,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.grey.shade200, width: 1.5),
        ),
        child: const Row(
          children: [
            Icon(Icons.emoji_events_outlined, color: Colors.grey, size: 24),
            SizedBox(width: 12),
            Text(
              "Thành tích tốt nhất: ",
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: AppColors.textSecondary),
            ),
            Spacer(),
            Text(
              "Chưa thi",
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
            )
          ],
        ),
      );
    }

    final double bestPercent = (state.bestScore / state.bestTotal) * 100;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      decoration: BoxDecoration(
        color: AppColors.warning.withOpacity(0.05),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.warning.withOpacity(0.4), width: 1.5),
      ),
      child: Row(
        children: [
          const Icon(Icons.emoji_events_rounded, color: AppColors.warning, size: 28),
          const SizedBox(width: 12),
          const Text(
            "Thành tích tốt nhất: ",
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
          ),
          const Spacer(),
          Text(
            "${state.bestScore} / ${state.bestTotal} (${bestPercent.toInt()}%)",
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: AppColors.warning),
          )
        ],
      ),
    );
  }

  Widget _buildModeCard({
    required String mode,
    required String title,
    required String subtitle,
    required IconData icon,
    required Color color,
  }) {
    final bool isSelected = _selectedMode == mode;

    return InkWell(
      onTap: () {
        setState(() {
          _selectedMode = mode;
        });
      },
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: isSelected ? color.withOpacity(0.05) : Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected ? color : Colors.grey.shade200,
            width: isSelected ? 3 : 2,
          ),
          boxShadow: isSelected
              ? []
              : [
                  BoxShadow(
                    color: Colors.grey.shade100,
                    offset: const Offset(0, 4),
                    blurRadius: 8,
                  )
                ],
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: color.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: color, size: 28),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: isSelected ? color : AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
                  ),
                ],
              ),
            ),
            Icon(
              isSelected ? Icons.radio_button_checked_rounded : Icons.radio_button_off_rounded,
              color: isSelected ? color : Colors.grey.shade400,
              size: 24,
            ),
          ],
        ),
      ),
    );
  }
}
