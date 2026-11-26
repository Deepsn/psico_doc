import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:psico_doc/app.dart';
import 'package:psico_doc/controllers/auth_controller.dart';
import 'package:psico_doc/controllers/gemma_model_controller.dart';
import 'package:psico_doc/controllers/settings_controller.dart';
import 'package:psico_doc/controllers/templates_controller.dart';
import 'package:psico_doc/data/sample_reports.dart';
import 'package:psico_doc/models/app_settings.dart';
import 'package:psico_doc/services/on_device_gemma.dart';
import 'package:psico_doc/services/settings_storage.dart';
import 'package:psico_doc/services/template_storage.dart';
import 'package:psico_doc/ui/screens/report_details/summary_tab.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late SettingsController settings;
  late TemplatesController templates;

  // Tests cannot load a 2.6 GB model, so only local analysis is used and the
  // Gemma controller is never initialized.
  Widget buildApp() => PsicoDocApp(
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

  testWidgets('scopes the dashboard by the selected client', (tester) async {
    tester.view.physicalSize = const Size(800, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(buildApp());

    Future<void> analyzeFor(String client, SampleReport sample) async {
      await tester.tap(find.byTooltip('Novo laudo'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Carregar laudo de exemplo'));
      await tester.pumpAndSettle();
      await tester.tap(find.text(sample.title).last);
      await tester.pumpAndSettle();
      await tester.enterText(find.widgetWithText(TextField, 'Cliente'), client);
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('Analisar laudo'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(find.text('Analisar laudo'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Analisar laudo'));
      await tester.pumpAndSettle();
      await tester.pageBack();
      await tester.pumpAndSettle();
    }

    await analyzeFor('Cliente A', sampleReports.first);
    await analyzeFor('Cliente B', sampleReports.last);

    expect(find.text('Todos (2)'), findsOneWidget);
    expect(find.text('Cliente A (1)'), findsOneWidget);
    expect(find.text('Cliente B (1)'), findsOneWidget);

    await tester.tap(find.text('Cliente A (1)'));
    await tester.pumpAndSettle();

    expect(
      find.textContaining('Cliente A · 1 laudo analisado'),
      findsOneWidget,
    );
    expect(
      find.widgetWithText(ListTile, sampleReports.first.title),
      findsOneWidget,
    );
    expect(
      find.widgetWithText(ListTile, sampleReports.last.title),
      findsNothing,
    );

    await tester.tap(find.text('Limpar filtro'));
    await tester.pumpAndSettle();
    expect(find.textContaining('2 laudos analisados'), findsOneWidget);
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
