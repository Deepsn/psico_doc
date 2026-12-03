import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../controllers/patients_controller.dart';
import '../../../controllers/settings_controller.dart';
import '../../formatters.dart';
import '../../widgets/patient_sync_button.dart';
import '../../widgets/section_card.dart';

class PatientSyncSection extends StatelessWidget {
  const PatientSyncSection({super.key});

  @override
  Widget build(BuildContext context) {
    final enabled = context.select<SettingsController, bool>(
      (settings) => settings.settings.syncPatients,
    );

    return SectionCard(
      title: 'Pacientes e agenda',
      icon: Icons.cloud_sync_outlined,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Sincronizar com a nuvem'),
            subtitle: const Text(
              'Guarda pacientes e sessões na sua conta para usá-los em outros '
              'dispositivos. Desativado, ficam só neste dispositivo e os dados '
              'já enviados continuam na sua conta.',
            ),
            value: enabled,
            onChanged: (value) => setPatientSyncEnabled(context, value),
          ),
          if (enabled) ...[const Divider(height: 24), const _SyncStatus()],
        ],
      ),
    );
  }
}

class _SyncStatus extends StatelessWidget {
  const _SyncStatus();

  @override
  Widget build(BuildContext context) {
    final patients = context.watch<PatientsController>();
    final colors = Theme.of(context).colorScheme;
    final error = patients.syncError;
    final lastSyncedAt = patients.lastSyncedAt;

    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: patients.isSyncing
          ? const SizedBox.square(
              dimension: 24,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : Icon(
              error != null ? Icons.cloud_off_outlined : Icons.cloud_done,
              color: error != null ? colors.error : colors.primary,
            ),
      title: Text(switch ((patients.isSyncing, error, lastSyncedAt)) {
        (true, _, _) => 'Sincronizando…',
        (_, final error?, _) => error,
        (_, _, final lastSyncedAt?) =>
          'Sincronizado em ${formatDateTime(lastSyncedAt)}',
        _ => 'Ainda não sincronizado',
      }),
      trailing: TextButton(
        onPressed: patients.isSyncing ? null : patients.sync,
        child: const Text('Sincronizar agora'),
      ),
    );
  }
}
