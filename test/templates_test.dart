import 'package:flutter_test/flutter_test.dart';
import 'package:psico_doc/controllers/templates_controller.dart';
import 'package:psico_doc/data/default_templates.dart';
import 'package:psico_doc/models/report_template.dart';
import 'package:psico_doc/nlp/preprocessing/document_segmenter.dart';
import 'package:psico_doc/services/template_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  const custom = ReportTemplate(
    id: 'custom',
    name: 'Relatório escolar',
    content: 'Identificação\nNome:\n',
  );

  test('starts with the default templates', () async {
    final controller = TemplatesController(TemplateStorage());
    await controller.load();

    expect(controller.templates.map((t) => t.id), [
      for (final template in defaultTemplates) template.id,
    ]);
  });

  test('saves, edits and removes templates across app restarts', () async {
    final controller = TemplatesController(TemplateStorage());
    await controller.load();

    await controller.save(custom);
    await controller.save(custom.copyWith(name: 'Relatório escolar (v2)'));
    await controller.remove(defaultTemplates.first);

    final reloaded = TemplatesController(TemplateStorage());
    await reloaded.load();
    expect(reloaded.templates.map((t) => t.name), [
      for (final template in defaultTemplates.skip(1)) template.name,
      'Relatório escolar (v2)',
    ]);
  });

  test('restoring defaults keeps the custom templates', () async {
    final controller = TemplatesController(TemplateStorage());
    await controller.load();
    for (final template in defaultTemplates) {
      await controller.remove(template);
    }
    await controller.save(custom);

    await controller.restoreDefaults();

    expect(controller.templates, hasLength(defaultTemplates.length + 1));
    expect(controller.templates.last.id, 'custom');
  });

  test('fill replaces the date token', () {
    const template = ReportTemplate(
      id: 'x',
      name: 'x',
      content: 'Sessão de {data}',
    );

    expect(template.fill(today: '09/10/2026'), 'Sessão de 09/10/2026');
  });

  test('field default values survive serialization and resolve tokens', () {
    const field = ReportTemplateField(
      id: 'f',
      label: 'Data',
      type: ReportFieldType.date,
      defaultValue: '{data}',
    );
    final restored = ReportTemplateField.fromJson(field.toJson());

    expect(restored.defaultValue, '{data}');
    expect(restored.defaultText(today: '09/10/2026'), '09/10/2026');
    expect(
      ReportTemplateField.fromJson(const {
        'id': 'old',
        'label': 'Antigo',
        'type': 'text',
      }).defaultValue,
      isEmpty,
    );
  });

  test('multi-choice defaults keep only existing options', () {
    const field = ReportTemplateField(
      id: 'f',
      label: 'Queixas',
      type: ReportFieldType.multiChoice,
      options: ['Ansiedade', 'Insônia', 'Humor'],
      defaultValue: 'Insônia, Inexistente,Ansiedade',
    );

    expect(field.defaultOptions, ['Insônia', 'Ansiedade']);
  });

  test('default template headings become sections once filled in', () {
    const segmenter = DocumentSegmenter();
    for (final template in defaultTemplates) {
      final lines = template.fill(today: '09/10/2026').split('\n');
      final filledIn = lines.map((line) => '$line\nTexto de exemplo.');

      final titles = segmenter
          .splitSections(filledIn.join('\n'))
          .map((section) => section.title);
      expect(titles, isNot(contains('Cabeçalho')), reason: template.name);
      expect(titles.length, greaterThan(1), reason: template.name);
    }
  });
}
