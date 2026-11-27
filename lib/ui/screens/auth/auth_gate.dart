import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../controllers/auth_controller.dart';
import '../../../controllers/patients_controller.dart';
import '../../../controllers/report_shares_controller.dart';
import '../../../controllers/reports_controller.dart';
import '../shell/app_shell.dart';
import 'login_screen.dart';

class AuthGate extends StatefulWidget {
  const AuthGate({super.key});

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  late final AuthController _auth;
  var _wasSignedIn = false;

  @override
  void initState() {
    super.initState();
    _auth = context.read<AuthController>();
    _wasSignedIn = _auth.status == AuthStatus.signedIn;
    _auth.addListener(_onAuthChanged);
    if (_wasSignedIn) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _loadAccountData();
      });
    }
  }

  @override
  void dispose() {
    _auth.removeListener(_onAuthChanged);
    super.dispose();
  }

  void _loadAccountData() {
    context.read<ReportsController>().loadPublished();
    context.read<ReportSharesController>().load();
    if (_auth.userId case final userId?) {
      context.read<PatientsController>().load(userId);
    }
  }

  void _onAuthChanged() {
    final signedIn = _auth.status == AuthStatus.signedIn;
    if (_wasSignedIn && !signedIn && mounted) {
      Navigator.of(context).popUntil((route) => route.isFirst);
      context.read<ReportsController>().clear();
      context.read<ReportSharesController>().clear();
      context.read<PatientsController>().clear();
    } else if (!_wasSignedIn && signedIn && mounted) {
      _loadAccountData();
    }
    _wasSignedIn = signedIn;
  }

  @override
  Widget build(BuildContext context) {
    return switch (context.watch<AuthController>().status) {
      AuthStatus.loading => const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      ),
      AuthStatus.signedOut => const LoginScreen(),
      AuthStatus.signedIn => const AppShell(),
    };
  }
}

class RequirePermission extends StatelessWidget {
  const RequirePermission({
    super.key,
    required this.permission,
    required this.child,
  });

  final String permission;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return context.watch<AuthController>().has(permission)
        ? child
        : const AccessDeniedScreen();
  }
}

class AccessDeniedScreen extends StatelessWidget {
  const AccessDeniedScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthController>();
    final theme = Theme.of(context);
    final error = auth.permissionsError;

    return Scaffold(
      appBar: AppBar(actions: const [AccountMenuButton()]),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            spacing: 12,
            children: [
              Icon(
                Icons.lock_outline,
                size: 48,
                color: theme.colorScheme.outline,
              ),
              Text('Acesso negado', style: theme.textTheme.titleLarge),
              Text(
                error ?? 'Você não tem permissão para acessar esta tela.',
                textAlign: TextAlign.center,
              ),
              if (error != null)
                OutlinedButton.icon(
                  onPressed: auth.retryPermissions,
                  icon: const Icon(Icons.refresh),
                  label: const Text('Tentar novamente'),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class AccountMenuButton extends StatelessWidget {
  const AccountMenuButton({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthController>();

    return PopupMenuButton<void>(
      tooltip: 'Conta',
      icon: const Icon(Icons.account_circle_outlined),
      itemBuilder: (context) => [
        PopupMenuItem<void>(enabled: false, child: Text(auth.email ?? 'Conta')),
        const PopupMenuDivider(),
        PopupMenuItem<void>(
          onTap: auth.signOut,
          child: const ListTile(
            contentPadding: EdgeInsets.zero,
            leading: Icon(Icons.logout),
            title: Text('Sair'),
          ),
        ),
      ],
    );
  }
}
