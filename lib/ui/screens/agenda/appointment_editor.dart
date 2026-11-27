import 'dart:math';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../controllers/patients_controller.dart';
import '../../../controllers/reports_controller.dart';
import '../../../models/appointment.dart';
import '../../../models/patient.dart';
import '../../formatters.dart';

Future<void> showAppointmentEditor(
  BuildContext context, {
  Appointment? appointment,
  String? patient,
  DateTime? day,
}) => showDialog<void>(
  context: context,
  builder: (_) =>
      _AppointmentEditor(appointment: appointment, patient: patient, day: day),
);

class _AppointmentEditor extends StatefulWidget {
  const _AppointmentEditor({
    required this.appointment,
    required this.patient,
    required this.day,
  });

  final Appointment? appointment;
  final String? patient;
  final DateTime? day;

  @override
  State<_AppointmentEditor> createState() => _AppointmentEditorState();
}

class _AppointmentEditorState extends State<_AppointmentEditor> {
  static const _durations = [30, 45, 50, 60, 90];
  static const _defaultHour = 9;

  final _formKey = GlobalKey<FormState>();
  late final _patientController = TextEditingController(
    text: widget.appointment?.patient ?? widget.patient,
  );
  final _patientFocusNode = FocusNode();
  late final _notesController = TextEditingController(
    text: widget.appointment?.notes,
  );
  late final String _id =
      widget.appointment?.id ??
      DateTime.now().microsecondsSinceEpoch.toString();
  late DateTime _date;
  late TimeOfDay _time;
  late int _durationMinutes;
  late AppointmentStatus _status;

  @override
  void initState() {
    super.initState();
    final appointment = widget.appointment;
    final start = appointment?.start ?? _defaultStart();
    _date = DateUtils.dateOnly(start);
    _time = TimeOfDay.fromDateTime(start);
    _durationMinutes =
        (appointment?.duration ?? Appointment.defaultDuration).inMinutes;
    _status = appointment?.status ?? AppointmentStatus.scheduled;
  }

  @override
  void dispose() {
    _patientController.dispose();
    _patientFocusNode.dispose();
    _notesController.dispose();
    super.dispose();
  }

  DateTime _defaultStart() {
    final now = DateTime.now();
    final day = widget.day ?? now;
    final hour = DateUtils.isSameDay(day, now)
        ? min(now.hour + 1, 23)
        : _defaultHour;
    return DateTime(day.year, day.month, day.day, hour);
  }

  DateTime get _start =>
      DateTime(_date.year, _date.month, _date.day, _time.hour, _time.minute);

  Appointment _draft() => Appointment(
    id: _id,
    patient: normalizePatientName(_patientController.text) ?? '',
    start: _start,
    duration: Duration(minutes: _durationMinutes),
    status: _status,
    notes: _notesController.text.trim(),
    updatedAt: DateTime.now(),
  );

