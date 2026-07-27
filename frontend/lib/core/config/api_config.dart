import 'package:flutter/foundation.dart';

/// Where the Flutter client looks for the Node/Express backend.
///
/// The correct host depends on where the app is running, and getting this wrong
/// is the single most common reason a working backend looks "down":
///
///   * Android emulator — `localhost` is the *emulator's* own loopback, so the
///     host machine is reached at the special alias `10.0.2.2`.
///   * Web / desktop     — the browser and the server share a loopback, so
///     `localhost` is correct.
///   * Physical device   — neither works; pass your machine's LAN IP with
///     `--dart-define=API_BASE_URL=http://192.168.x.x:4000`.
///
/// Resolving this automatically means nobody has to remember it.
class ApiConfig {
  ApiConfig._();

  static const String _override = String.fromEnvironment('API_BASE_URL');

  /// Port the backend listens on (see backend/.env → PORT).
  static const int backendPort = 4000;

  static String get baseUrl {
    if (_override.isNotEmpty) return _override;
    if (kIsWeb) return 'http://localhost:$backendPort';
    return defaultTargetPlatform == TargetPlatform.android
        ? 'http://10.0.2.2:$backendPort'
        : 'http://localhost:$backendPort';
  }

  /// How long to wait before treating the backend as unreachable.
  static const Duration timeout = Duration(seconds: 10);

  /// Offline demo mode. **Off by default, on purpose.**
  ///
  /// When enabled with `--dart-define=DEMO_MODE=true`, auth calls fall back to
  /// a local stub so the UI can be demonstrated with no server. It is opt-in
  /// because a care app must never *silently* pretend a sign-in succeeded —
  /// that would hide a real outage behind a working-looking screen.
  static const bool demoMode = bool.fromEnvironment('DEMO_MODE');
}
