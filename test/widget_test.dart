import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:psico_sintese/app.dart';
import 'package:psico_sintese/controllers/gemma_model_controller.dart';
import 'package:psico_sintese/controllers/settings_controller.dart';
import 'package:psico_sintese/controllers/templates_controller.dart';
import 'package:psico_sintese/data/sample_reports.dart';
import 'package:psico_sintese/models/app_settings.dart';
import 'package:psico_sintese/services/on_device_gemma.dart';
import 'package:psico_sintese/services/settings_storage.dart';
import 'package:psico_sintese/services/template_storage.dart';
import 'package:psico_sintese/ui/screens/report_details/summary_tab.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late SettingsController settings;
  late TemplatesController templates;

  // Tests cannot load a 2.6 GB model, so only local analysis is used and the
  // Gemma controller is never initialized.
  Widget buildApp() => PsicoSinteseApp(
    settingsController: settings,
    gemmaModelController: GemmaModelController(OnDeviceGemma()),
    templatesController: templates,
  );

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    settings = SettingsController(SettingsStorage());
    await settings.update(const AppSettings(useLanguageModel: false));
    templates = TemplatesController(TemplateStorage());
    await templates.load();
  });

  testWidgets('shows the empty dashboard on start', (tester) async {
    await tester.pumpWidget(buildApp());

    expect(find.text('Nenhum laudo analisado'), findsOneWidget);
    expect(find.text('Gemma desativado'), findsOneWidget);
  });

  testWidgets('analyzes a sample report and shows the result', (tester) async {
    await tester.pumpWidget(buildApp());

    await tester.tap(find.text('Novo laudo'));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Carregar laudo de exemplo'));
    await tester.pumpAndSettle();
    await tester.tap(find.text(sampleReports.first.title).last);
    await tester.pumpAndSettle();

    final analyzeButton = find.text('Analisar laudo');
    await tester.scrollUntilVisible(
      analyzeButton,
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(analyzeButton);
    await tester.pumpAndSettle();

    // Report details: summary tab with the local engine.
    expect(find.text('Resumo'), findsWidgets);
    expect(find.textContaining('Análise local'), findsOneWidget);
    final anxietyChip = find.text('Ansiedade');
    await tester.scrollUntilVisible(
      anxietyChip,
      300,
      scrollable: find
          .descendant(
            of: find.byType(SummaryTab),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    expect(anxietyChip, findsOneWidget);

    // Back on the dashboard, the indicators were updated.
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Laudos analisados'), findsWidgets);
    expect(find.byIcon(Icons.description_outlined), findsWidgets);
  });

  testWidgets('starts a laudo from a template', (tester) async {
    await tester.pumpWidget(buildApp());
    await tester.tap(find.text('Novo laudo'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Usar modelo de laudo'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Evolução de sessão'));
    await tester.pumpAndSettle();

    final editor = tester.widget<TextField>(
      find.widgetWithText(TextField, 'Texto do laudo ou prontuário'),
    );
    expect(editor.controller!.text, contains('Intervenções realizadas:'));
    expect(editor.controller!.text, isNot(contains('{data}')));
    expect(
      find.widgetWithText(TextField, 'Evolução de sessão'),
      findsOneWidget,
    );
  });
}
