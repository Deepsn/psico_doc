import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:psico_sintese/app.dart';
import 'package:psico_sintese/controllers/auth_controller.dart';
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
    authController: AuthController.signedIn(
      permissions: {
        AppPermissions.dashboard,
        AppPermissions.reports,
        AppPermissions.templates,
        AppPermissions.settings,
      },
    ),
    settingsController: settings,
    gemmaModelController: GemmaModelController(
      OnDeviceGemma(),
      settings: settings,
    ),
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
    expect(find.text('IA desativada'), findsOneWidget);
  });

  testWidgets('analyzes a sample report and shows the result', (tester) async {
    await tester.pumpWidget(buildApp());

    await tester.tap(find.byTooltip('Novo laudo'));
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

    expect(find.text('Resumo'), findsWidgets);
    expect(find.text('Idade: 34 anos'), findsOneWidget);
    expect(find.text('6 sessões'), findsOneWidget);
    expect(find.text('Período: 02/2024 a 03/2024'), findsOneWidget);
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

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Laudos analisados'), findsWidgets);
    expect(find.byIcon(Icons.description_outlined), findsWidgets);
  });

  testWidgets('shows the result next to the report list on wide windows', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1600, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(buildApp());

    await tester.tap(find.byTooltip('Novo laudo'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Carregar laudo de exemplo'));
    await tester.pumpAndSettle();
    await tester.tap(find.text(sampleReports.first.title).last);
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Analisar laudo'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Analisar laudo'));
    await tester.pumpAndSettle();

    expect(find.byType(NavigationRail), findsOneWidget);
    expect(find.text('Copiar resultado'), findsOneWidget);
    expect(
      find.widgetWithText(ListTile, sampleReports.first.title),
      findsOneWidget,
    );
    expect(find.text('Idade: 34 anos'), findsOneWidget);
    expect(find.text('6 sessões'), findsOneWidget);
    expect(find.text('Período: 02/2024 a 03/2024'), findsOneWidget);

    await tester.tap(find.text('Excluir'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Excluir'));
    await tester.pumpAndSettle();
    expect(find.text('Nenhum laudo analisado ainda.'), findsOneWidget);
  });

  testWidgets('starts a laudo from a template', (tester) async {
    await tester.pumpWidget(buildApp());
    await tester.tap(find.byTooltip('Novo laudo'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Usar modelo de laudo'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Evolução de sessão'));
    await tester.pumpAndSettle();

    expect(find.text('Intervenções realizadas'), findsOneWidget);
    expect(find.text('Data da sessão'), findsOneWidget);
    expect(find.byType(TextField), findsWidgets);
  });
}
