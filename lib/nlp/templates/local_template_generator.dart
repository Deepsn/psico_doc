import '../../models/report_template.dart';
import 'template_generator.dart';

/// Rule-based fallback: finds the form structure from the document layout.
///
///  * `Rótulo: valor` lines become short text (or date) fields;
///  * headings followed by paragraphs become long text fields;
///  * `( ) A ( ) B` and `[ ] A [ ] B` lines become choice fields.
class LocalTemplateGenerator implements TemplateGenerator {
  const LocalTemplateGenerator();

  static const _maxLabelWords = 6;

  static final _checkbox = RegExp(r'(\(\s*[xX]?\s*\)|\[\s*[xX]?\s*\]|[☐☑☒])');
  static final _labeledLine = RegExp(r'^([^:]{2,60}):\s*(.*)$');
  static final _numbering = RegExp(r'^(\d+(\.\d+)*[.)\-–]?|[IVX]+[.)\-–])\s+');
  static final _blank = RegExp(r'^[\s_.…-]*$');
  static final _dateLabel = RegExp(
    r'\b(data|nascimento)\b',
    caseSensitive: false,
  );
  static final _dateValue = RegExp(r'^\d{1,2}/\d{1,2}/\d{2,4}$');

  @override
  Future<ReportTemplate> generate(String documentText) async {
    final lines = [
      for (final line in documentText.split('\n'))
        if (line.trim().isNotEmpty) line.trim(),
    ];
    final builder = TemplateFieldBuilder();
    String? name;

    // A heading (or an empty "Rótulo:") waits to see what follows: free text
    // makes it a long text field; more labeled lines make it just a title.
    String? pendingLabel;
    var pendingIsLabel = false;

    void flushPending({required bool followedByText}) {
      final label = pendingLabel;
      if (label == null) return;
      if (followedByText) {
        builder.add(label: label, type: ReportFieldType.multiline);
      } else if (pendingIsLabel) {
        builder.add(label: label, type: _shortType(label, ''));
      }
      pendingLabel = null;
    }

    for (final (index, line) in lines.indexed) {
      final choice = _parseChoices(line);
      if (choice != null) {
        final label = choice.label.isNotEmpty ? choice.label : pendingLabel;
        pendingLabel = null;
        if (label != null) {
          builder.add(label: label, type: choice.type, options: choice.options);
        }
        continue;
      }

      if (_isHeading(line)) {
        flushPending(followedByText: false);
        final heading = _cleanHeading(line);
        // The document title names the template instead of becoming a field.
        if (index == 0) {
          name = heading;
        } else {
          pendingLabel = heading;
          pendingIsLabel = false;
        }
        continue;
      }

      final labeled = _labeledLine.firstMatch(line);
      final label = labeled == null ? null : _cleanHeading(labeled[1]!);
      if (label != null && _isLabel(label)) {
        flushPending(followedByText: false);
        final value = labeled![2]!.trim();
        if (_blank.hasMatch(value)) {
          pendingLabel = label;
          pendingIsLabel = true;
        } else {
          builder.add(label: label, type: _shortType(label, value));
        }
        continue;
      }

      flushPending(followedByText: true);
    }
    flushPending(followedByText: false);

    if (builder.isEmpty) {
      throw const FormatException(
        'não foi possível identificar campos no documento',
      );
    }
    return ReportTemplate(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      name: name ?? 'Modelo importado',
      description: 'Criado a partir de um documento importado',
      content: '',
      fields: builder.fields,
    );
  }

  ReportFieldType _shortType(String label, String value) {
    if (_dateLabel.hasMatch(label) || _dateValue.hasMatch(value)) {
      return ReportFieldType.date;
    }
    return value.length > 80 ? ReportFieldType.multiline : ReportFieldType.text;
  }

  bool _isLabel(String label) {
    final words = label.split(' ');
    return words.length <= _maxLabelWords && !label.endsWith('.');
  }

  /// Short lines in capitals ("IDENTIFICAÇÃO") or numbered ("2. Demanda").
  bool _isHeading(String line) {
    if (line.contains(':') || line.endsWith('.')) return false;
    final words = _cleanHeading(line).split(' ');
    if (words.length > 8 || !RegExp(r'\p{L}', unicode: true).hasMatch(line)) {
      return false;
    }
    final isUpperCase = line == line.toUpperCase();
    return isUpperCase || (_numbering.hasMatch(line) && words.length <= 6);
  }

  /// "2. IDENTIFICAÇÃO DO PACIENTE:" → "Identificação do paciente".
  String _cleanHeading(String text) {
    final clean = text
        .replaceFirst(_numbering, '')
        .replaceAll(RegExp(r'[:\s]+$'), '')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    if (clean.isEmpty || clean != clean.toUpperCase()) return clean;
    final lower = clean.toLowerCase();
    return lower[0].toUpperCase() + lower.substring(1);
  }

  _Choice? _parseChoices(String line) {
    final marks = _checkbox.allMatches(line).toList();
    if (marks.length < 2) return null;

    final options = <String>[
      for (var i = 0; i < marks.length; i++)
        line
            .substring(
              marks[i].end,
              i + 1 < marks.length ? marks[i + 1].start : line.length,
            )
            .trim(),
    ];
    final label = _cleanHeading(line.substring(0, marks.first.start));
    final isRadio = marks.first[0]!.startsWith('(');
    return _Choice(
      label: label,
      options: options,
      type: isRadio
          ? ReportFieldType.singleChoice
          : ReportFieldType.multiChoice,
    );
  }
}

class _Choice {
  const _Choice({
    required this.label,
    required this.options,
    required this.type,
  });

  final String label;
  final List<String> options;
  final ReportFieldType type;
}
