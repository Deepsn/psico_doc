import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

abstract final class AppPermissions {
  static const dashboard = 'dashboard';
  static const reports = 'reports';
  static const templates = 'templates';
  static const settings = 'settings';
}

enum AuthStatus { loading, signedOut, signedIn }

const _mobileOAuthRedirect = 'psicodoc://login-callback';

class AuthController extends ChangeNotifier {
  AuthController(SupabaseClient client) : _client = client {
    _subscription = client.auth.onAuthStateChange.listen(
      _onAuthStateChange,
      onError: (_) => _reset(),
    );
  }

  @visibleForTesting
  AuthController.signedIn({
    this._userId,
    this._email,
    required this._permissions,
  }) : _client = null,
       _status = AuthStatus.signedIn;

  final SupabaseClient? _client;
  StreamSubscription<AuthState>? _subscription;

  AuthStatus _status = AuthStatus.loading;
  String? _userId;
  String? _email;
  var _hasPassword = false;
  Set<String> _permissions = const {};
  String? _permissionsError;
  int _request = 0;

  AuthStatus get status => _status;
  String? get userId => _userId;
  String? get email => _email;
  bool get hasPassword => _hasPassword;

  static bool get supportsGoogleSignIn =>
      kIsWeb ||
      defaultTargetPlatform == TargetPlatform.android ||
      defaultTargetPlatform == TargetPlatform.iOS;
  Set<String> get permissions => Set.unmodifiable(_permissions);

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
    _hasPassword = _hasEmailIdentity(user);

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
      _permissionsError = 'Não foi possível carregar as permissões.';
    }
    _status = AuthStatus.signedIn;
    notifyListeners();
  }

  bool _hasEmailIdentity(User user) {
    final identities = user.identities;
    if (identities != null && identities.isNotEmpty) {
      return identities.any((identity) => identity.provider == 'email');
    }
    final providers = user.appMetadata['providers'];
    return providers is List
        ? providers.contains('email')
        : user.appMetadata['provider'] == 'email';
  }

  Future<void> retryPermissions() async {
    final user = _client?.auth.currentUser;
    if (user != null) await _loadPermissions(user);
  }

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

  Future<String?> signInWithGoogle() async {
    try {
      final launched = await _client!.auth.signInWithOAuth(
        OAuthProvider.google,
        redirectTo: kIsWeb ? Uri.base.origin : _mobileOAuthRedirect,
      );
      return launched ? null : 'Não foi possível abrir o login do Google.';
    } on AuthException catch (error) {
      return 'Não foi possível entrar com o Google: ${error.message}';
    } catch (_) {
      return 'Não foi possível entrar com o Google. Verifique sua conexão.';
    }
  }

  Future<String?> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    final email = _email;
    if (email == null || !_hasPassword) {
      return 'Esta conta não usa senha.';
    }
    try {
      // Re-authenticating confirms the current password and gives a fresh
      // session, which Supabase requires when "secure password change" is on.
      await _client!.auth.signInWithPassword(
        email: email,
        password: currentPassword,
      );
    } on AuthException catch (error) {
      return error.code == 'invalid_credentials'
          ? 'Senha atual incorreta.'
          : 'Não foi possível verificar a senha atual: ${error.message}';
    } catch (_) {
      return 'Não foi possível alterar a senha. Verifique sua conexão.';
    }
    try {
      await _client.auth.updateUser(UserAttributes(password: newPassword));
      return null;
    } on AuthException catch (error) {
      return switch (error.code) {
        'same_password' => 'A nova senha deve ser diferente da atual.',
        'weak_password' =>
          'Senha fraca demais. Use uma senha mais longa e variada.',
        _ => 'Não foi possível alterar a senha: ${error.message}',
      };
    } catch (_) {
      return 'Não foi possível alterar a senha. Verifique sua conexão.';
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
    _hasPassword = false;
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
