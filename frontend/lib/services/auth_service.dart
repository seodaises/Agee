import '../core/config/api_config.dart';
import '../core/network/api_client.dart';
import '../core/network/api_exception.dart';
import '../models/app_user.dart';
import '../models/user_role.dart';

/// Talks to `/api/auth` on the Node/Express backend.
///
/// Returns an [AuthResult] rather than throwing, because "wrong password" is a
/// normal outcome of signing in, not an exceptional one — the controller should
/// not need a try/catch to handle the everyday case.
class AuthService {
  AuthService({ApiClient? client}) : _api = client ?? ApiClient();

  final ApiClient _api;

  Future<AuthResult> signIn({required String email, required String password}) {
    return _call(
      () => _api.post('/api/auth/login', {'email': email, 'password': password}),
      demo: () => _demoUser(email, UserRole.patient),
    );
  }

  Future<AuthResult> signUp({
    required String fullName,
    required String email,
    required String password,
    required UserRole role,
  }) {
    return _call(
      () => _api.post('/api/auth/register', {
        'fullName': fullName,
        'email': email,
        'password': password,
        'role': role.wireName,
      }),
      demo: () => _demoUser(email, role, fullName: fullName),
    );
  }

  /// Re-reads the signed-in user from the server — used to validate a stored
  /// token on launch, so a revoked or expired session is caught immediately.
  Future<AuthResult> profile(String token) {
    return _call(
      () => _api.get('/api/auth/me', token: token),
      demo: () => const AuthResult.failure('Demo mode has no stored session.'),
      tokenIfMissing: token,
    );
  }

  Future<AuthResult> _call(
    Future<Map<String, dynamic>> Function() request, {
    required AuthResult Function() demo,
    String? tokenIfMissing,
  }) async {
    try {
      final json = await request();
      return AuthResult.success(
        AppUser.fromJson(json['user'] as Map<String, dynamic>),
        json['token'] as String? ?? tokenIfMissing,
      );
    } on ApiException catch (e) {
      // Demo mode only ever substitutes for an *unreachable* server. A real 401
      // or 409 from a live backend is always reported exactly as it came.
      if (ApiConfig.demoMode && e.isOffline) return demo();
      return AuthResult.failure(e.message, fieldErrors: e.fieldErrors);
    }
  }

  AuthResult _demoUser(String email, UserRole role, {String? fullName}) {
    return AuthResult.success(
      AppUser(
        id: 'demo-${email.hashCode.abs()}',
        fullName: fullName ?? _nameFromEmail(email),
        email: email,
        role: role,
      ),
      'demo-token',
      isDemo: true,
    );
  }

  String _nameFromEmail(String email) {
    final handle = email.split('@').first.replaceAll(RegExp(r'[._]'), ' ');
    return handle
        .split(' ')
        .where((word) => word.isNotEmpty)
        .map((word) => word[0].toUpperCase() + word.substring(1))
        .join(' ');
  }
}

/// The outcome of an auth call: a session, or a message plus any per-field
/// errors the backend reported.
class AuthResult {
  final AppUser? user;
  final String? token;
  final String? error;
  final Map<String, String> fieldErrors;
  final bool isDemo;

  const AuthResult.success(this.user, this.token, {this.isDemo = false})
      : error = null,
        fieldErrors = const {};

  const AuthResult.failure(this.error, {this.fieldErrors = const {}})
      : user = null,
        token = null,
        isDemo = false;

  bool get ok => error == null && user != null;
}
