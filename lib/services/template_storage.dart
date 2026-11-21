import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../data/default_templates.dart';
import '../models/report_template.dart';

class TemplateStorage {
  static const _templatesKey = 'reportTemplates';

  Future<List<ReportTemplate>> load() async {
    final preferences = await SharedPreferences.getInstance();
    final json = preferences.getString(_templatesKey);
    if (json == null) return [...defaultTemplates];

    return [
      for (final item in jsonDecode(json) as List)
        ReportTemplate.fromJson(item as Map<String, dynamic>),
    ];
  }

  Future<void> save(List<ReportTemplate> templates) async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(
      _templatesKey,
      jsonEncode([for (final template in templates) template.toJson()]),
    );
  }
}
