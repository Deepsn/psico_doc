/// A titled block of a report, e.g. "Identificação" or "Conclusão".
class DocumentSection {
  const DocumentSection({required this.title, required this.content});

  final String title;
  final String content;
}

/// An (already anonymized) report split into sections and sentences.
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
