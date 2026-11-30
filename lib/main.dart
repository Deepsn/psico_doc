import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:psico_doc/controllers/supabase_controller.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app.dart';
import 'controllers/auth_controller.dart';
import 'controllers/gemma_model_controller.dart';
import 'controllers/settings_controller.dart';
import 'controllers/templates_controller.dart';
import 'services/on_device_gemma.dart';
import 'services/patient_cloud_storage.dart';
import 'services/remote_language_model.dart';
import 'services/report_cloud_storage.dart';
import 'services/report_share_service.dart';
import 'services/settings_storage.dart';
import 'services/template_storage.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await dotenv.load();

  final supabaseController = SupabaseController();
  await supabaseController.initialize();

  final authController = AuthController(Supabase.instance.client);

  final settingsController = SettingsController(SettingsStorage());
  await settingsController.load();

  final templatesController = TemplatesController(TemplateStorage());
  await templatesController.load();

  final gemmaModelController = GemmaModelController(
    OnDeviceGemma(),
    settings: settingsController,
    remote: RemoteLanguageModel.fromEnv(Supabase.instance.client),
  );
  await gemmaModelController.initialize();

  runApp(
    PsicoDocApp(
      authController: authController,
      settingsController: settingsController,
      gemmaModelController: gemmaModelController,
      templatesController: templatesController,
      reportCloudStorage: ReportCloudStorage(Supabase.instance.client),
      reportShareService: ReportShareService.fromEnv(Supabase.instance.client),
      patientCloudStorage: PatientCloudStorage(Supabase.instance.client),
    ),
  );
}
