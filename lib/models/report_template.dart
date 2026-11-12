enum ReportFieldType {
  text,
  multiline,
  dropdown,
  singleChoice,
  multiChoice,
  date,
}

class ReportTemplateField {
  const ReportTemplateField({
    required this.id,
    required this.label,
    required this.type,
    this.options = const [],
    this.required = false,
  });

  factory ReportTemplateField.fromJson(Map<String, dynamic> json) {
    return ReportTemplateField(
      id: json['id'] as String,
      label: json['label'] as String,
      type: ReportFieldType.values.firstWhere(
        (type) => type.name == json['type'],
        orElse: () => ReportFieldType.text,
      ),
      options: [
        for (final option in (json['options'] as List? ?? const []))
          option as String,
      ],
      required: json['required'] as bool? ?? false,
    );
  }

  final String id;
  final String label;
  final ReportFieldType type;
  final List<String> options;
  final bool required;

  ReportTemplateField copyWith({
    String? id,
    String? label,
    ReportFieldType? type,
    List<String>? options,
    bool? required,
  }) {
    return ReportTemplateField(
      id: id ?? this.id,
      label: label ?? this.label,
      type: type ?? this.type,
      options: options ?? this.options,
      required: required ?? this.required,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'label': label,
    'type': type.name,
    'options': options,
    'required': required,
  };
}

/// A report structure saved by the psychologist, used to start a new laudo.
class ReportTemplate {
  const ReportTemplate({
    required this.id,
    required this.name,
    required this.content,
    this.description = '',
    this.fields = const [],
  });

  factory ReportTemplate.fromJson(Map<String, dynamic> json) {
    return ReportTemplate(
      id: json['id'] as String,
      name: json['name'] as String,
      description: json['description'] as String? ?? '',
      content: json['content'] as String,
      fields: [
        for (final item in (json['fields'] as List? ?? const []))
          ReportTemplateField.fromJson(item as Map<String, dynamic>),
      ],
    );
  }

  /// Replaced by today's date when the template is used.
  static const todayToken = '{data}';

  final String id;
  final String name;
  final String description;

  /// The text that fills the editor: headings, labeled fields, etc.
  final String content;
  final List<ReportTemplateField> fields;

  /// The content ready to edit, with [todayToken] replaced by [today].
  String fill({required String today}) => content.replaceAll(todayToken, today);

  bool get isForm => fields.isNotEmpty;

  ReportTemplate copyWith({
    String? name,
    String? description,
    String? content,
    List<ReportTemplateField>? fields,
  }) {
    return ReportTemplate(
      id: id,
      name: name ?? this.name,
      description: description ?? this.description,
      content: content ?? this.content,
      fields: fields ?? this.fields,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'description': description,
    'content': content,
    'fields': [for (final field in fields) field.toJson()],
  };
}
