import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../controllers/patients_controller.dart';
import '../../../models/appointment.dart';
import '../../formatters.dart';
import '../../widgets/appointment_tile.dart';
import '../../widgets/patient_sync_button.dart';
import '../../widgets/responsive_columns.dart';
import '../../widgets/responsive_list_view.dart';
import '../../widgets/section_card.dart';
import '../auth/auth_gate.dart';
import 'appointment_editor.dart';

class AgendaScreen extends StatefulWidget {
  const AgendaScreen({super.key});

  @override
  State<AgendaScreen> createState() => _AgendaScreenState();
}

class _AgendaScreenState extends State<AgendaScreen> {
  static const _upcomingLimit = 6;

  DateTime _selectedDay = DateUtils.dateOnly(DateTime.now());

  void _select(DateTime day) =>
      setState(() => _selectedDay = DateUtils.dateOnly(day));

  void _shiftWeek(int weeks) => _select(
    DateTime(
      _selectedDay.year,
      _selectedDay.month,
      _selectedDay.day + DateTime.daysPerWeek * weeks,
    ),
  );

  Future<void> _pickDate() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _selectedDay,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
      helpText: 'Ir para a data',
      cancelText: 'Cancelar',
    );
    if (date != null) _select(date);
  }

  void _schedule() => showAppointmentEditor(context, day: _selectedDay);

  void _edit(Appointment appointment) =>
      showAppointmentEditor(context, appointment: appointment);

  @override
  Widget build(BuildContext context) {
    final patients = context.watch<PatientsController>();
    final now = DateTime.now();
    final dayAppointments = patients.appointmentsOn(_selectedDay);
    final activeCount = dayAppointments
        .where((appointment) => !appointment.isCanceled)
        .length;
    final upcoming = patients.upcoming(now).take(_upcomingLimit).toList();
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Agenda'),
        actions: [
          TextButton(
            onPressed: DateUtils.isSameDay(_selectedDay, now)
                ? null
                : () => _select(now),
            child: const Text('Hoje'),
          ),
          const PatientSyncButton(),
          const AccountMenuButton(),
          const SizedBox(width: 8),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: null,
        tooltip: 'Agendar sessão',
        onPressed: _schedule,
        icon: const Icon(Icons.add),
        label: const Text('Agendar sessão'),
      ),
      body: ResponsiveListView(
        maxContentWidth: 1200,
        children: [
          ResponsiveColumns(
            breakpoint: 900,
            primary: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: _WeekStrip(
                    selectedDay: _selectedDay,
                    today: now,
                    sessionCountOn: (day) => patients
                        .appointmentsOn(day)
                        .where((appointment) => !appointment.isCanceled)
                        .length,
                    onSelected: _select,
                    onPreviousWeek: () => _shiftWeek(-1),
                    onNextWeek: () => _shiftWeek(1),
                    onPickDate: _pickDate,
                  ),
                ),
              ),
              SectionCard(
                title: capitalize(formatLongDate(_selectedDay)),
                icon: Icons.event_note_outlined,
                trailing: Text(
                  formatCount(activeCount, 'sessão', 'sessões'),
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                child: dayAppointments.isEmpty
                    ? Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        spacing: 8,
                        children: [
                          Text(
                            'Nenhuma sessão neste dia.',
                            style: TextStyle(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                          OutlinedButton.icon(
                            onPressed: _schedule,
                            icon: const Icon(Icons.add),
                            label: const Text('Agendar neste dia'),
                          ),
                        ],
                      )
                    : Column(
                        children: [
                          for (final appointment in dayAppointments)
                            AppointmentTile(
                              appointment: appointment,
                              onTap: () => _edit(appointment),
                            ),
                        ],
                      ),
              ),
            ],
            secondary: [
              SectionCard(
                title: 'Próximas sessões',
                icon: Icons.upcoming_outlined,
                child: upcoming.isEmpty
                    ? Text(
                        'Nenhuma sessão agendada.',
                        style: TextStyle(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      )
                    : Column(
                        children: [
                          for (final appointment in upcoming)
                            AppointmentTile(
                              appointment: appointment,
                              showDate: true,
                              onTap: () => _select(appointment.start),
                            ),
                        ],
                      ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _WeekStrip extends StatelessWidget {
  const _WeekStrip({
    required this.selectedDay,
    required this.today,
    required this.sessionCountOn,
    required this.onSelected,
    required this.onPreviousWeek,
    required this.onNextWeek,
    required this.onPickDate,
  });

  final DateTime selectedDay;
  final DateTime today;
  final int Function(DateTime day) sessionCountOn;
  final ValueChanged<DateTime> onSelected;
  final VoidCallback onPreviousWeek;
  final VoidCallback onNextWeek;
  final VoidCallback onPickDate;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final monday = DateTime(
      selectedDay.year,
      selectedDay.month,
      selectedDay.day - (selectedDay.weekday - DateTime.monday),
    );
    final days = [
      for (var offset = 0; offset < DateTime.daysPerWeek; offset++)
        DateTime(monday.year, monday.month, monday.day + offset),
    ];

    return Column(
      spacing: 8,
      children: [
        Row(
          children: [
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                capitalize(formatMonth(selectedDay)),
                style: theme.textTheme.titleMedium,
              ),
            ),
            IconButton(
              tooltip: 'Semana anterior',
              onPressed: onPreviousWeek,
              icon: const Icon(Icons.chevron_left),
            ),
            IconButton(
              tooltip: 'Escolher data',
              onPressed: onPickDate,
              icon: const Icon(Icons.calendar_month_outlined),
            ),
            IconButton(
              tooltip: 'Próxima semana',
              onPressed: onNextWeek,
              icon: const Icon(Icons.chevron_right),
            ),
          ],
        ),
        Row(
          children: [
            for (final day in days)
              Expanded(
                child: _DayCell(
                  day: day,
                  selected: DateUtils.isSameDay(selectedDay, day),
                  isToday: DateUtils.isSameDay(today, day),
                  sessionCountOn: sessionCountOn,
                  onSelected: onSelected,
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class _DayCell extends StatelessWidget {
  const _DayCell({
    required this.day,
    required this.selected,
    required this.isToday,
    required this.sessionCountOn,
    required this.onSelected,
  });

  final DateTime day;
  final bool selected;
  final bool isToday;
  final int Function(DateTime day) sessionCountOn;
  final ValueChanged<DateTime> onSelected;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final count = sessionCountOn(day);

    return Semantics(
      button: true,
      selected: selected,
      label:
          '${formatLongDate(day)}, '
          '${formatCount(count, 'sessão', 'sessões')}',
      excludeSemantics: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => onSelected(day),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Column(
            spacing: 4,
            children: [
              Text(
                formatWeekdayShort(day),
                style: theme.textTheme.labelSmall?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
              Container(
                width: 36,
                height: 36,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: selected ? colors.primary : null,
                  border: isToday && !selected
                      ? Border.all(color: colors.primary)
                      : null,
                ),
                child: Text(
                  '${day.day}',
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: selected ? colors.onPrimary : null,
                  ),
                ),
              ),
              Container(
                width: 6,
                height: 6,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: count > 0 ? colors.primary : Colors.transparent,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
