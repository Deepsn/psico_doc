import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../controllers/patients_controller.dart';

class PatientSyncButton extends StatelessWidget {
  const PatientSyncButton({super.key});

  @override
  Widget build(BuildContext context) {
    final patients = context.watch<PatientsController>();
    if (!patients.syncEnabled) return const SizedBox.shrink();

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
