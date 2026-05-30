import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'lesson_detail_screen.dart';
import '../settings/settings_screen.dart';
import '../lesson_9/lesson_9_setup_screen.dart';
import '../../providers/lesson_provider.dart';
import '../../../core/constants/colors.dart';
import '../../../core/services/progress_service.dart';
import '../../../data/models/lesson.dart';
import '../../../data/models/lesson_progress.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lessonListAsync = ref.watch(lessonListProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text(
          'Học Tiếng Trung',
          style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.textPrimary, fontSize: 24),
        ),
        backgroundColor: AppColors.background,
        elevation: 0,
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.settings, color: AppColors.textPrimary),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const SettingsScreen()),
              );
            },
          ),
        ],
      ),
      body: lessonListAsync.when(
        data: (lessons) {
          if (lessons.isEmpty) {
            return const Center(child: Text("Không có bài học nào."));
          }
          return LayoutBuilder(
            builder: (context, constraints) {
              int crossAxisCount = constraints.maxWidth > 800 ? 3 : (constraints.maxWidth > 600 ? 2 : 1);
              // Đổi sang dạng Grid/List có tỷ lệ thích hợp cho màn hình điện thoại/máy tính
              double childAspectRatio = constraints.maxWidth > 600 ? 1.2 : 1.35;

              return GridView.builder(
                padding: const EdgeInsets.all(20.0),
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: crossAxisCount,
                  crossAxisSpacing: 16.0,
                  mainAxisSpacing: 16.0,
                  childAspectRatio: childAspectRatio,
                ),
                itemCount: lessons.length,
                itemBuilder: (context, index) {
                  final lesson = lessons[index];
                  return _LessonCard(
                    lesson: lesson,
                    onTap: () async {
                      if (lesson.id == '9') {
                        await Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => const Lesson9SetupScreen()),
                        );
                      } else {
                        await Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => LessonDetailScreen(lesson: lesson)),
                        );
                      }
                      // Khi quay lại Home, làm tươi màn hình để cập nhật tiến trình mới nhất
                      ref.invalidate(lessonListProvider);
                    },
                  );
                },
              );
            },
          );
        },
        loading: () => const Center(child: CircularProgressIndicator(color: AppColors.primary)),
        error: (err, stack) => Center(child: Text('Lỗi: $err')),
      ),
    );
  }
}

class _LessonCard extends ConsumerStatefulWidget {
  final Lesson lesson;
  final VoidCallback onTap;

  const _LessonCard({
    required this.lesson,
    required this.onTap,
  });

  @override
  ConsumerState<_LessonCard> createState() => _LessonCardState();
}

class _LessonCardState extends ConsumerState<_LessonCard> {
  LessonProgress? _progress;
  double _overallProgressPercent = 0.0;
  int _m1KnownCount = 0;
  int _m2CorrectCount = 0;
  String _m3ScoreText = "-";
  int _l9BestScore = 0;
  int _l9BestTotal = 0;

  @override
  void initState() {
    super.initState();
    _loadProgressData();
  }

