import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/colors.dart';
import '../../providers/listening_provider.dart';

class ListeningScreen extends ConsumerStatefulWidget {
  final String lessonId;

  const ListeningScreen({Key? key, required this.lessonId}) : super(key: key);

  @override
  ConsumerState<ListeningScreen> createState() => _ListeningScreenState();
}

class _ListeningScreenState extends ConsumerState<ListeningScreen> {
  final TextEditingController _answerController = TextEditingController();

  @override
  void dispose() {
    _answerController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(listeningProvider(widget.lessonId));
    final notifier = ref.read(listeningProvider(widget.lessonId).notifier);

    ref.listen(listeningProvider(widget.lessonId).select((s) => s.currentIndex), (prev, next) {
      if (prev != next) {
        _answerController.clear();
      }
    });

    if (state.sentences.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: const Text('Luyện Nghe Offline')),
        body: const Center(child: Text("Không có dữ liệu câu hỏi.")),
      );
    }

    if (state.isCompleted) {
      return _buildCompletedPhase(context, notifier);
    }

    final total = state.shuffledSentenceIds.length;
    final progress = total > 0 ? (state.currentIndex + 1) / total : 0.0;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text('Câu ${state.currentIndex + 1} / $total', style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.textPrimary)),
        backgroundColor: AppColors.background,
        elevation: 0,
        iconTheme: const IconThemeData(color: AppColors.textPrimary),
      ),
      body: SafeArea(
        child: Column(
          children: [
            LinearProgressIndicator(
              value: progress,
              backgroundColor: AppColors.surface,
              valueColor: const AlwaysStoppedAnimation<Color>(AppColors.primary),
              minHeight: 8,
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24.0),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SizedBox(height: 40),
                    // Speaker Icon
                    Center(
                      child: InkWell(
                        onTap: () => notifier.playCurrentAudio(),
                        borderRadius: BorderRadius.circular(60),
                        child: Container(
                          padding: const EdgeInsets.all(32),
                          decoration: BoxDecoration(
                            color: AppColors.secondary.withOpacity(0.1),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.volume_up,
                            size: 80,
                            color: AppColors.secondary,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 32),
                    // Speed Buttons
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        _buildSpeedButton(
                          title: "Bình thường",
                          rate: 0.5,
                          currentRate: state.speechRate,
                          onTap: () => notifier.setSpeechRate(0.5),
                        ),
                        const SizedBox(width: 16),
                        _buildSpeedButton(
                          title: "Tốc độ chậm",
                          rate: 0.3,
                          currentRate: state.speechRate,
                          onTap: () => notifier.setSpeechRate(0.3),
                        ),
                      ],
                    ),
                    const SizedBox(height: 40),
                    // Answer Section
                    if (!state.isAnswerVisible)
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          TextField(
                            controller: _answerController,
                            textInputAction: TextInputAction.done,
                            onSubmitted: (_) {
                              FocusScope.of(context).unfocus();
                              notifier.submitAnswer(_answerController.text);
                            },
                            decoration: InputDecoration(
                              hintText: "Nhập nghĩa tiếng Việt (tùy chọn)...",
                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                              filled: true,
                              fillColor: AppColors.surface,
                            ),
                            minLines: 1,
                            maxLines: 3,
                          ),
                        ],
                      )
                    else
                      Container(
                        padding: const EdgeInsets.all(24),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: Colors.grey.shade300),
                        ),
                        child: Column(
                          children: [
                            if (state.lastResult != null && _answerController.text.trim().isNotEmpty) ...[
                              Container(
                                padding: const EdgeInsets.all(16),
                                decoration: BoxDecoration(
                                  color: state.lastResult!.score >= 80 ? AppColors.primary.withOpacity(0.1) : AppColors.warning.withOpacity(0.1),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(color: state.lastResult!.score >= 80 ? AppColors.primary : AppColors.warning),
                                ),
                                child: Column(
                                  children: [
                                    Text(
                                      "Điểm AI chấm: ${state.lastResult!.score}/100",
                                      style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: state.lastResult!.score >= 80 ? AppColors.primary : AppColors.warning),
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      state.lastResult!.comment,
                                      style: const TextStyle(fontSize: 16, color: AppColors.textPrimary),
                                      textAlign: TextAlign.center,
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 24),
                              const Divider(),
                              const SizedBox(height: 24),
                            ],
                            Text(
                              state.currentSentence?.hanzi ?? "",
                              style: const TextStyle(fontSize: 48, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 16),
                            Text(
                              state.currentSentence?.pinyinHint ?? "",
                              style: const TextStyle(fontSize: 24, color: AppColors.textSecondary),
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 16),
                            Text(
                              state.currentSentence?.vietnamese ?? "",
                              style: const TextStyle(fontSize: 20, color: AppColors.textPrimary),
                              textAlign: TextAlign.center,
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ),
            // Bottom Navigation
            Padding(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (!state.isAnswerVisible) ...[
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: state.isLoading ? null : () {
                          FocusScope.of(context).unfocus();
                          notifier.submitAnswer(_answerController.text);
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        child: state.isLoading
                            ? const SizedBox(height: 24, width: 24, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 3))
                            : const Text("Kiểm tra / Xem đáp án", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white)),
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: state.currentIndex > 0 ? () => notifier.previousSentence() : null,
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                          child: const Text("Câu trước", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: ElevatedButton(
                          onPressed: () => notifier.nextSentence(),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                          child: Text(
                            state.currentIndex == total - 1 ? "Hoàn thành" : "Câu tiếp",
                            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSpeedButton({required String title, required double rate, required double currentRate, required VoidCallback onTap}) {
    final isSelected = rate == currentRate;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.secondary : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.secondary),
        ),
        child: Text(
          title,
          style: TextStyle(
            color: isSelected ? Colors.white : AppColors.secondary,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }

  Widget _buildCompletedPhase(BuildContext context, ListeningNotifier notifier) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.headphones_rounded, size: 100, color: AppColors.primary),
              const SizedBox(height: 24),
              const Text(
                "Tuyệt vời!",
                style: TextStyle(fontSize: 32, fontWeight: FontWeight.bold, color: AppColors.primary),
              ),
              const SizedBox(height: 16),
              const Text(
                "Bạn đã hoàn thành bài luyện nghe.",
                style: TextStyle(fontSize: 18, color: AppColors.textPrimary),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 48),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () => notifier.resetProgressAndShuffle(),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: const Text("Nghe lại (Đảo câu)", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white)),
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  onPressed: () => Navigator.of(context).pop(),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: const Text("Về trang bài học", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.textPrimary)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
