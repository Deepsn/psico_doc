class ReportDocumentField {
  const ReportDocumentField({required this.label, required this.value});

  final String label;
  final String value;
}

class ReportDocumentSection {
  const ReportDocumentSection({
    this.title,
    this.fields = const [],
    this.paragraphs = const [],
    this.items = const [],
  });

  final String? title;
  final List<ReportDocumentField> fields;
  final List<String> paragraphs;
  final List<String> items;

  bool get isEmpty => fields.isEmpty && paragraphs.isEmpty && items.isEmpty;
}

class ReportDocument {
  const ReportDocument({
    required this.title,
    required this.sections,
    this.footer,
  });

  final String title;
  final List<ReportDocumentSection> sections;
  final String? footer;
}