  @override
  void didUpdateWidget(covariant _LessonCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.lesson.id != widget.lesson.id) {
      _loadProgressData();
    }
  }

  Future<void> _loadProgressData() async {
    if (widget.lesson.id == '9') {
      final prefs = await SharedPreferences.getInstance();
      final score = prefs.getInt('lesson_9_best_score') ?? 0;
      final total = prefs.getInt('lesson_9_best_total') ?? 0;
      if (mounted) {
        setState(() {
          _l9BestScore = score;
          _l9BestTotal = total;
          _overallProgressPercent = total > 0 ? (score / total) : 0.0;
        });
      }
      return;
    }

    final progressService = ref.read(progressServiceProvider);
    final prog = await progressService.getProgress(
      widget.lesson.id,
      widget.lesson.vocabulary.length,
      widget.lesson.sentences.length,
      widget.lesson.testQuestions.length,
    );

    // Tính toán tiến độ m1
    _m1KnownCount = prog.m1.knownVocabIds.length;
    double m1Percent = widget.lesson.vocabulary.isEmpty
        ? 0.0
        : (prog.m1.completed ? 1.0 : (_m1KnownCount / widget.lesson.vocabulary.length));

    // Tính toán tiến độ m2
    _m2CorrectCount = prog.m2.scores.where((s) => s >= 80).length;
    double m2Percent = widget.lesson.sentences.isEmpty
        ? 0.0
        : (prog.m2.completed ? 1.0 : (prog.m2.scores.where((s) => s >= 0).length / widget.lesson.sentences.length));

    // Tính toán tiến độ m3
    if (prog.m3.completed) {
      _m3ScoreText = "${prog.m3.score}";
    }
    double m3Percent = prog.m3.completed ? 1.0 : 0.0;

    // Tổng tiến trình bình quân
    double overall = (m1Percent + m2Percent + m3Percent) / 3.0;

    if (mounted) {
      setState(() {
        _progress = prog;
        _m1KnownCount = _m1KnownCount;
        _m2CorrectCount = _m2CorrectCount;
        _m3ScoreText = _m3ScoreText;
        _overallProgressPercent = overall;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    // Tự động reload tiến trình khi widget build lại (hỗ trợ update khi back về)
    _loadProgressData();

    final bool isLesson9 = widget.lesson.id == '9';

    return GestureDetector(
      onTap: widget.onTap,
      child: Container(
        decoration: BoxDecoration(
          color: isLesson9 ? Colors.white : AppColors.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isLesson9 ? AppColors.warning : Colors.grey.shade200,
            width: isLesson9 ? 2.5 : 2,
          ),
          boxShadow: [
            BoxShadow(
              color: isLesson9 ? AppColors.warning.withOpacity(0.2) : Colors.grey.shade300,
              offset: const Offset(0, 6),
              blurRadius: isLesson9 ? 4 : 0,
            ),
          ],
        ),
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: (isLesson9 ? AppColors.warning : AppColors.primary).withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    isLesson9 ? Icons.emoji_events_rounded : Icons.menu_book_rounded,
                    size: 28,
                    color: isLesson9 ? AppColors.warning : AppColors.primary,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(
                    widget.lesson.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: isLesson9 ? AppColors.warning.withValues(alpha: 0.8) : AppColors.textPrimary,
                    ),
                  ),
                ),
                if (isLesson9)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppColors.warning,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Text(
                      "FINAL",
                      style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            const Divider(height: 1),
            const SizedBox(height: 12),
            // Chi tiết 3 Module
            Expanded(
              child: isLesson9
                  ? Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          "Đánh giá toàn khóa học",
                          style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                        ),
                        const SizedBox(height: 6),
                        const Text(
                          "Kiểm tra năng lực dịch câu và trắc nghiệm tổng hợp 105 câu từ Bài 1 đến Bài 7.",
                          style: TextStyle(fontSize: 12, color: AppColors.textSecondary, height: 1.3),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            const Icon(Icons.emoji_events_rounded, size: 18, color: AppColors.warning),
                            const SizedBox(width: 8),
                            Text(
                              _l9BestTotal > 0
                                  ? "Thành tích: $_l9BestScore / $_l9BestTotal câu"
                                  : "Trạng thái: Chưa thi",
                              style: const TextStyle(fontSize: 13, color: AppColors.textPrimary, fontWeight: FontWeight.bold),
                            ),
                          ],
                        ),
                      ],
                    )
                  : Column(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        _buildModuleStatusRow(
                          icon: Icons.style,
                          color: AppColors.primary,
                          label: "Học từ mới:",
                          valueText: _progress?.m1.completed == true
                              ? "Hoàn thành ✓"
                              : "$_m1KnownCount / ${widget.lesson.vocabulary.length} từ",
                          isCompleted: _progress?.m1.completed ?? false,
                        ),
                        _buildModuleStatusRow(
                          icon: Icons.edit_note,
                          color: AppColors.secondary,
                          label: "Luyện viết:",
                          valueText: _progress?.m2.completed == true
                              ? "Hoàn thành ✓"
                              : "$_m2CorrectCount / ${widget.lesson.sentences.length} câu đúng",
                          isCompleted: _progress?.m2.completed ?? false,
                        ),
                        _buildModuleStatusRow(
                          icon: Icons.assignment_turned_in,
                          color: AppColors.warning,
                          label: "Bài test:",
                          valueText: _progress?.m3.completed == true
                              ? "Điểm: $_m3ScoreText / ${widget.lesson.testQuestions.length}"
                              : "Chưa hoàn thành",
                          isCompleted: _progress?.m3.completed ?? false,
                        ),
                      ],
                    ),
            ),
            const SizedBox(height: 12),
            // Thanh tiến độ tổng hợp
            Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      isLesson9 ? 'Điểm số tốt nhất:' : 'Tiến độ bài học:',
                      style: const TextStyle(fontSize: 12, color: AppColors.textSecondary, fontWeight: FontWeight.bold),
                    ),
                    Text(
                      '${(_overallProgressPercent * 100).toInt()}%',
                      style: TextStyle(
                        fontSize: 12,
                        color: isLesson9 ? AppColors.warning : AppColors.primary,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: _overallProgressPercent,
                    backgroundColor: Colors.grey.shade200,
                    valueColor: AlwaysStoppedAnimation<Color>(isLesson9 ? AppColors.warning : AppColors.primary),
                    minHeight: 8,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildModuleStatusRow({
    required IconData icon,
    required Color color,
    required String label,
    required String valueText,
    required bool isCompleted,
  }) {
    return Row(
      children: [
        Icon(icon, size: 18, color: color),
        const SizedBox(width: 8),
        Text(
          label,
          style: const TextStyle(fontSize: 13, color: AppColors.textSecondary, fontWeight: FontWeight.w600),
        ),
        const Spacer(),
        Text(
          valueText,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.bold,
            color: isCompleted ? Colors.green.shade700 : AppColors.textPrimary,
          ),
        ),
      ],
    );
  }
}
