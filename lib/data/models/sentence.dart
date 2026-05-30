class Sentence {
  final String id;
  final String vietnamese;
  final String hanzi;
  final String pinyinHint;

  Sentence({
    required this.id,
    required this.vietnamese,
    required this.hanzi,
    required this.pinyinHint,
  });

  factory Sentence.fromJson(Map<String, dynamic> json) {
    return Sentence(
      id: (json['id'] ?? '').toString(),
      vietnamese: (json['vietnamese'] ?? '').toString(),
      hanzi: (json['hanzi'] ?? '').toString(),
      pinyinHint: (json['pinyin_hint'] ?? '').toString(),
    );
  }
}
