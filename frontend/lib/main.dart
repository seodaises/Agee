import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'app.dart';
import 'controllers/session_controller.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();

  // The controller is created once and revives any stored session immediately,
  // so a returning user is not sent back through a launch screen they have
  // already completed.
  final session = SessionController()..restoreSession();

  runApp(
    ChangeNotifierProvider.value(
      value: session,
      child: const AgeeApp(),
    ),
  );
}
