import 'package:flutter_test/flutter_test.dart';
import 'package:psico_sintese/controllers/templates_controller.dart';
import 'package:psico_sintese/data/default_templates.dart';
import 'package:psico_sintese/models/report_template.dart';
import 'package:psico_sintese/nlp/preprocessing/document_segmenter.dart';
import 'package:psico_sintese/services/template_storage.dart';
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

  test('default template headings become sections once filled in', () {
    const segmenter = DocumentSegmenter();
    for (final template in defaultTemplates) {
      final lines = template.fill(today: '09/10/2026').split('\n');
      // Write a sentence under every line, as the psychologist would.
      final filledIn = lines.map((line) => '$line\nTexto de exemplo.');

      final titles = segmenter
          .splitSections(filledIn.join('\n'))
          .map((section) => section.title);
      expect(titles, isNot(contains('Cabeçalho')), reason: template.name);
      expect(titles.length, greaterThan(1), reason: template.name);
    }
  });
}
