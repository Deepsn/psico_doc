import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'controllers/auth_controller.dart';
import 'controllers/gemma_model_controller.dart';
import 'controllers/reports_controller.dart';
import 'controllers/settings_controller.dart';
import 'controllers/templates_controller.dart';
import 'services/report_cloud_storage.dart';
import 'ui/screens/auth/auth_gate.dart';
import 'ui/theme/app_theme.dart';

class PsicoSinteseApp extends StatelessWidget {
  const PsicoSinteseApp({
    super.key,
    required this.authController,
    required this.settingsController,
    required this.gemmaModelController,
    required this.templatesController,
    this.reportCloudStorage,
  });

  final AuthController authController;
  final SettingsController settingsController;
  final GemmaModelController gemmaModelController;
  final TemplatesController templatesController;
  final ReportCloudStorage? reportCloudStorage;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: authController),
        ChangeNotifierProvider.value(value: settingsController),
        ChangeNotifierProvider.value(value: gemmaModelController),
        ChangeNotifierProvider.value(value: templatesController),
        ChangeNotifierProvider(
          create: (_) => ReportsController(
            settings: settingsController,
            gemmaModel: gemmaModelController,
            cloud: reportCloudStorage,
          ),
        ),
      ],
      child: MaterialApp(
        title: 'PsicoSíntese',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        darkTheme: AppTheme.dark,
        home: const AuthGate(),
      ),
    );
  }
}
