class DocumentSection {
  const DocumentSection({required this.title, required this.content});

  final String title;
  final String content;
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
