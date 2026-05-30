class Vocabulary {
  final String id;
  final String hanzi;
  final String pinyin;
  final String vietnameseDisplay;
  final List<String> acceptedKeywords;

  Vocabulary({
    required this.id,
    required this.hanzi,
    required this.pinyin,
    required this.vietnameseDisplay,
    required this.acceptedKeywords,
  });

  factory Vocabulary.fromJson(Map<String, dynamic> json) {
    return Vocabulary(
      id: (json['id'] ?? '').toString(),
      hanzi: (json['hanzi'] ?? '').toString(),
      pinyin: (json['pinyin'] ?? '').toString(),
      vietnameseDisplay: (json['vietnamese_display'] ?? '').toString(),
      acceptedKeywords: (json['accepted_keywords'] as List?)
              ?.map((e) => e.toString())
              .toList() ??
          [],
    );
  }
}
