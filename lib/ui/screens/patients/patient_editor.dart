import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../controllers/patients_controller.dart';
import '../../../models/patient.dart';
import '../../../models/patient_summary.dart';
import '../../formatters.dart';

Future<String?> showPatientEditor(
  BuildContext context, {
  PatientSummary? patient,
}) => showDialog<String>(
  context: context,
  builder: (_) => _PatientEditorDialog(patient: patient),
);

class _PatientEditorDialog extends StatefulWidget {
  const _PatientEditorDialog({required this.patient});

  final PatientSummary? patient;

  @override
  State<_PatientEditorDialog> createState() => _PatientEditorDialogState();
}

class _PatientEditorDialogState extends State<_PatientEditorDialog> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  late final _notesController = TextEditingController(
    text: widget.patient?.notes,
  );
  late DateTime? _birthDate = widget.patient?.record?.birthDate;
  late PatientGender? _gender = widget.patient?.record?.gender;
  late final _birthDateController = TextEditingController(
    text: _birthDate == null ? '' : formatDate(_birthDate!),
  );
  var _isSaving = false;

  @override
  void dispose() {
    _nameController.dispose();
    _notesController.dispose();
    _birthDateController.dispose();
    super.dispose();
  }

  Future<void> _pickBirthDate() async {
    final today = DateTime.now();
    final date = await showDatePicker(
      context: context,
      firstDate: DateTime(1900),
      lastDate: today,
      initialDate: _birthDate ?? DateTime(today.year - 10),
      initialEntryMode: DatePickerEntryMode.input,
    );
    if (date == null) return;
    setState(() {
      _birthDate = date;
      _birthDateController.text = formatDate(date);
    });
  }

  void _clearBirthDate() => setState(() {
    _birthDate = null;
    _birthDateController.clear();
  });

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final patients = context.read<PatientsController>();
    final navigator = Navigator.of(context);
    setState(() => _isSaving = true);

    final existing = widget.patient;
    if (existing == null) {
      final created = await patients.addPatient(
        _nameController.text,
        notes: _notesController.text,
        birthDate: _birthDate,
        gender: _gender,
      );
      navigator.pop(created.name);
    } else {
      await patients.saveDetails(
        existing.name,
        notes: _notesController.text,
        birthDate: _birthDate,
        gender: _gender,
      );
      navigator.pop(existing.name);
    }
  }

  @override
  Widget build(BuildContext context) {
    final patient = widget.patient;
    final patients = context.read<PatientsController>();

    return AlertDialog(
      title: Text(patient == null ? 'Novo paciente' : patient.name),
      scrollable: true,
      content: SizedBox(
        width: 440,
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            spacing: 16,
            children: [
              if (patient == null)
                TextFormField(
                  controller: _nameController,
                  autofocus: true,
                  textInputAction: TextInputAction.next,
                  validator: patients.validateNewName,
                  decoration: const InputDecoration(
                    labelText: 'Identificação',
                    hintText: 'Ex.: Paciente 012 ou iniciais',
                    helperText:
                        'Prefira um código ou iniciais ao nome completo.',
                    helperMaxLines: 2,
                    prefixIcon: Icon(Icons.badge_outlined),
                  ),
                ),
              TextFormField(
                controller: _birthDateController,
                readOnly: true,
                onTap: _pickBirthDate,
                decoration: InputDecoration(
                  labelText: 'Data de nascimento (opcional)',
                  prefixIcon: const Icon(Icons.cake_outlined),
                  suffixIcon: _birthDate == null
                      ? const Icon(Icons.calendar_today_outlined)
                      : IconButton(
                          onPressed: _clearBirthDate,
                          tooltip: 'Limpar data',
                          icon: const Icon(Icons.close),
                        ),
                ),
              ),
              DropdownButtonFormField<PatientGender?>(
                initialValue: _gender,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Gênero (opcional)',
                  prefixIcon: Icon(Icons.wc_outlined),
                ),
                items: [
                  const DropdownMenuItem(child: Text('Não informado')),
                  for (final gender in PatientGender.values)
                    DropdownMenuItem(value: gender, child: Text(gender.label)),
                ],
                onChanged: (gender) => setState(() => _gender = gender),
              ),
              TextFormField(
                controller: _notesController,
                minLines: 3,
                maxLines: 6,
                decoration: const InputDecoration(
                  labelText: 'Observações',
                  hintText:
                      'Ex.: atendimento quinzenal, encaminhado pela escola',
                  alignLabelWithHint: true,
                ),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: _isSaving ? null : _save,
          child: Text(patient == null ? 'Cadastrar' : 'Salvar'),
        ),
      ],
    );
  }
}
