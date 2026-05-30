import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/colors.dart';
import '../../../data/models/test_question.dart';
import '../../providers/lesson_9_provider.dart';
import 'lesson_9_result_view.dart';

class Lesson9QuizView extends ConsumerStatefulWidget {
  const Lesson9QuizView({Key? key}) : super(key: key);

  @override
  ConsumerState<Lesson9QuizView> createState() => _Lesson9QuizViewState();
}

class _Lesson9QuizViewState extends ConsumerState<Lesson9QuizView> {
  final TextEditingController _inputController = TextEditingController();

  @override
  void dispose() {
    _inputController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(lesson9Provider);
    final notifier = ref.read(lesson9Provider.notifier);

    // If completed, navigate to result screen automatically
    if (state.isCompleted) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const Lesson9ResultView()),
        );
      });
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    if (state.quizQuestions.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: const Text('Bài Thi')),
        body: const Center(child: Text("Không có câu hỏi nào.")),
      );
    }

    final currentQ = state.quizQuestions[state.currentIndex];
    final double progress = (state.currentIndex) / state.quizQuestions.length;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(
          state.mode == 'retry_failed' ? 'Làm Lại Câu Sai' : 'Kiểm Tra Tổng Hợp',
          style: const TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
        backgroundColor: AppColors.background,
        elevation: 0,
        iconTheme: const IconThemeData(color: AppColors.textPrimary),
      ),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            double maxWidth = constraints.maxWidth > 600 ? 500 : double.infinity;

            return Center(
              child: Container(
                width: maxWidth,
                child: Column(
                  children: [
                    // Top Progress Bar
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 12.0),
                      child: Column(
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                state.mode == 'retry_failed' ? "Tiến độ sửa sai" : "Tiến độ bài thi",
                                style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: AppColors.textSecondary),
                              ),
                              Text(
                                "${state.currentIndex + 1} / ${state.quizQuestions.length}",
                                style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: AppColors.primary),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: LinearProgressIndicator(
                              value: progress,
                              minHeight: 10,
                              backgroundColor: Colors.grey.shade200,
                              valueColor: const AlwaysStoppedAnimation<Color>(AppColors.primary),
                            ),
                          ),
                        ],
                      ),
                    ),

                    // Scrollable Question Viewport (Avoid Keyboard overlap)
                    Expanded(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.all(24.0),
                        child: currentQ.type == 'multiple_choice'
                            ? _buildMultipleChoice(currentQ, state, notifier)
                            : _buildTyping(currentQ, state, notifier),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildMultipleChoice(TestQuestion q, Lesson9State state, Lesson9Notifier notifier) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 12),
        Text(
          q.questionText,
          style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: AppColors.textPrimary, height: 1.4),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 40),
        ...q.options.map((option) {
          bool isSelected = state.selectedAnswer == option;
          Color btnColor = AppColors.surface;
          Color txtColor = AppColors.textPrimary;
          BorderSide border = BorderSide(color: Colors.grey.shade200, width: 2);

          if (state.selectedAnswer != null) {
            bool isCorrectOption = option == q.correctAnswer;
            if (isCorrectOption) {
              btnColor = Colors.green.shade50;
              txtColor = Colors.green.shade700;
              border = BorderSide(color: Colors.green.shade700, width: 2.5);
            } else if (isSelected) {
              btnColor = Colors.red.shade50;
              txtColor = Colors.red.shade700;
              border = BorderSide(color: Colors.red.shade700, width: 2.5);
            }
          }

          return Padding(
            padding: const EdgeInsets.only(bottom: 16.0),
            child: InkWell(
              onTap: state.selectedAnswer != null ? null : () => notifier.submitMultipleChoice(option),
              borderRadius: BorderRadius.circular(16),
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 20),
                decoration: BoxDecoration(
                  color: btnColor,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: border.color, width: border.width),
                ),
                child: Text(
                  option,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 18,
                    color: txtColor,
                    fontWeight: isSelected || (state.selectedAnswer != null && option == q.correctAnswer)
                        ? FontWeight.bold
                        : FontWeight.normal,
                  ),
                ),
              ),
            ),
          );
        }).toList(),
        const SizedBox(height: 32),
        if (state.selectedAnswer != null)
          _buildNextButton(notifier),
      ],
    );
  }

  Widget _buildTyping(TestQuestion q, Lesson9State state, Lesson9Notifier notifier) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 12),
        const Text(
          "Dịch câu hỏi sau:",
          style: TextStyle(fontSize: 15, color: AppColors.textSecondary, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        Text(
          q.questionText,
          style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: AppColors.textPrimary, height: 1.3),
        ),
        const SizedBox(height: 16),
        if (q.pinyinHint.isNotEmpty)
          Text(
            "Gợi ý Pinyin: ${q.pinyinHint}",
            style: const TextStyle(fontSize: 16, color: AppColors.secondary, fontStyle: FontStyle.italic),
          ),
        const SizedBox(height: 32),
        TextField(
          controller: _inputController,
          enabled: state.selectedAnswer == null,
          style: const TextStyle(fontSize: 20, color: AppColors.textPrimary),
          decoration: InputDecoration(
            hintText: "Nhập đáp án tiếng Trung...",
            filled: true,
            fillColor: Colors.white,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide(color: Colors.grey.shade300, width: 1.5)),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: const BorderSide(color: AppColors.primary, width: 2),
            ),
          ),
        ),
        const SizedBox(height: 24),
        if (state.selectedAnswer == null)
          ElevatedButton(
            onPressed: () {
              FocusScope.of(context).unfocus();
              if (_inputController.text.trim().isNotEmpty) {
                notifier.submitTyping(_inputController.text);
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.secondary,
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            ),
            child: const Text("Kiểm tra", style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
          ),
        if (state.selectedAnswer != null)
          ...[
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: (state.isAnswerCorrect == true) ? Colors.green.shade50 : Colors.red.shade50,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: (state.isAnswerCorrect == true) ? Colors.green.shade700 : Colors.red.shade700, width: 2),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    (state.isAnswerCorrect == true) ? "Chính xác! 🎉" : "Chưa chính xác!",
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: (state.isAnswerCorrect == true) ? Colors.green.shade700 : Colors.red.shade700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    "Đáp án đúng: ${q.correctAnswer}",
                    style: TextStyle(
                      fontSize: 16,
                      color: (state.isAnswerCorrect == true) ? Colors.green.shade900 : Colors.red.shade900,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 32),
            _buildNextButton(notifier),
          ]
      ],
    );
  }

  Widget _buildNextButton(Lesson9Notifier notifier) {
    return ElevatedButton(
      onPressed: () {
        _inputController.clear();
        notifier.nextQuestion();
      },
      style: ElevatedButton.styleFrom(
        backgroundColor: AppColors.primary,
        padding: const EdgeInsets.symmetric(vertical: 18),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      ),
      child: const Text("Tiếp tục", style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
    );
  }
}
