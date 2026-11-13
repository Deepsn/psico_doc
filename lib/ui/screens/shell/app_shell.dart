import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../controllers/auth_controller.dart';
import '../../../models/analyzed_report.dart';
import '../../breakpoints.dart';
import '../auth/auth_gate.dart';
import '../dashboard/dashboard_screen.dart';
import '../new_report/new_report_screen.dart';
import '../report_details/report_details_screen.dart';
import '../reports/reports_screen.dart';
import '../settings/settings_screen.dart';
import '../templates/templates_screen.dart';

enum ShellDestination {
  dashboard(
    'Painel',
    Icons.space_dashboard_outlined,
    Icons.space_dashboard,
    AppPermissions.dashboard,
  ),
  reports(
    'Laudos',
    Icons.folder_open_outlined,
    Icons.folder,
    AppPermissions.reports,
  ),
  templates(
    'Modelos',
    Icons.article_outlined,
    Icons.article,
    AppPermissions.templates,
  ),
  settings(
    'Configurações',
    Icons.settings_outlined,
    Icons.settings,
    AppPermissions.settings,
  );

  const ShellDestination(
    this.label,
    this.icon,
    this.selectedIcon,
    this.permission,
  );

  final String label;
  final IconData icon;
  final IconData selectedIcon;
  final String permission;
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

  void goTo(ShellDestination destination) {
    if (!context.read<AuthController>().has(destination.permission)) return;
    setState(() => _destination = destination);
  }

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
        MaterialPageRoute(
          builder: (_) => RequirePermission(
            permission: AppPermissions.reports,
            child: ReportDetailsScreen(report: report),
          ),
        ),
      );
    }
  }

  Future<void> startNewReport() async {
    final report = await Navigator.of(context).push<AnalyzedReport>(
      MaterialPageRoute(
        builder: (_) => const RequirePermission(
          permission: AppPermissions.reports,
          child: NewReportScreen(),
        ),
      ),
    );
    if (report != null && mounted) openReport(report);
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthController>();
    final destinations = [
      for (final destination in ShellDestination.values)
        if (auth.has(destination.permission)) destination,
    ];
    if (destinations.isEmpty) return const AccessDeniedScreen();

    final current = destinations.contains(_destination)
        ? _destination
        : destinations.first;
    final selectedIndex = destinations.indexOf(current);
    void select(int index) => goTo(destinations[index]);

    final page = switch (current) {
      ShellDestination.dashboard => const DashboardScreen(),
      ShellDestination.reports => ReportsScreen(
        selectedReportId: _selectedReportId,
        onSelect: selectReport,
      ),
      ShellDestination.templates => const TemplatesScreen(),
      ShellDestination.settings => const SettingsScreen(),
    };
    final showsNewReportAction =
        auth.has(AppPermissions.reports) &&
        (current == ShellDestination.dashboard ||
            current == ShellDestination.reports);

    // Navigation bars and rails need at least two destinations.
    if (Breakpoints.isCompact(context) || destinations.length < 2) {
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
        bottomNavigationBar: destinations.length < 2
            ? null
            : NavigationBar(
                selectedIndex: selectedIndex,
                onDestinationSelected: select,
                destinations: [
                  for (final destination in destinations)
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
            selectedIndex: selectedIndex,
            onDestinationSelected: select,
            leading: Padding(
              padding: const EdgeInsets.only(top: 8, bottom: 16),
              child: Column(
                crossAxisAlignment: extended
                    ? CrossAxisAlignment.start
                    : CrossAxisAlignment.center,
                spacing: 20,
                children: [
                  _Brand(extended: extended),
                  if (!auth.has(AppPermissions.reports))
                    const SizedBox.shrink()
                  else if (extended)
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
              for (final destination in destinations)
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
