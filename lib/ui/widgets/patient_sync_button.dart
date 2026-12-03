import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../controllers/patients_controller.dart';
import '../../controllers/settings_controller.dart';

Future<void> setPatientSyncEnabled(BuildContext context, bool enabled) async {
  final settingsController = context.read<SettingsController>();
  if (enabled && !await _confirmEnablePatientSync(context)) return;
  await settingsController.update(
    settingsController.settings.copyWith(syncPatients: enabled),
  );
}

Future<bool> _confirmEnablePatientSync(BuildContext context) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Sincronizar pacientes e agenda?'),
      content: const Text(
        'Os nomes ou códigos dos pacientes, as observações e as sessões da '
        'agenda serão enviados para a sua conta na nuvem e ficarão '
        'disponíveis nos dispositivos em que você entrar. Os laudos não '
        'fazem parte desta sincronização.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(true),
          child: const Text('Sincronizar'),
        ),
      ],
    ),
  );
  return confirmed ?? false;
}

class PatientSyncButton extends StatelessWidget {
  const PatientSyncButton({super.key});

  @override
  Widget build(BuildContext context) {
    final patients = context.watch<PatientsController>();
    if (!patients.canSync) return const SizedBox.shrink();

    if (!patients.syncEnabled) {
      return IconButton(
        tooltip: 'Ativar sincronização com a nuvem',
        onPressed: () => setPatientSyncEnabled(context, true),
        icon: const Icon(Icons.cloud_upload_outlined),
      );
    }

    if (patients.isSyncing) {
      return const Padding(
        padding: EdgeInsets.all(12),
        child: SizedBox.square(
          dimension: 24,
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
      );
    }

    final error = patients.syncError;
    return IconButton(
      tooltip: error ?? 'Sincronizar pacientes e agenda',
      onPressed: patients.sync,
      icon: Icon(
        error != null ? Icons.cloud_off_outlined : Icons.cloud_sync_outlined,
        color: error != null ? Theme.of(context).colorScheme.error : null,
      ),
    );
  }
}
