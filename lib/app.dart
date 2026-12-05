
import 'package:flutter/material.dart';

import 'core/theme/nalar_theme.dart';
import 'features/auth/auth_gate.dart';

class NalarApp extends StatelessWidget {
  const NalarApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'NALAR',
      debugShowCheckedModeBanner: false,
      theme: NalarTheme.lightTheme,
      home: const AuthGate(),
    );
  }
}
