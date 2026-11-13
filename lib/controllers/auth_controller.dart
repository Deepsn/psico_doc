import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Permission names stored in `public.roles.permissions`.
abstract final class AppPermissions {
  static const dashboard = 'dashboard';
  static const reports = 'reports';
  static const templates = 'templates';
  static const settings = 'settings';
}

enum AuthStatus { loading, signedOut, signedIn }

/// Tracks the Supabase session and the signed-in user's permissions, read
/// from the `public.roles` row whose `id` is the user's id.
class AuthController extends ChangeNotifier {
  AuthController(SupabaseClient client) : _client = client {
    _subscription = client.auth.onAuthStateChange.listen(
      _onAuthStateChange,
      onError: (_) => _reset(),
    );
  }

  @visibleForTesting
  AuthController.signedIn({this._email, required this._permissions})
    : _client = null,
      _status = AuthStatus.signedIn;

  final SupabaseClient? _client;
  StreamSubscription<AuthState>? _subscription;

  AuthStatus _status = AuthStatus.loading;
  String? _userId;
  String? _email;
  Set<String> _permissions = const {};
  String? _permissionsError;
  int _request = 0;

  AuthStatus get status => _status;
  String? get email => _email;
  Set<String> get permissions => Set.unmodifiable(_permissions);

  /// Set when the permissions could not be loaded (e.g. offline).
  String? get permissionsError => _permissionsError;

  bool has(String permission) =>
      _status == AuthStatus.signedIn && _permissions.contains(permission);

  void _onAuthStateChange(AuthState state) {
    final user = state.session?.user;
    if (user == null) {
      _reset();
    } else {
      _loadPermissions(user);
    }
  }

  Future<void> _loadPermissions(User user) async {
    final request = ++_request;
    if (user.id != _userId) {
      _userId = user.id;
      _permissions = const {};
      _status = AuthStatus.loading;
      notifyListeners();
    }
    _email = user.email;

    try {
      final row = await _client!
          .from('roles')
          .select('permissions')
          .eq('id', user.id)
          .maybeSingle();
      if (request != _request) return;
      _permissions = {...?(row?['permissions'] as List?)?.cast<String>()};
      _permissionsError = null;
    } catch (error) {
      if (request != _request) return;
      // Keeps the last known permissions; a new user stays with none.
      _permissionsError = 'Não foi possível carregar as permissões.';
    }
    _status = AuthStatus.signedIn;
    notifyListeners();
  }

  Future<void> retryPermissions() async {
    final user = _client?.auth.currentUser;
    if (user != null) await _loadPermissions(user);
  }

  /// Returns an error message, or null on success.
  Future<String?> signIn({
    required String email,
    required String password,
  }) async {
    try {
      await _client!.auth.signInWithPassword(
        email: email.trim(),
        password: password,
      );
      return null;
    } on AuthException catch (error) {
      return switch (error.code) {
        'invalid_credentials' => 'E-mail ou senha incorretos.',
        'email_not_confirmed' => 'Confirme seu e-mail antes de entrar.',
        'over_request_rate_limit' || 'over_email_send_rate_limit' =>
          'Muitas tentativas. Aguarde um momento e tente novamente.',
        _ => 'Não foi possível entrar: ${error.message}',
      };
    } catch (_) {
      return 'Não foi possível entrar. Verifique sua conexão.';
    }
  }

  Future<void> signOut() async {
    try {
      await _client?.auth.signOut();
    } catch (_) {
      // The local session is cleared below even if the server is unreachable.
    } finally {
      _reset();
    }
  }

  void _reset() {
    _request++;
    _userId = null;
    _email = null;
    _permissions = const {};
    _permissionsError = null;
    _status = AuthStatus.signedOut;
    notifyListeners();
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}