  Future<void> _pickDate() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
      helpText: 'Data da sessão',
      cancelText: 'Cancelar',
    );
    if (date != null) setState(() => _date = date);
  }

  Future<void> _pickTime() async {
    final time = await showTimePicker(
      context: context,
      initialTime: _time,
      helpText: 'Horário da sessão',
      cancelText: 'Cancelar',
      hourLabelText: 'Hora',
      minuteLabelText: 'Minuto',
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
        child: child!,
      ),
    );
    if (time != null) setState(() => _time = time);
  }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final navigator = Navigator.of(context);
    await context.read<PatientsController>().saveAppointment(_draft());
    navigator.pop();
  }

  Future<void> _delete(Appointment appointment) async {
    final navigator = Navigator.of(context);
    await context.read<PatientsController>().removeAppointment(appointment);
    navigator.pop();
  }

  @override
  Widget build(BuildContext context) {
    final appointment = widget.appointment;
    final patients = context.watch<PatientsController>();
    final reports = context.watch<ReportsController>().reports;
    final names = [
      for (final summary in patients.summaries(reports)) summary.name,
    ];
    final conflicts = [
      for (final conflict in patients.conflictsWith(_draft()))
        '${conflict.patient} às ${formatTime(conflict.start)}',
    ];
    final colors = Theme.of(context).colorScheme;

    return AlertDialog(
      title: Text(appointment == null ? 'Agendar sessão' : 'Editar sessão'),
      scrollable: true,
      content: SizedBox(
        width: 440,
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 16,
            children: [
              Autocomplete<String>(
                textEditingController: _patientController,
                focusNode: _patientFocusNode,
                optionsBuilder: (value) {
                  final query = value.text.trim().toLowerCase();
                  return names.where(
                    (name) =>
                        name.toLowerCase().contains(query) &&
                        name.toLowerCase() != query,
                  );
                },
                onSelected: (_) => setState(() {}),
                fieldViewBuilder: (context, controller, focusNode, _) =>
                    TextFormField(
                      controller: controller,
                      focusNode: focusNode,
                      autofocus: widget.patient == null && appointment == null,
                      onChanged: (_) => setState(() {}),
                      validator: (value) => normalizePatientName(value) == null
                          ? 'Informe o paciente.'
                          : null,
                      decoration: const InputDecoration(
                        labelText: 'Paciente',
                        hintText: 'Código ou iniciais',
                        prefixIcon: Icon(Icons.person_outline),
                      ),
                    ),
              ),
              Row(
                spacing: 12,
                children: [
                  Expanded(
                    child: _PickerField(
                      label: 'Data',
                      value: formatDate(_date),
                      icon: Icons.calendar_today_outlined,
                      onTap: _pickDate,
                    ),
                  ),
                  Expanded(
                    child: _PickerField(
                      label: 'Horário',
                      value: formatTime(_start),
                      icon: Icons.schedule,
                      onTap: _pickTime,
                    ),
                  ),
                ],
              ),
              DropdownButtonFormField<int>(
                initialValue: _durationMinutes,
                decoration: const InputDecoration(labelText: 'Duração'),
                items: [
                  for (final minutes in {..._durations, _durationMinutes})
                    DropdownMenuItem(
                      value: minutes,
                      child: Text('$minutes min'),
                    ),
                ],
                onChanged: (value) => setState(() => _durationMinutes = value!),
              ),
              if (appointment != null)
                DropdownButtonFormField<AppointmentStatus>(
                  initialValue: _status,
                  decoration: const InputDecoration(labelText: 'Status'),
                  items: [
                    for (final status in AppointmentStatus.values)
                      DropdownMenuItem(
                        value: status,
                        child: Text(status.label),
                      ),
                  ],
                  onChanged: (value) => setState(() => _status = value!),
                ),
              TextFormField(
                controller: _notesController,
                minLines: 2,
                maxLines: 4,
                decoration: const InputDecoration(
                  labelText: 'Observações',
                  hintText: 'Ex.: sessão online, reagendada a pedido',
                  alignLabelWithHint: true,
                ),
              ),
              if (conflicts.isNotEmpty)
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 8,
                  children: [
                    Icon(Icons.warning_amber_rounded, color: colors.error),
                    Expanded(
                      child: Text(
                        'Conflita com ${conflicts.join(', ')}.',
                        style: TextStyle(color: colors.error),
                      ),
                    ),
                  ],
                ),
            ],
          ),
        ),
      ),
      actions: [
        if (appointment != null)
          TextButton(
            onPressed: () => _delete(appointment),
            style: TextButton.styleFrom(foregroundColor: colors.error),
            child: const Text('Excluir'),
          ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancelar'),
        ),
        FilledButton(onPressed: _save, child: const Text('Salvar')),
      ],
    );
  }
}

class _PickerField extends StatelessWidget {
  const _PickerField({
    required this.label,
    required this.value,
    required this.icon,
    required this.onTap,
  });

  final String label;
  final String value;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(4),
      child: InputDecorator(
        decoration: InputDecoration(labelText: label, suffixIcon: Icon(icon)),
        child: Text(value),
      ),
    );
  }
}
