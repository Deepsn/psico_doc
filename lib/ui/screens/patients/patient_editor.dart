import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../controllers/patients_controller.dart';
import '../../../models/patient_summary.dart';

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
  var _isSaving = false;

  @override
  void dispose() {
    _nameController.dispose();
    _notesController.dispose();
    super.dispose();
  }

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
      );
      navigator.pop(created.name);
    } else {
      await patients.saveNotes(existing.name, _notesController.text);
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
                controller: _notesController,
                autofocus: patient != null,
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
