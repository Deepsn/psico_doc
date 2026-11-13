import 'package:flutter/material.dart';

import '../../../models/analyzed_report.dart';
import '../../breakpoints.dart';
import '../dashboard/dashboard_screen.dart';
import '../new_report/new_report_screen.dart';
import '../report_details/report_details_screen.dart';
import '../reports/reports_screen.dart';
import '../settings/settings_screen.dart';
import '../templates/templates_screen.dart';

enum ShellDestination {
  dashboard('Painel', Icons.space_dashboard_outlined, Icons.space_dashboard),
  reports('Laudos', Icons.folder_open_outlined, Icons.folder),
  templates('Modelos', Icons.article_outlined, Icons.article),
  settings('Configurações', Icons.settings_outlined, Icons.settings);

  const ShellDestination(this.label, this.icon, this.selectedIcon);

  final String label;
  final IconData icon;
  final IconData selectedIcon;
}

/// The app frame: a navigation rail on wide windows (web/desktop) or a bottom
/// navigation bar on phones, around the current page.
class AppShell extends StatefulWidget {
  const AppShell({super.key});

  /// The shell around [context], for pages that navigate between sections.
  static AppShellState of(BuildContext context) =>
      context.findAncestorStateOfType<AppShellState>()!;

  @override
  State<AppShell> createState() => AppShellState();
}

class AppShellState extends State<AppShell> {
  var _destination = ShellDestination.dashboard;
  String? _selectedReportId;

  void goTo(ShellDestination destination) =>
      setState(() => _destination = destination);

  void selectReport(AnalyzedReport? report) =>
      setState(() => _selectedReportId = report?.id);

  /// Shows [report] next to the report list on wide windows, or on its own
  /// page otherwise.
  void openReport(AnalyzedReport report) {
    if (Breakpoints.isExpanded(context)) {
      setState(() {
        _destination = ShellDestination.reports;
        _selectedReportId = report.id;
      });
    } else {
      Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => ReportDetailsScreen(report: report)),
      );
    }
  }

  Future<void> startNewReport() async {
    final report = await Navigator.of(context).push<AnalyzedReport>(
      MaterialPageRoute(builder: (_) => const NewReportScreen()),
    );
    if (report != null && mounted) openReport(report);
  }

  @override
  Widget build(BuildContext context) {
    final page = switch (_destination) {
      ShellDestination.dashboard => const DashboardScreen(),
      ShellDestination.reports => ReportsScreen(
        selectedReportId: _selectedReportId,
        onSelect: selectReport,
      ),
      ShellDestination.templates => const TemplatesScreen(),
      ShellDestination.settings => const SettingsScreen(),
    };
    final showsNewReportAction =
        _destination == ShellDestination.dashboard ||
        _destination == ShellDestination.reports;

    if (Breakpoints.isCompact(context)) {
      return Scaffold(
        body: page,
        floatingActionButton: showsNewReportAction
            ? FloatingActionButton.extended(
                tooltip: 'Novo laudo',
                onPressed: startNewReport,
                icon: const Icon(Icons.add),
                label: const Text('Novo laudo'),
              )
            : null,
        bottomNavigationBar: NavigationBar(
          selectedIndex: _destination.index,
          onDestinationSelected: (index) =>
              goTo(ShellDestination.values[index]),
          destinations: [
            for (final destination in ShellDestination.values)
              NavigationDestination(
                icon: Icon(destination.icon),
                selectedIcon: Icon(destination.selectedIcon),
                label: destination.label,
              ),
          ],
        ),
      );
    }

    final extended = Breakpoints.isLarge(context);
    final colors = Theme.of(context).colorScheme;

    return Scaffold(
      body: Row(
        children: [
          NavigationRail(
            extended: extended,
            minExtendedWidth: 232,
            backgroundColor: colors.surface,
            labelType: extended
                ? NavigationRailLabelType.none
                : NavigationRailLabelType.all,
            selectedIndex: _destination.index,
            onDestinationSelected: (index) =>
                goTo(ShellDestination.values[index]),
            leading: Padding(
              padding: const EdgeInsets.only(top: 8, bottom: 16),
              child: Column(
                crossAxisAlignment: extended
                    ? CrossAxisAlignment.start
                    : CrossAxisAlignment.center,
                spacing: 20,
                children: [
                  _Brand(extended: extended),
                  if (extended)
                    FloatingActionButton.extended(
                      tooltip: 'Novo laudo',
                      elevation: 0,
                      onPressed: startNewReport,
                      icon: const Icon(Icons.add),
                      label: const Text('Novo laudo'),
                    )
                  else
                    FloatingActionButton(
                      tooltip: 'Novo laudo',
                      elevation: 0,
                      onPressed: startNewReport,
                      child: const Icon(Icons.add),
                    ),
                ],
              ),
            ),
            destinations: [
              for (final destination in ShellDestination.values)
                NavigationRailDestination(
                  icon: Icon(destination.icon),
                  selectedIcon: Icon(destination.selectedIcon),
                  label: Text(destination.label),
                ),
            ],
          ),
          const VerticalDivider(width: 1),
          Expanded(child: page),
        ],
      ),
    );
  }
}

class _Brand extends StatelessWidget {
  const _Brand({required this.extended});

  final bool extended;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final logo = Icon(
      Icons.psychology_outlined,
      size: 32,
      color: theme.colorScheme.primary,
    );
    if (!extended) return Tooltip(message: 'PsicoSíntese', child: logo);

    return Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 8,
      children: [
        logo,
        Text(
          'PsicoSíntese',
          style: theme.textTheme.titleLarge?.copyWith(
            color: theme.colorScheme.primary,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}
