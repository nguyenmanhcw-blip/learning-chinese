import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_tts/flutter_tts.dart';
import '../../providers/flashcard_provider.dart';
import '../../../core/constants/colors.dart';
import '../../../data/models/vocabulary.dart';

class FlashcardScreen extends ConsumerStatefulWidget {
  final String lessonId;
  const FlashcardScreen({Key? key, required this.lessonId}) : super(key: key);

  @override
  ConsumerState<FlashcardScreen> createState() => _FlashcardScreenState();
}

class _FlashcardScreenState extends ConsumerState<FlashcardScreen> {
  final TextEditingController _inputController = TextEditingController();
  late PageController _pageController;
  bool _showTestPinyin = false;

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
  }

  @override
  void dispose() {
    _inputController.dispose();
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(flashcardProvider(widget.lessonId));
    final notifier = ref.read(flashcardProvider(widget.lessonId).notifier);

    // Sync PageController index with provider's currentIndex
    if (state.phase == FlashcardPhase.learning && _pageController.hasClients) {
      final pageIndex = _pageController.page?.round() ?? 0;
      if (pageIndex != state.currentIndex) {
        _pageController.animateToPage(
          state.currentIndex,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeInOut,
        );
      }
    }

    if (state.vocabularies.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: const Text('Học từ mới')),
        body: const Center(child: Text("Không có từ mới nào.")),
      );
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(state.phase == FlashcardPhase.learning ? 'Học từ mới' : 'Kiểm tra trí nhớ'),
        centerTitle: true,
        backgroundColor: AppColors.background,
        elevation: 0,
        iconTheme: const IconThemeData(color: AppColors.textPrimary),
      ),
      body: SafeArea(
        child: Column(
          children: [
            _buildProgressBar(state),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(24.0),
                child: _buildBody(state, notifier),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProgressBar(FlashcardState state) {
    if (state.phase == FlashcardPhase.completed) return const SizedBox();

    final int total = state.phase == FlashcardPhase.learning 
        ? state.vocabularies.length 
        : state.testingQueue.length;
    final int current = state.currentIndex;
    final double value = total > 0 ? (current / total) : 0.0;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 12.0),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                state.phase == FlashcardPhase.learning ? "Tiến độ học" : "Đang làm test",
                style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: AppColors.textSecondary),
              ),
              Text(
                "${current + 1} / $total từ",
                style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: AppColors.primary),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: value,
              minHeight: 10,
              backgroundColor: Colors.grey.shade200,
              valueColor: const AlwaysStoppedAnimation<Color>(AppColors.primary),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBody(FlashcardState state, FlashcardNotifier notifier) {
    if (state.phase == FlashcardPhase.completed) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.check_circle_outline, color: AppColors.primary, size: 100),
            const SizedBox(height: 16),
            const Text(
              "Hoàn thành xuất sắc!",
              style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
            ),
            const SizedBox(height: 8),
            const Text(
              "Bạn đã học thuộc và kiểm tra xong bộ từ mới này.",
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
      );
    }

    if (state.phase == FlashcardPhase.learning) {
      final isLastCard = state.currentIndex == state.vocabularies.length - 1;

      return Column(
        children: [
          Expanded(
            child: PageView.builder(
              controller: _pageController,
              itemCount: state.vocabularies.length,
              onPageChanged: (index) {
                notifier.setIndex(index);
              },
              itemBuilder: (context, index) {
                final vocab = state.vocabularies[index];
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8.0),
                    child: FlipCardWidget(
                      vocab: vocab,
                      isKnown: state.knownVocabs.any((v) => v.id == vocab.id),
                      onToggleKnown: () => notifier.toggleKnown(vocab),
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 32),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _buildControlButton(
                "Chưa thuộc",
                AppColors.error.withValues(alpha: 0.1),
                AppColors.error,
                () {
                  notifier.markAsUnknown();
                },
              ),
              _buildControlButton(
                "Đã thuộc ✓",
                AppColors.primary.withValues(alpha: 0.1),
                AppColors.primary,
                () {
                  notifier.markAsKnown();
                },
              ),
            ],
          ),
          const SizedBox(height: 24),
          if (isLastCard)
            Padding(
              padding: const EdgeInsets.only(top: 8.0),
              child: ElevatedButton.icon(
                onPressed: () => notifier.startTesting(),
                icon: const Icon(Icons.rocket_launch, color: Colors.white),
                label: const Text(
                  "Bắt đầu kiểm tra trí nhớ",
                  style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.secondary,
                  minimumSize: const Size(double.infinity, 56),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  elevation: 2,
                ),
              ),
            ),
        ],
      );
    } else {
      // Testing phase
      if (state.testingQueue.isEmpty) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          notifier.checkAnswer(""); // Force complete if queue is empty
        });
        return const SizedBox();
      }
      final currentVocab = state.testingQueue[state.currentIndex];
      return SingleChildScrollView(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: Colors.grey.shade200, width: 2),
              ),
              child: Column(
                children: [
                  Text(
                    currentVocab.hanzi,
                    style: const TextStyle(fontSize: 72, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                  ),
                  const SizedBox(height: 12),
                  IconButton(
                    icon: Icon(
                      _showTestPinyin ? Icons.lightbulb : Icons.lightbulb_outline,
                      color: _showTestPinyin ? Colors.orange : Colors.grey,
                      size: 28,
                    ),
                    onPressed: () {
                      setState(() {
                        _showTestPinyin = !_showTestPinyin;
                      });
                    },
                  ),
                  if (_showTestPinyin)
                    Text(
                      currentVocab.pinyin,
                      style: const TextStyle(fontSize: 26, color: AppColors.secondary, fontWeight: FontWeight.bold),
                    )
                  else
                    const SizedBox(height: 30),
                ],
              ),
            ),
            const SizedBox(height: 40),
            TextField(
              controller: _inputController,
              style: const TextStyle(fontSize: 20),
              decoration: InputDecoration(
                hintText: "Nhập nghĩa tiếng Việt của từ trên...",
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide(color: Colors.grey.shade300, width: 1.5)),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: const BorderSide(color: AppColors.primary, width: 2),
                ),
              ),
              onSubmitted: (value) {
                _handleTestSubmit(value, notifier);
              },
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: () {
                _handleTestSubmit(_inputController.text, notifier);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.secondary,
                minimumSize: const Size(double.infinity, 56),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              ),
              child: const Text("Kiểm tra đáp án", style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
            )
          ],
        ),
      );
    }
  }

  void _handleTestSubmit(String value, FlashcardNotifier notifier) {
    if (value.trim().isEmpty) return;
    bool correct = notifier.checkAnswer(value);
    _inputController.clear();
    setState(() {
      _showTestPinyin = false;
    });
    
    if (correct) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Chính xác! Cố lên nào! 🎉'),
          backgroundColor: AppColors.primary,
          duration: Duration(milliseconds: 1000),
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Chưa đúng rồi, câu hỏi sẽ được lặp lại sau! 🤔'),
          backgroundColor: AppColors.error,
          duration: Duration(milliseconds: 1000),
        ),
      );
    }
  }

  Widget _buildControlButton(String text, Color bgColor, Color textColor, VoidCallback onPressed) {
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8.0),
        child: OutlinedButton(
          onPressed: onPressed,
          style: OutlinedButton.styleFrom(
            backgroundColor: bgColor,
            side: BorderSide(color: textColor, width: 2),
            padding: const EdgeInsets.symmetric(vertical: 18),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          ),
          child: Text(
            text,
            style: TextStyle(color: textColor, fontSize: 18, fontWeight: FontWeight.bold),
          ),
        ),
      ),
    );
  }
}

