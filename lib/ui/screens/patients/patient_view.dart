import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../controllers/patients_controller.dart';
import '../../../controllers/reports_controller.dart';
import '../../../models/analyzed_report.dart';
import '../../../models/appointment.dart';
import '../../../models/patient.dart';
import '../../../models/patient_summary.dart';
import '../../formatters.dart';
import '../../widgets/adaptive_wrap.dart';
import '../../widgets/appointment_tile.dart';
import '../../widgets/patient_avatar.dart';
import '../../widgets/responsive_columns.dart';
import '../../widgets/responsive_list_view.dart';
import '../../widgets/section_card.dart';
import '../../widgets/stat_card.dart';
import '../../widgets/stat_card_grid.dart';
import '../agenda/appointment_editor.dart';
import '../dashboard/report_list_tile.dart';
import 'patient_editor.dart';

class PatientDetailsScreen extends StatelessWidget {
  const PatientDetailsScreen({
    super.key,
    required this.name,
    required this.onOpenReport,
    required this.onNewReport,
  });

  final String name;
  final ValueChanged<AnalyzedReport> onOpenReport;
  final ValueChanged<String> onNewReport;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(name)),
      body: PatientView(
        name: name,
        showName: false,
        onOpenReport: onOpenReport,
        onNewReport: onNewReport,
        onDeleted: () => Navigator.of(context).pop(),
      ),
    );
  }
}

class PatientView extends StatelessWidget {
  const PatientView({
    super.key,
    required this.name,
    required this.onOpenReport,
    required this.onNewReport,
    this.onDeleted,
    this.showName = true,
  });

  final String name;
  final ValueChanged<AnalyzedReport> onOpenReport;
  final ValueChanged<String> onNewReport;
  final VoidCallback? onDeleted;
  final bool showName;

  static const _historyLimit = 10;

  Future<void> _delete(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Excluir paciente?'),
        content: const Text(
          'O cadastro e as sessões da agenda serão removidos. Os laudos '
          'analisados serão mantidos.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Excluir'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    await context.read<PatientsController>().removePatient(name);
    onDeleted?.call();
  }

  @override
  Widget build(BuildContext context) {
    final reports = context.watch<ReportsController>().reports;
    final summary = context.watch<PatientsController>().summaryFor(
      name,
      reports,
    );
    final now = DateTime.now();
    final upcoming = summary.upcoming(now);
    final history = summary.history(now).take(_historyLimit).toList();
    void schedule() => showAppointmentEditor(context, patient: name);
    void edit(Appointment appointment) =>
        showAppointmentEditor(context, appointment: appointment);

    return ResponsiveListView(
      maxContentWidth: 1200,
      children: [
        _PatientHeader(
          summary: summary,
          showName: showName,
          onSchedule: schedule,
          onNewReport: () => onNewReport(name),
          onEdit: () => showPatientEditor(context, patient: summary),
          onDelete: summary.isRegistered ? () => _delete(context) : null,
        ),
        if (summary.notes.isNotEmpty)
          SectionCard(
            title: 'Observações',
            icon: Icons.sticky_note_2_outlined,
            child: SelectableText(summary.notes),
          ),
        _PatientIndicators(summary: summary, now: now),
        ResponsiveColumns(
          breakpoint: 900,
          primary: [
            SectionCard(
              title: 'Laudos',
              icon: Icons.description_outlined,
              trailing: TextButton(
                onPressed: () => onNewReport(name),
                child: const Text('Novo laudo'),
              ),
              child: summary.reports.isEmpty
                  ? const _EmptyMessage('Nenhum laudo analisado.')
                  : Column(
                      children: [
                        for (final report in summary.reports)
                          ReportListTile(
                            report: report,
                            onTap: () => onOpenReport(report),
                          ),
                      ],
                    ),
            ),
          ],
          secondary: [
            SectionCard(
              title: 'Próximas sessões',
              icon: Icons.event_outlined,
              trailing: TextButton(
                onPressed: schedule,
                child: const Text('Agendar'),
              ),
              child: upcoming.isEmpty
                  ? const _EmptyMessage('Nenhuma sessão agendada.')
                  : Column(
                      children: [
                        for (final appointment in upcoming)
                          AppointmentTile(
                            appointment: appointment,
                            showPatient: false,
                            onTap: () => edit(appointment),
                          ),
                      ],
                    ),
            ),
            SectionCard(
              title: 'Histórico de sessões',
              icon: Icons.history,
              child: history.isEmpty
                  ? const _EmptyMessage('Nenhuma sessão anterior.')
                  : Column(
                      children: [
                        for (final appointment in history)
                          AppointmentTile(
                            appointment: appointment,
                            showPatient: false,
                            onTap: () => edit(appointment),
                          ),
                      ],
                    ),
            ),
          ],
        ),
      ],
    );
  }
}

String _details(Patient record) {
  final birthDate = record.birthDate;
  final age = record.ageOn(DateTime.now());
  return [
    if (birthDate != null) 'Nascimento: ${formatDate(birthDate)}',
    if (age != null) formatAge(age),
    ?record.gender?.label,
  ].join(' · ');
}

class _PatientHeader extends StatelessWidget {
  const _PatientHeader({
    required this.summary,
    required this.showName,
    required this.onSchedule,
    required this.onNewReport,
    required this.onEdit,
    required this.onDelete,
  });

