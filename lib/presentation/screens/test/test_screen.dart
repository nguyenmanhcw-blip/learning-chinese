import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:confetti/confetti.dart';
import '../../providers/test_provider.dart';
import '../../../core/constants/colors.dart';
import '../../../data/models/test_question.dart';

class TestScreen extends ConsumerStatefulWidget {
  final String lessonId;
  const TestScreen({Key? key, required this.lessonId}) : super(key: key);

  @override
  ConsumerState<TestScreen> createState() => _TestScreenState();
}

class _TestScreenState extends ConsumerState<TestScreen> {
  final TextEditingController _inputController = TextEditingController();
  late ConfettiController _confettiController;

  @override
  void initState() {
    super.initState();
    _confettiController = ConfettiController(duration: const Duration(seconds: 3));
  }

  @override
  void dispose() {
    _inputController.dispose();
    _confettiController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(testProvider(widget.lessonId));
    final notifier = ref.read(testProvider(widget.lessonId).notifier);

    if (state.questions.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: const Text('Bài Test')),
        body: const Center(child: Text("Không có câu hỏi nào.")),
      );
    }

    if (state.isCompleted) {
      _confettiController.play();
      return Scaffold(
        backgroundColor: AppColors.background,
        body: Stack(
          children: [
            Align(
              alignment: Alignment.topCenter,
              child: ConfettiWidget(
                confettiController: _confettiController,
                blastDirectionality: BlastDirectionality.explosive,
                shouldLoop: false,
                colors: const [AppColors.primary, AppColors.secondary, Colors.pink, AppColors.warning, Colors.purple],
              ),
            ),
            Center(
              child: Padding(
                padding: const EdgeInsets.all(24.0),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.stars_rounded, color: AppColors.warning, size: 120),
                    const SizedBox(height: 24),
                    const Text("Chúc mừng bạn!", style: TextStyle(fontSize: 32, fontWeight: FontWeight.bold, color: AppColors.textPrimary)),
                    const SizedBox(height: 12),
                    Text(
                      "Điểm số: ${state.score} / ${state.questions.length}",
                      style: const TextStyle(fontSize: 24, color: AppColors.primary, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 48),
                    ElevatedButton(
                      onPressed: () => Navigator.of(context).pop(),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        padding: const EdgeInsets.symmetric(horizontal: 48, vertical: 16),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
                      ),
                      child: const Text("Về trang chủ", style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
                    )
                  ],
                ),
              ),
            ),
          ],
        ),
      );
    }

    final currentQ = state.questions[state.currentIndex];
    final progress = (state.currentIndex) / state.questions.length;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Bài Test Tổng Hợp', style: TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.bold)),
        centerTitle: true,
        backgroundColor: AppColors.background,
        elevation: 0,
        iconTheme: const IconThemeData(color: AppColors.textPrimary),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 12.0),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        "Tiến độ làm bài",
                        style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: AppColors.textSecondary),
                      ),
                      Text(
                        "${state.currentIndex + 1} / ${state.questions.length}",
                        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: AppColors.primary),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: LinearProgressIndicator(
                      value: progress,
                      minHeight: 12,
                      backgroundColor: Colors.grey.shade300,
                      valueColor: const AlwaysStoppedAnimation<Color>(AppColors.primary),
                    ),
                  ),
                ],
              ),
            ),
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
  }

  Widget _buildMultipleChoice(TestQuestion q, TestState state, TestNotifier notifier) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 12),
        Text(
          q.questionText,
          style: const TextStyle(fontSize: 26, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 40),
        ...q.options.map((option) {
          bool isSelected = state.selectedAnswer == option;
          Color btnColor = AppColors.surface;
          Color txtColor = AppColors.textPrimary;
          BorderSide border = BorderSide(color: Colors.grey.shade300, width: 2);

          if (state.selectedAnswer != null) {
            bool isCorrectOption = option == q.correctAnswer;
            if (isCorrectOption) {
              btnColor = Colors.green.shade50;
              txtColor = Colors.green.shade700;
              border = BorderSide(color: Colors.green.shade700, width: 2);
            } else if (isSelected) {
              btnColor = Colors.red.shade50;
              txtColor = Colors.red.shade700;
              border = BorderSide(color: Colors.red.shade700, width: 2);
            }
          }

          return Padding(
            padding: const EdgeInsets.only(bottom: 16.0),
            child: InkWell(
              onTap: state.selectedAnswer != null ? null : () => notifier.submitMultipleChoice(option),
              borderRadius: BorderRadius.circular(16),
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
                decoration: BoxDecoration(
                  color: btnColor,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: border.color, width: border.width),
                ),
                child: Text(
                  option,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 20, 
                    color: txtColor, 
                    fontWeight: isSelected || (state.selectedAnswer != null && option == q.correctAnswer) 
                        ? FontWeight.bold 
                        : FontWeight.normal
                  ),
                ),
              ),
            ),
          );
        }).toList(),
        const SizedBox(height: 32),
        if (state.selectedAnswer != null)
          _buildNextButton(notifier, state.isAnswerCorrect ?? false),
      ],
    );
  }

  Widget _buildTyping(TestQuestion q, TestState state, TestNotifier notifier) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 12),
        Text(
          q.questionText,
          style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
        ),
        const SizedBox(height: 12),
        if (q.pinyinHint.isNotEmpty)
          Text(
            q.pinyinHint,
            style: const TextStyle(fontSize: 18, color: AppColors.textSecondary, fontStyle: FontStyle.italic),
          ),
        const SizedBox(height: 32),
        TextField(
          controller: _inputController,
          enabled: state.selectedAnswer == null,
          style: const TextStyle(fontSize: 24, color: AppColors.textPrimary),
          decoration: InputDecoration(
            hintText: "Nhập câu trả lời...",
            filled: true,
            fillColor: AppColors.surface,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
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
              child: Text(
                (state.isAnswerCorrect == true) ? "Chính xác! 🌟" : "Chưa chính xác! Đáp án đúng: ${q.correctAnswer}",
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: (state.isAnswerCorrect == true) ? Colors.green.shade700 : Colors.red.shade700,
                ),
              ),
            ),
            const SizedBox(height: 32),
            _buildNextButton(notifier, state.isAnswerCorrect ?? false),
          ]
      ],
    );
  }

  Widget _buildNextButton(TestNotifier notifier, bool isCorrect) {
    return ElevatedButton(
      onPressed: () {
        _inputController.clear();
        notifier.nextQuestion();
      },
      style: ElevatedButton.styleFrom(
        backgroundColor: isCorrect ? Colors.green.shade700 : Colors.red.shade700,
        padding: const EdgeInsets.symmetric(vertical: 16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      child: const Text("Tiếp tục", style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
    );
  }
}
