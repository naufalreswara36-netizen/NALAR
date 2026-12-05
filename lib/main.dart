import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';

import 'firebase_options.dart';
import 'app.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  // Penyimpanan lokal dan provider dibuat per akun di AuthGate,
  // supaya data tiap pengguna terpisah.
  runApp(const NalarApp());
}
