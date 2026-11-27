import 'package:flutter/material.dart';

import '../../models/patient_summary.dart';

class PatientAvatar extends StatelessWidget {
  const PatientAvatar({super.key, required this.patient, this.radius = 20});

  final PatientSummary patient;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return CircleAvatar(
      radius: radius,
      backgroundColor: colors.secondaryContainer,
      foregroundColor: colors.onSecondaryContainer,
      child: Text(
        patient.initials,
        style: TextStyle(fontSize: radius * 0.75, fontWeight: FontWeight.w600),
      ),
    );
  }
}
