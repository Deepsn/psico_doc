import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:psico_doc/app.dart';
import 'package:psico_doc/controllers/auth_controller.dart';
import 'package:psico_doc/controllers/gemma_model_controller.dart';
import 'package:psico_doc/controllers/settings_controller.dart';
import 'package:psico_doc/controllers/templates_controller.dart';
import 'package:psico_doc/models/analyzed_report.dart';
import 'package:psico_doc/models/app_settings.dart';
import 'package:psico_doc/models/report_share.dart';
import 'package:psico_doc/services/on_device_gemma.dart';
import 'package:psico_doc/services/patient_cloud_storage.dart';
import 'package:psico_doc/services/report_share_service.dart';
import 'package:psico_doc/services/settings_storage.dart';
import 'package:psico_doc/services/template_storage.dart';
import 'package:psico_doc/ui/screens/report_details/summary_tab.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fixtures/fake_patient_cloud.dart';
import 'fixtures/sample_reports.dart';

void main() {
  late SettingsController settings;
  late TemplatesController templates;

  // Tests cannot load a 2.6 GB model, so only local analysis is used and the
  // Gemma controller is never initialized.
  Widget buildApp({
    ReportShareService? shareService,
    PatientCloudStorage? patientCloud,
  }) => PsicoDocApp(
    authController: AuthController.signedIn(
      userId: 'test-user',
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
    reportShareService: shareService,
    patientCloudStorage: patientCloud,
  );

  Future<void> fillReport(
    WidgetTester tester,
    SampleReport sample, {
    String? patient,
  }) async {
    await tester.enterText(
      find.widgetWithText(TextField, 'Título'),
      sample.title,
    );
    if (patient != null) {
      await tester.enterText(
        find.widgetWithText(TextField, 'Paciente'),
        patient,
      );
    }
    await tester.enterText(
      find.widgetWithText(TextField, 'Texto do laudo ou prontuário'),
      sample.text.trim(),
    );
    await tester.pumpAndSettle();
  }

  Future<void> tapAnalyze(WidgetTester tester) async {
    final analyzeButton = find.text('Analisar laudo');
    await tester.scrollUntilVisible(
      analyzeButton,
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(analyzeButton);
    await tester.pumpAndSettle();
    await tester.tap(analyzeButton);
    await tester.pumpAndSettle();
  }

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
    expect(find.byTooltip('Carregar laudo de exemplo'), findsNothing);

    await fillReport(tester, sampleReports.first);

    await tapAnalyze(tester);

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
    await fillReport(tester, sampleReports.first);
    await tapAnalyze(tester);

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

  testWidgets('scopes the dashboard by the selected patient', (tester) async {
    tester.view.physicalSize = const Size(800, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(buildApp());

    Future<void> analyzeFor(String patient, SampleReport sample) async {
      await tester.tap(find.byTooltip('Novo laudo'));
      await tester.pumpAndSettle();
      await fillReport(tester, sample, patient: patient);
      await tapAnalyze(tester);
      await tester.pageBack();
      await tester.pumpAndSettle();
    }

    await analyzeFor('Paciente A', sampleReports.first);
    await analyzeFor('Paciente B', sampleReports.last);

    expect(find.text('Todos (2)'), findsOneWidget);
    expect(find.text('Paciente A (1)'), findsOneWidget);
    expect(find.text('Paciente B (1)'), findsOneWidget);

    await tester.tap(find.text('Paciente A (1)'));
    await tester.pumpAndSettle();

    expect(
      find.textContaining('Paciente A · 1 laudo analisado'),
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

  testWidgets('registers a patient and schedules a session', (tester) async {
    await tester.pumpWidget(buildApp());
    await tester.tap(find.text('Pacientes'));
    await tester.pumpAndSettle();
    expect(find.text('Nenhum paciente cadastrado'), findsOneWidget);

    await tester.tap(find.text('Cadastrar paciente'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Identificação'),
      'P. 012',
    );
    await tester.tap(find.text('Cadastrar'));
    await tester.pumpAndSettle();

    expect(find.widgetWithText(AppBar, 'P. 012'), findsOneWidget);
    expect(find.text('Nenhuma sessão agendada.'), findsOneWidget);

    await tester.tap(find.widgetWithText(FilledButton, 'Agendar sessão'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(TextFormField, 'P. 012'), findsOneWidget);
    await tester.tap(find.text('Salvar'));
    await tester.pumpAndSettle();

    expect(find.text('Agendada'), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.widgetWithText(ListTile, 'P. 012'), findsOneWidget);
    expect(find.textContaining('0 laudos'), findsOneWidget);
  });

  testWidgets('schedules from the agenda and updates the status', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(buildApp());
    await tester.tap(find.text('Agenda'));
    await tester.pumpAndSettle();
    expect(find.text('Nenhuma sessão neste dia.'), findsOneWidget);

    await tester.tap(find.byTooltip('Agendar sessão'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Salvar'));
    await tester.pumpAndSettle();
    expect(find.text('Informe o paciente.'), findsOneWidget);

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Paciente'),
      'A. B.',
    );
    await tester.tap(find.text('Salvar'));
    await tester.pumpAndSettle();

    expect(find.widgetWithText(ListTile, 'A. B.'), findsWidgets);
    expect(find.text('1 sessão'), findsOneWidget);

    await tester.tap(find.text('Agendada').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Realizada').last);
    await tester.pumpAndSettle();
    expect(find.text('Realizada'), findsOneWidget);

    await tester.tap(find.text('Pacientes'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(ListTile, 'A. B.'), findsOneWidget);
  });

  testWidgets('shares a report by link and revokes it', (tester) async {
    tester.view.physicalSize = const Size(1600, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    String? clipboard;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          clipboard = (call.arguments as Map)['text'] as String?;
        }
        return null;
      },
    );
    final shareService = _FakeReportShareService();
    await tester.pumpWidget(buildApp(shareService: shareService));

    await tester.tap(find.byTooltip('Novo laudo').first);
    await tester.pumpAndSettle();
    await fillReport(tester, sampleReports.first);
    await tapAnalyze(tester);

    await tester.tap(find.text('Compartilhar'));
    await tester.pumpAndSettle();
    expect(find.text('Nenhum link gerado para este laudo.'), findsOneWidget);

    await tester.tap(find.text('Gerar link'));
    await tester.pumpAndSettle();
    expect(
      find.text('Link copiado para a área de transferência'),
      findsOneWidget,
    );
    expect(clipboard, 'https://example.com/laudo/token-1');
    expect(shareService.contents.single['summary'], isNotEmpty);

    await tester.tap(find.byTooltip('Revogar link'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Revogar'));
    await tester.pumpAndSettle();
    expect(find.text('Nenhum link gerado para este laudo.'), findsOneWidget);
    expect(shareService.shares, isEmpty);

    await tester.tap(find.text('Gerar link'));
    await tester.pumpAndSettle();
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();
    expect(shareService.shares, hasLength(1));

    await tester.tap(find.text('Excluir'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Excluir'));
    await tester.pumpAndSettle();
    expect(shareService.shares, isEmpty);
  });

  for (final size in const [Size(800, 480), Size(1500, 420)]) {
    testWidgets('fits every destination in the rail at $size', (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(buildApp());

      await tester.scrollUntilVisible(
        find.text('Configurações'),
        100,
        scrollable: find
            .descendant(
              of: find.byType(SingleChildScrollView),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await tester.tap(find.text('Configurações'));
      await tester.pumpAndSettle();
      expect(find.widgetWithText(AppBar, 'Configurações'), findsOneWidget);
    });
  }

  testWidgets('turns on patient sync from the settings', (tester) async {
    tester.view.physicalSize = const Size(800, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final cloud = FakePatientCloud();
    await tester.pumpWidget(buildApp(patientCloud: cloud));

    await tester.tap(find.text('Pacientes'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Sincronizar pacientes e agenda'), findsNothing);
    await tester.tap(find.text('Cadastrar paciente'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Identificação'),
      'P. 012',
    );
    await tester.tap(find.text('Cadastrar'));
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(cloud.patients, isEmpty);

    await tester.tap(find.text('Configurações'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sincronizar com a nuvem'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Sincronizar'));
    await tester.pumpAndSettle();

    expect(cloud.patients.keys, ['P. 012']);
    expect(find.textContaining('Sincronizado em'), findsOneWidget);

    await tester.tap(find.text('Pacientes'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Sincronizar pacientes e agenda'), findsOneWidget);
  });

  testWidgets('moves extra destinations under Mais on phones', (tester) async {
    tester.view.physicalSize = const Size(390, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(buildApp());

    final bar = find.byType(NavigationBar);
    for (final label in ['Painel', 'Pacientes', 'Agenda', 'Laudos', 'Mais']) {
      expect(find.descendant(of: bar, matching: find.text(label)), findsOne);
    }
    expect(
      find.descendant(of: bar, matching: find.text('Modelos')),
      findsNothing,
    );

    await tester.tap(find.text('Mais'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Configurações'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(AppBar, 'Configurações'), findsOneWidget);
  });
}

class _FakeReportShareService implements ReportShareService {
  final shares = <ReportShare>[];
  final contents = <Map<String, dynamic>>[];
  var _createdCount = 0;

  @override
  Uri linkFor(ReportShare share) =>
      Uri.parse('https://example.com/laudo/${share.token}');

  @override
  Future<List<ReportShare>> fetchAll() async => [...shares];

  @override
  Future<ReportShare> create(
    AnalyzedReport report,
    ShareValidity validity,
  ) async {
    final now = DateTime.now();
    final share = ReportShare(
      token: 'token-${++_createdCount}',
      reportId: report.id,
      title: report.title,
      createdAt: now,
      expiresAt: now.add(validity.duration),
    );
    shares.insert(0, share);
    contents.add(sharedReportContent(report));
    return share;
  }

  @override
  Future<void> revoke(ReportShare share) async =>
      shares.removeWhere((saved) => saved.token == share.token);

  @override
  Future<void> revokeAllFor(AnalyzedReport report) async =>
      shares.removeWhere((share) => share.reportId == report.id);
}
