import '../../models/report_template.dart';

/// Turns an example document (already anonymized) into a reusable form.
abstract interface class TemplateGenerator {
  Future<ReportTemplate> generate(String documentText);
}

/// Builds template fields with unique, readable ids.
class TemplateFieldBuilder {
  final _fields = <ReportTemplateField>[];
  final _labels = <String>{};

  List<ReportTemplateField> get fields => List.unmodifiable(_fields);

  bool get isEmpty => _fields.isEmpty;

  /// Ignores empty and repeated labels. Choice fields without options become
  /// text fields, since there would be nothing to choose from.
  void add({
    required String label,
    required ReportFieldType type,
    List<String> options = const [],
    bool required = false,
  }) {
    final cleanLabel = label.trim().replaceAll(RegExp(r'\s+'), ' ');
    if (cleanLabel.isEmpty || !_labels.add(cleanLabel.toLowerCase())) return;

    final cleanOptions = <String>[];
    for (final option in options) {
      final clean = option.trim();
      if (clean.isNotEmpty && !cleanOptions.contains(clean)) {
        cleanOptions.add(clean);
      }
    }
    final hasOptions =
        type == ReportFieldType.dropdown ||
        type == ReportFieldType.singleChoice ||
        type == ReportFieldType.multiChoice;
    final fieldType = hasOptions && cleanOptions.isEmpty
        ? ReportFieldType.text
        : type;

    _fields.add(
      ReportTemplateField(
        id: '${_slug(cleanLabel)}-${_fields.length + 1}',
        label: cleanLabel,
        type: fieldType,
        options: hasOptions && fieldType == type ? cleanOptions : const [],
        required: required,
      ),
    );
  }

  static const _accents = {
    'á': 'a', 'à': 'a', 'â': 'a', 'ã': 'a', 'ä': 'a', //
    'é': 'e', 'ê': 'e', 'è': 'e', 'í': 'i', 'î': 'i', //
    'ó': 'o', 'ô': 'o', 'õ': 'o', 'ö': 'o', 'ú': 'u', //
    'ü': 'u', 'ç': 'c',
  };

  static String _slug(String label) {
    final ascii = label
        .toLowerCase()
        .split('')
        .map((char) => _accents[char] ?? char)
        .join();
    final slug = ascii
        .replaceAll(RegExp(r'[^a-z0-9]+'), '-')
        .replaceAll(RegExp(r'^-+|-+$'), '');
    return slug.isEmpty ? 'campo' : slug;
  }
}