class FlipCardWidget extends StatefulWidget {
  final Vocabulary vocab;
  final bool isKnown;
  final VoidCallback onToggleKnown;

  const FlipCardWidget({
    Key? key,
    required this.vocab,
    required this.isKnown,
    required this.onToggleKnown,
  }) : super(key: key);

  @override
  State<FlipCardWidget> createState() => _FlipCardWidgetState();
}

class _FlipCardWidgetState extends State<FlipCardWidget> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;
  bool isFront = true;
  final FlutterTts flutterTts = FlutterTts();

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: const Duration(milliseconds: 400));
    _animation = Tween<double>(begin: 0, end: 1).animate(_controller);
    _initTts();
  }
  
  Future<void> _initTts() async {
    await flutterTts.setLanguage("zh-CN");
  }

  Future<void> _speak() async {
    await flutterTts.speak(widget.vocab.hanzi);
  }

  @override
  void didUpdateWidget(covariant FlipCardWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.vocab.id != widget.vocab.id) {
      if (!isFront) {
        _controller.reverse();
        isFront = true;
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    flutterTts.stop();
    super.dispose();
  }

  void _toggleCard() {
    if (isFront) {
      _controller.forward();
    } else {
      _controller.reverse();
    }
    isFront = !isFront;
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: _toggleCard,
      child: AnimatedBuilder(
        animation: _animation,
        builder: (context, child) {
          final transform = Matrix4.identity()
            ..setEntry(3, 2, 0.001)
            ..rotateY(_animation.value * pi);
          
          bool showFront = _animation.value < 0.5;
          return Transform(
            transform: transform,
            alignment: Alignment.center,
            child: Container(
              width: double.infinity,
              constraints: const BoxConstraints(maxWidth: 400, maxHeight: 420),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(
                  color: widget.isKnown ? AppColors.primary : Colors.grey.shade300,
                  width: widget.isKnown ? 3 : 2,
                ),
                boxShadow: [
                  BoxShadow(
                    color: widget.isKnown ? AppColors.primary.withOpacity(0.1) : Colors.grey.shade200,
                    offset: const Offset(0, 8),
                    blurRadius: 12,
                  )
                ],
              ),
              child: Stack(
                children: [
                  Positioned(
                    top: 16,
                    right: 16,
                    child: IconButton(
                      icon: Icon(
                        widget.isKnown ? Icons.check_circle : Icons.radio_button_unchecked,
                        color: widget.isKnown ? AppColors.primary : Colors.grey.shade400,
                        size: 32,
                      ),
                      onPressed: widget.onToggleKnown,
                    ),
                  ),
                  Transform(
                    alignment: Alignment.center,
                    transform: Matrix4.identity()..rotateY(showFront ? 0 : pi),
                    child: Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24.0),
                        child: showFront ? _buildFront() : _buildBack(),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildFront() {
    return Text(
      widget.vocab.hanzi,
      textAlign: TextAlign.center,
      style: const TextStyle(fontSize: 84, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
    );
  }

  Widget _buildBack() {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        IconButton(
          icon: const Icon(Icons.volume_up, color: AppColors.primary, size: 28),
          onPressed: _speak,
        ),
        const SizedBox(height: 8),
        Text(
          widget.vocab.pinyin,
          style: const TextStyle(fontSize: 34, color: AppColors.secondary, fontWeight: FontWeight.bold),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 20),
        Text(
          widget.vocab.vietnameseDisplay,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 22, color: AppColors.textPrimary, fontWeight: FontWeight.bold),
        ),
      ],
    );
  }
}
