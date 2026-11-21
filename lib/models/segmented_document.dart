class DocumentSection {
  const DocumentSection({required this.title, required this.content});

  factory DocumentSection.fromJson(Map<String, dynamic> json) {
    return DocumentSection(
      title: json['title'] as String,
      content: json['content'] as String,
    );
  }

  final String title;
  final String content;

  Map<String, dynamic> toJson() => {'title': title, 'content': content};
}

class SegmentedDocument {
  const SegmentedDocument({
    required this.text,
    required this.sections,
    required this.sentences,
  });

  final String text;
  final List<DocumentSection> sections;
  final List<String> sentences;
}
