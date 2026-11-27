import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../controllers/patients_controller.dart';
import '../../models/appointment.dart';
import '../formatters.dart';

class AppointmentTile extends StatelessWidget {
  const AppointmentTile({
    super.key,
    required this.appointment,
    this.showPatient = true,
    this.showDate = false,
    this.onTap,
  });

  final Appointment appointment;
  final bool showPatient;
  final bool showDate;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final canceled = appointment.isCanceled;

    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 8),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      leading: SizedBox(
        width: 48,
        child: Text(
          formatTime(appointment.start),
          textAlign: TextAlign.center,
          style: theme.textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.bold,
            color: canceled ? colors.outline : colors.primary,
          ),
        ),
      ),
      title: Text(
        showPatient
            ? appointment.patient
            : capitalize(formatLongDate(appointment.start)),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: canceled
            ? const TextStyle(decoration: TextDecoration.lineThrough)
            : null,
      ),
      subtitle: Text(
        [
          if (showDate) formatDayMonth(appointment.start),
          '${appointment.duration.inMinutes} min',
          if (appointment.notes.isNotEmpty) appointment.notes,
        ].join(' · '),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      trailing: AppointmentStatusMenu(appointment: appointment),
      onTap: onTap,
    );
  }
}

class AppointmentStatusMenu extends StatelessWidget {
  const AppointmentStatusMenu({super.key, required this.appointment});

  final Appointment appointment;

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<AppointmentStatus>(
      tooltip: 'Alterar status',
      initialValue: appointment.status,
      onSelected: (status) => context
          .read<PatientsController>()
          .saveAppointment(appointment.copyWith(status: status)),
      itemBuilder: (context) => [
        for (final status in AppointmentStatus.values)
          PopupMenuItem(value: status, child: Text(status.label)),
      ],
      child: AppointmentStatusLabel(status: appointment.status),
    );
  }
}

class AppointmentStatusLabel extends StatelessWidget {
  const AppointmentStatusLabel({super.key, required this.status});

  final AppointmentStatus status;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final (background, foreground) = switch (status) {
      AppointmentStatus.scheduled => (
        colors.primaryContainer,
        colors.onPrimaryContainer,
      ),
      AppointmentStatus.completed => (
        colors.tertiaryContainer,
        colors.onTertiaryContainer,
      ),
      AppointmentStatus.missed => (
        colors.errorContainer,
        colors.onErrorContainer,
      ),
      AppointmentStatus.canceled => (
        colors.surfaceContainerHighest,
        colors.onSurfaceVariant,
      ),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        status.label,
        style: theme.textTheme.labelMedium?.copyWith(color: foreground),
      ),
    );
  }
}