  final PatientSummary summary;
  final bool showName;
  final VoidCallback onSchedule;
  final VoidCallback onNewReport;
  final VoidCallback onEdit;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final record = summary.record;

    return Wrap(
      spacing: 16,
      runSpacing: 12,
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          spacing: 16,
          children: [
            PatientAvatar(patient: summary, radius: 28),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                if (showName)
                  Text(summary.name, style: theme.textTheme.headlineSmall),
                Text(
                  record == null
                      ? 'Identificado nos laudos'
                      : 'Cadastrado em ${formatDate(record.createdAt)}',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                if (record != null && _details(record).isNotEmpty)
                  Text(
                    _details(record),
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
              ],
            ),
          ],
        ),
        AdaptiveWrap(
          children: [
            FilledButton.icon(
              onPressed: onSchedule,
              icon: const Icon(Icons.event_available_outlined),
              label: const Text('Agendar sessão'),
            ),
            FilledButton.tonalIcon(
              onPressed: onNewReport,
              icon: const Icon(Icons.auto_awesome),
              label: const Text('Novo laudo'),
            ),
            OutlinedButton.icon(
              onPressed: onEdit,
              icon: const Icon(Icons.edit_outlined),
              label: const Text('Editar'),
            ),
            if (onDelete case final onDelete?)
              OutlinedButton.icon(
                onPressed: onDelete,
                icon: const Icon(Icons.delete_outline),
                label: const Text('Excluir'),
              ),
          ],
        ),
      ],
    );
  }
}

class _PatientIndicators extends StatelessWidget {
  const _PatientIndicators({required this.summary, required this.now});

  final PatientSummary summary;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final next = summary.nextAppointment(now);

    return StatCardGrid(
      cards: [
        StatCard(
          icon: Icons.description_outlined,
          value: '${summary.reports.length}',
          label: 'Laudos',
        ),
        StatCard(
          icon: Icons.task_alt,
          value: '${summary.countWith(AppointmentStatus.completed)}',
          label: 'Sessões realizadas',
        ),
        StatCard(
          icon: Icons.event_busy_outlined,
          value: '${summary.countWith(AppointmentStatus.missed)}',
          label: 'Faltas',
        ),
        StatCard(
          icon: Icons.event_outlined,
          value: next == null ? '—' : formatDayMonth(next.start),
          label: next == null
              ? 'Sem sessão agendada'
              : 'Próxima sessão às ${formatTime(next.start)}',
        ),
      ],
    );
  }
}

class _EmptyMessage extends StatelessWidget {
  const _EmptyMessage(this.message);

  final String message;

  @override
  Widget build(BuildContext context) {
    return Text(
      message,
      style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant),
    );
  }
}
