import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../controllers/auth_controller.dart';
import '../../../controllers/patients_controller.dart';
import '../../../controllers/reports_controller.dart';
import '../../../models/patient_summary.dart';
import '../../breakpoints.dart';
import '../../formatters.dart';
import '../../widgets/patient_avatar.dart';
import '../../widgets/patient_sync_button.dart';
import '../auth/auth_gate.dart';
import '../shell/app_shell.dart';
import 'patient_editor.dart';
import 'patient_view.dart';

class PatientsScreen extends StatefulWidget {
  const PatientsScreen({super.key});

  @override
  State<PatientsScreen> createState() => _PatientsScreenState();
}

class _PatientsScreenState extends State<PatientsScreen> {
  final _searchController = TextEditingController();
  String? _selectedName;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<PatientSummary> _filter(List<PatientSummary> patients) {
    final query = _searchController.text.trim().toLowerCase();
    if (query.isEmpty) return patients;
    return [
      for (final patient in patients)
        if ('${patient.name}\n${patient.notes}'.toLowerCase().contains(query))
          patient,
    ];
  }

  void _open(String name) {
    if (Breakpoints.isExpanded(context)) {
      setState(() => _selectedName = name);
      return;
    }
    final shell = AppShell.of(context);
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => RequirePermission(
          permission: AppPermissions.reports,
          child: PatientDetailsScreen(
            name: name,
            onOpenReport: shell.openReport,
            onNewReport: (patient) => shell.startNewReport(patient: patient),
          ),
        ),
      ),
    );
  }

  Future<void> _add() async {
    final name = await showPatientEditor(context);
    if (name != null && mounted) _open(name);
  }

  @override
  Widget build(BuildContext context) {
    final reports = context.watch<ReportsController>().reports;
    final patients = context.watch<PatientsController>().summaries(reports);
    final shell = AppShell.of(context);
    final sideBySide = Breakpoints.isExpanded(context);

    final selected = !sideBySide || patients.isEmpty
        ? null
        : patients.firstWhere(
            (patient) => patient.name == _selectedName,
            orElse: () => patients.first,
          );

    final list = patients.isEmpty
        ? _EmptyPatients(onAdd: _add)
        : _PatientList(
            patients: _filter(patients),
            searchController: _searchController,
            onSearchChanged: () => setState(() {}),
            selected: selected,
            onTap: (patient) => _open(patient.name),
          );

    return Scaffold(
      appBar: AppBar(
        title: const Text('Pacientes'),
        actions: const [
          PatientSyncButton(),
          AccountMenuButton(),
          SizedBox(width: 8),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: null,
        tooltip: 'Novo paciente',
        onPressed: _add,
        icon: const Icon(Icons.person_add_alt_1_outlined),
        label: const Text('Novo paciente'),
      ),
      body: !sideBySide || selected == null
          ? list
          : Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(width: 360, child: list),
                const VerticalDivider(width: 1),
                Expanded(
                  child: PatientView(
                    key: ValueKey(selected.name),
                    name: selected.name,
                    onOpenReport: shell.openReport,
                    onNewReport: (patient) =>
                        shell.startNewReport(patient: patient),
                    onDeleted: () => setState(() => _selectedName = null),
                  ),
                ),
              ],
            ),
    );
  }
}

class _PatientList extends StatelessWidget {
  const _PatientList({
    required this.patients,
    required this.searchController,
    required this.onSearchChanged,
    required this.selected,
    required this.onTap,
  });

  final List<PatientSummary> patients;
  final TextEditingController searchController;
  final VoidCallback onSearchChanged;
  final PatientSummary? selected;
  final ValueChanged<PatientSummary> onTap;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();

    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 800),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
              child: SearchBar(
                controller: searchController,
                hintText: 'Buscar paciente',
                leading: const Icon(Icons.search),
                elevation: const WidgetStatePropertyAll(0),
                onChanged: (_) => onSearchChanged(),
              ),
            ),
            Expanded(
              child: patients.isEmpty
                  ? const Center(child: Text('Nenhum paciente encontrado.'))
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(8, 0, 8, 96),
                      itemCount: patients.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 4),
                      itemBuilder: (context, index) {
                        final patient = patients[index];
                        return _PatientTile(
                          patient: patient,
                          now: now,
                          selected: patient.name == selected?.name,
                          onTap: () => onTap(patient),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PatientTile extends StatelessWidget {
  const _PatientTile({
    required this.patient,
    required this.now,
    required this.selected,
    required this.onTap,
  });

  final PatientSummary patient;
  final DateTime now;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final next = patient.nextAppointment(now);

    return ListTile(
      selected: selected,
      selectedTileColor: colors.secondaryContainer,
      selectedColor: colors.onSecondaryContainer,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      leading: PatientAvatar(patient: patient),
      title: Text(patient.name, maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: Text(
        [
          formatCount(patient.reports.length, 'laudo', 'laudos'),
          next == null
              ? 'Sem sessão agendada'
              : 'Próxima: ${formatDayMonth(next.start)} às '
                    '${formatTime(next.start)}',
        ].join(' · '),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      trailing: const Icon(Icons.chevron_right),
      onTap: onTap,
    );
  }
}

class _EmptyPatients extends StatelessWidget {
  const _EmptyPatients({required this.onAdd});

  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(32),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            spacing: 12,
            children: [
              Icon(
                Icons.people_alt_outlined,
                size: 64,
                color: theme.colorScheme.primary,
              ),
              Text(
                'Nenhum paciente cadastrado',
                style: theme.textTheme.headlineSmall,
                textAlign: TextAlign.center,
              ),
              const Text(
                'Cadastre pacientes para acompanhar laudos, sessões e faltas '
                'em um só lugar. Pacientes informados ao analisar um laudo '
                'aparecem aqui automaticamente.',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              FilledButton.icon(
                onPressed: onAdd,
                icon: const Icon(Icons.person_add_alt_1_outlined),
                label: const Text('Cadastrar paciente'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
