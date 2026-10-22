/// A report structure saved by the psychologist, used to start a new laudo.
class ReportTemplate {
  const ReportTemplate({
    required this.id,
    required this.name,
    required this.content,
    this.description = '',
  });

  factory ReportTemplate.fromJson(Map<String, dynamic> json) {
    return ReportTemplate(
      id: json['id'] as String,
      name: json['name'] as String,
      description: json['description'] as String? ?? '',
      content: json['content'] as String,
    );
  }

  /// Replaced by today's date when the template is used.
  static const todayToken = '{data}';

  final String id;
  final String name;
  final String description;

  /// The text that fills the editor: headings, labeled fields, etc.
  final String content;

  /// The content ready to edit, with [todayToken] replaced by [today].
  String fill({required String today}) => content.replaceAll(todayToken, today);

  ReportTemplate copyWith({
    String? name,
    String? description,
    String? content,
  }) {
    return ReportTemplate(
      id: id,
      name: name ?? this.name,
      description: description ?? this.description,
      content: content ?? this.content,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'description': description,
    'content': content,
  };
}
