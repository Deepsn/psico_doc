import 'package:flutter/material.dart';

import 'app.dart';
import 'controllers/gemma_model_controller.dart';
import 'controllers/settings_controller.dart';
import 'controllers/templates_controller.dart';
import 'services/on_device_gemma.dart';
import 'services/settings_storage.dart';
import 'services/template_storage.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final settingsController = SettingsController(SettingsStorage());
  await settingsController.load();

  final templatesController = TemplatesController(TemplateStorage());
  await templatesController.load();

  final gemmaModelController = GemmaModelController(OnDeviceGemma());
  await gemmaModelController.initialize();

  runApp(
    PsicoSinteseApp(
      settingsController: settingsController,
      gemmaModelController: gemmaModelController,
      templatesController: templatesController,
    ),
  );
}
