import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../providers/writing_provider.dart';
import '../../../core/constants/colors.dart';
import '../../../core/services/gemini_service.dart';

class WritingScreen extends ConsumerStatefulWidget {
  final String lessonId;
  const WritingScreen({Key? key, required this.lessonId}) : super(key: key);

  @override
  ConsumerState<WritingScreen> createState() => _WritingScreenState();
}

class _WritingScreenState extends ConsumerState<WritingScreen> {
  final TextEditingController _inputController = TextEditingController();
  bool _showPinyinHint = false;
  GeminiGradingResult? _shownResult;

  @override
  void dispose() {
    _inputController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(writingProvider(widget.lessonId));
    final notifier = ref.read(writingProvider(widget.lessonId).notifier);

    if (state.sentences.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: const Text('Luyện Viết')),
        body: const Center(child: Text("Không có câu hỏi nào.")),
      );
    }

    // Tự động kích hoạt Bottom Sheet khi có kết quả mới từ AI (chỉ hiển thị 1 lần duy nhất khi kết quả thay đổi)
    if (state.lastResult != null && state.lastResult != _shownResult) {
      _shownResult = state.lastResult;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _showGradingBottomSheet(context, state.lastResult!, () {
          _shownResult = null; // Reset để sẵn sàng nhận kết quả tiếp theo
          _inputController.clear();
          setState(() {
            _showPinyinHint = false;
          });
          notifier.nextSentence();
        });
      });
    }

    if (state.isCompleted) {
      return Scaffold(
        backgroundColor: AppColors.background,
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.celebration, color: AppColors.primary, size: 100),
                const SizedBox(height: 16),
                const Text(
                  "Hoàn thành phần luyện viết!",
                  style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                ),
                const SizedBox(height: 12),
                const Text(
                  "Kỹ năng dịch câu của bạn đã được Gemini chấm điểm và nhận xét kĩ càng.",
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 16, color: AppColors.textSecondary),
                ),
                const SizedBox(height: 32),
                ElevatedButton(
                  onPressed: () => Navigator.of(context).pop(),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    minimumSize: const Size(200, 50),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  ),
                  child: const Text("Trở về", style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                )
              ],
            ),
          ),
        ),
      );
    }

    final currentSentence = state.sentences[state.currentIndex];
    final int total = state.sentences.length;
    final int correctCount = state.scores.where((s) => s >= 80).length;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Luyện Viết (AI Chấm)', style: TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.bold)),
        centerTitle: true,
        backgroundColor: AppColors.background,
        elevation: 0,
        iconTheme: const IconThemeData(color: AppColors.textPrimary),
      ),
      body: SafeArea(
        child: Column(
          children: [
            // Segmented Progress Bar & Counter
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 12.0),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        "Tiến độ viết câu",
                        style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: AppColors.textSecondary),
                      ),
                      Text(
                        "Đúng: $correctCount / $total",
                        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: AppColors.primary),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  _buildSegmentedProgressBar(state),
                ],
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text(
                      "Dịch câu sau sang tiếng Trung:",
                      style: TextStyle(fontSize: 16, color: AppColors.textSecondary, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      currentSentence.vietnamese,
                      style: const TextStyle(fontSize: 26, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                    ),
                    const SizedBox(height: 12),
                    Align(
                      alignment: Alignment.centerRight,
                      child: IconButton(
                        icon: Icon(
                          Icons.lightbulb,
                          color: _showPinyinHint ? AppColors.warning : Colors.grey.shade400,
                          size: 32,
                        ),
                        onPressed: () {
                          setState(() {
                            _showPinyinHint = !_showPinyinHint;
                          });
                        },
                      ),
                    ),
                    if (_showPinyinHint)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 16.0),
                        child: Text(
                          currentSentence.pinyinHint,
                          style: const TextStyle(fontSize: 18, color: AppColors.textSecondary, fontStyle: FontStyle.italic),
                          textAlign: TextAlign.right,
                        ),
                      ),
                    TextField(
                      controller: _inputController,
                      style: const TextStyle(fontSize: 24, color: AppColors.textPrimary),
                      maxLines: 3,
                      decoration: InputDecoration(
                        hintText: "Gõ Hán tự vào đây...",
                        filled: true,
                        fillColor: AppColors.surface,
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: const BorderSide(color: AppColors.primary, width: 2),
                        ),
                      ),
                    ),
                    const SizedBox(height: 32),
                    if (state.isLoading)
                      const Center(child: CircularProgressIndicator(color: AppColors.primary))
                    else
                      ElevatedButton(
                        onPressed: () {
                          FocusScope.of(context).unfocus();
                          notifier.submitAnswer(_inputController.text);
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.secondary,
                          padding: const EdgeInsets.symmetric(vertical: 18),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                        ),
                        child: const Text("Kiểm tra (AI)", style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSegmentedProgressBar(WritingState state) {
    return Row(
      children: List.generate(state.sentences.length, (index) {
        final score = state.scores[index];
        final isCurrent = index == state.currentIndex;

        Color segmentColor = Colors.grey.shade200;
        if (score >= 80) {
          segmentColor = Colors.green;
        } else if (score >= 0 && score < 80) {
          segmentColor = Colors.red;
        }

        return Expanded(
          child: Container(
            margin: const EdgeInsets.symmetric(horizontal: 2.0),
            height: isCurrent ? 14 : 8,
            decoration: BoxDecoration(
              color: segmentColor,
              borderRadius: BorderRadius.circular(4),
              border: isCurrent
                  ? Border.all(color: AppColors.primary, width: 2)
                  : null,
            ),
          ),
        );
      }),
    );
  }

  void _showGradingBottomSheet(
    BuildContext context,
    GeminiGradingResult result,
    VoidCallback onNext,
  ) {
    // Phân loại màu sắc theo điểm số
    Color themeColor;
    Color bgColor;
    String statusTitle;
    IconData statusIcon;

    if (result.score >= 80) {
      themeColor = Colors.green.shade700;
      bgColor = Colors.green.shade50;
      statusTitle = "Tuyệt vời! 🎉";
      statusIcon = Icons.check_circle_rounded;
    } else if (result.score >= 50) {
      themeColor = Colors.orange.shade700;
      bgColor = Colors.amber.shade50;
      statusTitle = "Cần cải thiện thêm 💡";
      statusIcon = Icons.lightbulb_rounded;
    } else {
      themeColor = Colors.red.shade700;
      bgColor = Colors.red.shade50;
      statusTitle = "Chưa chính xác 😢";
      statusIcon = Icons.cancel_rounded;
    }

    showModalBottomSheet(
      context: context,
      isDismissible: false,
      enableDrag: false,
      useSafeArea: true, // Bảo vệ Bottom Sheet tránh phím điều hướng hệ thống
      backgroundColor: Colors.transparent,
      builder: (BuildContext bc) {
        return SafeArea(
          top: false, // Chỉ bảo vệ ở cạnh đáy màn hình
          child: Container(
            decoration: BoxDecoration(
              color: bgColor,
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(24),
                topRight: Radius.circular(24),
              ),
              border: Border.all(color: themeColor, width: 2),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.15),
                  blurRadius: 10,
                  offset: const Offset(0, -4),
                )
              ],
            ),
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
              Row(
                children: [
                  Icon(statusIcon, color: themeColor, size: 36),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      "$statusTitle (Điểm: ${result.score})",
                      style: TextStyle(
                        color: themeColor,
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              const Text(
                "Nhận xét từ giáo viên AI:",
                style: TextStyle(fontSize: 14, color: AppColors.textSecondary, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 4),
              Text(
                result.comment,
                style: const TextStyle(fontSize: 16, color: AppColors.textPrimary, height: 1.4),
              ),
              if (result.correctSentence.isNotEmpty) ...[
                const SizedBox(height: 16),
                const Text(
                  "Câu dịch mẫu chuẩn:",
                  style: TextStyle(fontSize: 14, color: AppColors.textSecondary, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 4),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: themeColor.withOpacity(0.3)),
                  ),
                  child: SelectableText(
                    result.correctSentence,
                    style: TextStyle(fontSize: 20, color: themeColor, fontWeight: FontWeight.bold),
                  ),
                ),
              ],
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: () {
                  Navigator.of(bc).pop(); // Đóng bottom sheet
                  onNext(); // Thực hiện chuyển câu
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: themeColor,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  elevation: 0,
                ),
                child: const Text(
                  "Tiếp tục học",
                  style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}
}
