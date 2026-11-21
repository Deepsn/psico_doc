import 'package:flutter/foundation.dart';

import '../data/default_templates.dart';
import '../models/report_template.dart';
import '../services/template_storage.dart';

class TemplatesController extends ChangeNotifier {
  TemplatesController(this._storage);

  final TemplateStorage _storage;

  List<ReportTemplate> _templates = [];

  List<ReportTemplate> get templates => List.unmodifiable(_templates);

  Future<void> load() async {
    _templates = await _storage.load();
    notifyListeners();
  }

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
