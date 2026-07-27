import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/app_user.dart';
import '../models/user_role.dart';
import '../services/auth_service.dart';

/// CONTROLLER — app-wide session and auth state.
///
/// In this MVC split the views stay dumb: they render whatever this exposes and
/// call methods on it. All auth flow, persistence and error state lives here,
/// so the same logic drives the patient and caretaker screens unchanged.
class SessionController extends ChangeNotifier {
  SessionController({AuthService? authService})
      : _auth = authService ?? AuthService();

  static const _tokenKey = 'agee.token';

  final AuthService _auth;

  UserRole? _selectedRole;
  AppUser? _user;
  String? _token;
  bool _busy = false;
  bool _restoring = true;
  bool _isDemo = false;
  String? _lastError;
  Map<String, String> _fieldErrors = const {};

  UserRole? get selectedRole => _selectedRole;
  AppUser? get user => _user;
  bool get isAuthenticated => _user != null && _token != null;
  bool get isBusy => _busy;

  /// True while a stored token is being validated at launch.
  bool get isRestoring => _restoring;

  /// True when the session came from the offline demo stub, not a real server.
  /// Views surface this so a demo can never be mistaken for a live sign-in.
  bool get isDemo => _isDemo;

  String? get lastError => _lastError;

  /// Per-field messages from the backend validator, e.g. `{ email: '…' }`.
  Map<String, String> get fieldErrors => _fieldErrors;

  /// Picked on the launch role-selection screen.
  void selectRole(UserRole role) {
    _selectedRole = role;
    _clearErrors();
    notifyListeners();
  }

  /// Called once at startup: revives a session if the stored token still works.
  Future<void> restoreSession() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString(_tokenKey);

    if (token != null) {
      final result = await _auth.profile(token);
      if (result.ok) {
        _apply(result);
      } else {
        // The token is stale — drop it rather than retrying forever.
        await prefs.remove(_tokenKey);
      }
    }

    _restoring = false;
    notifyListeners();
  }

  Future<bool> signIn({required String email, required String password}) {
    return _run(() => _auth.signIn(email: email, password: password));
  }

  Future<bool> signUp({
    required String fullName,
    required String email,
    required String password,
  }) {
    final role = _selectedRole ?? UserRole.patient;
    return _run(() => _auth.signUp(
          fullName: fullName,
          email: email,
          password: password,
          role: role,
        ));
  }

  Future<void> signOut() async {
    _user = null;
    _token = null;
    _isDemo = false;
    _clearErrors();
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_tokenKey);
    notifyListeners();
  }

  /// Clears a field's error as soon as the user edits it, so a stale message
  /// never sits under an input the user has already corrected.
  void clearFieldError(String field) {
    if (!_fieldErrors.containsKey(field)) return;
    _fieldErrors = {..._fieldErrors}..remove(field);
    notifyListeners();
  }

  Future<bool> _run(Future<AuthResult> Function() action) async {
    _busy = true;
    _clearErrors();
    notifyListeners();

    final result = await action();

    _busy = false;
    if (result.ok) {
      _apply(result);
      await _persistToken(result.token);
    } else {
      _lastError = result.error;
      _fieldErrors = result.fieldErrors;
    }
    notifyListeners();
    return result.ok;
  }

  void _apply(AuthResult result) {
    _user = result.user;
    _token = result.token;
    _isDemo = result.isDemo;
    // The server's role is the record of truth — it overrides whatever was
    // picked on the launch screen, so the UI can never outrank the backend.
    _selectedRole = result.user!.role;
    _clearErrors();
  }

  Future<void> _persistToken(String? token) async {
    if (token == null) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_tokenKey, token);
  }

  void _clearErrors() {
    _lastError = null;
    _fieldErrors = const {};
  }
}
