import 'package:flutter/foundation.dart';

import '../data/default_templates.dart';
import '../models/report_template.dart';
import '../services/template_storage.dart';

/// The psychologist's laudo templates: list, create, edit and delete.
class TemplatesController extends ChangeNotifier {
  TemplatesController(this._storage);

  final TemplateStorage _storage;

  List<ReportTemplate> _templates = [];

  List<ReportTemplate> get templates => List.unmodifiable(_templates);

  Future<void> load() async {
    _templates = await _storage.load();
    notifyListeners();
  }

  /// Adds [template], or replaces the saved one with the same id.
  Future<void> save(ReportTemplate template) async {
    final index = _templates.indexWhere((saved) => saved.id == template.id);
    if (index == -1) {
      _templates.add(template);
    } else {
      _templates[index] = template;
    }
    await _persist();
  }

  Future<void> remove(ReportTemplate template) async {
    _templates.removeWhere((saved) => saved.id == template.id);
    await _persist();
  }

  /// Brings back the default templates, keeping the psychologist's own.
  Future<void> restoreDefaults() async {
    final customTemplates = _templates.where(
      (template) => !defaultTemplates.any((d) => d.id == template.id),
    );
    _templates = [...defaultTemplates, ...customTemplates];
    await _persist();
  }

  Future<void> _persist() async {
    notifyListeners();
    await _storage.save(_templates);
  }
}
