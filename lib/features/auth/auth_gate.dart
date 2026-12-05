
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../../data/local/nalar_storage.dart';
import '../../data/models/user_profile.dart';
import '../../providers/app_provider.dart';
import '../../providers/ai_assistant_provider.dart';

import '../teacher/teacher_dashboard_screen.dart';
import '../student/student_dashboard_screen.dart';
import 'login_screen.dart';

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, authSnapshot) {
        if (authSnapshot.connectionState ==
            ConnectionState.waiting) {
          return const _LoadingScreen();
        }

        final user = authSnapshot.data;

        if (user == null) {
          return const LoginScreen();
        }

        return StreamBuilder<
            DocumentSnapshot<Map<String, dynamic>>>(
          stream: FirebaseFirestore.instance
              .collection('users')
              .doc(user.uid)
              .snapshots(),
          builder: (context, profileSnapshot) {
            if (profileSnapshot.connectionState ==
                ConnectionState.waiting) {
              return const _LoadingScreen();
            }

            if (profileSnapshot.hasError) {
              return _MessageScreen(
                message:
                'Gagal mengambil profil akun. Periksa koneksi internet.',
                onRetry: () =>
                    FirebaseAuth.instance.signOut(),
              );
            }

            if (!profileSnapshot.hasData ||
                !profileSnapshot.data!.exists) {
              return _MessageScreen(
                message:
                'Profil akun tidak ditemukan. Silakan hubungi admin.',
                onRetry: () =>
                    FirebaseAuth.instance.signOut(),
              );
            }

            final data = profileSnapshot.data!.data()!;
            final role = data['role'];
            final aktif = data['aktif'];

            if (aktif != true) {
              return _MessageScreen(
                message:
                'Akun kamu belum aktif. Silakan hubungi admin.',
                onRetry: () =>
                    FirebaseAuth.instance.signOut(),
              );
            }

            if (role != 'guru' && role != 'siswa') {
              return _MessageScreen(
                message:
                'Role akun tidak dikenali. Silakan hubungi admin.',
                onRetry: () =>
                    FirebaseAuth.instance.signOut(),
              );
            }

            return _AuthenticatedSession(
              key: ValueKey(user.uid),
              user: user,
              profileData: data,
              role: role as String,
            );
          },
        );
      },
    );
  }
}

class _AuthenticatedSession extends StatefulWidget {
  final User user;
  final Map<String, dynamic> profileData;
  final String role;

  const _AuthenticatedSession({
    super.key,
    required this.user,
    required this.profileData,
    required this.role,
  });

  @override
  State<_AuthenticatedSession> createState() =>
      _AuthenticatedSessionState();
}

class _AuthenticatedSessionState
    extends State<_AuthenticatedSession> {
  late Future<void> _initFuture;

  final GlobalKey<NavigatorState> _sessionNavigatorKey =
  GlobalKey<NavigatorState>();

  NalarStorage? _storage;
  AppProvider? _appProvider;
  AIAssistantProvider? _aiProvider;

  @override
  void initState() {
    super.initState();
    _initFuture = _initializeSession();
  }

  Future<void> _initializeSession() async {
    final storage = await NalarStorage.init(
      userId: widget.user.uid,
    );

    _storage = storage;

    final data = widget.profileData;

    final profile = UserProfile(
      name: data['nama'] as String? ??
          widget.user.displayName ??
          'Pengguna NALAR',
      studentClass: data['kelas'] as String? ?? '',
      email: data['email'] as String? ??
          widget.user.email ??
          '',
      bio: data['bio'] as String? ??
          (widget.role == 'guru'
              ? 'Guru NALAR'
              : 'Siswa Teknologi Jaringan Komputer dan Telekomunikasi.'),
      avatar: data['avatar'] as String? ?? 'default',
    );

    await storage.saveUserProfile(profile);

    _appProvider = AppProvider(
      storage,
      enableCloudSync: widget.role == 'siswa',
    );

    _aiProvider = AIAssistantProvider(storage);
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<void>(
      future: _initFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState ==
            ConnectionState.waiting) {
          return const _LoadingScreen();
        }

        if (snapshot.hasError ||
            _storage == null ||
            _appProvider == null ||
            _aiProvider == null) {
          return _MessageScreen(
            message:
            'Gagal memuat penyimpanan akun. Silakan coba kembali.',
            onRetry: () {
              setState(() {
                _initFuture = _initializeSession();
              });
            },
          );
        }

        return MultiProvider(
          providers: [
            ChangeNotifierProvider<AppProvider>.value(
              value: _appProvider!,
            ),
            ChangeNotifierProvider<AIAssistantProvider>.value(
              value: _aiProvider!,
            ),
          ],
          child: Navigator(
            key: _sessionNavigatorKey,
            onGenerateRoute: (settings) {
              return MaterialPageRoute(
                settings: settings,
                builder: (context) {
                  if (widget.role == 'guru') {
                    return TeacherDashboardScreen(
                      nama:
                      widget.profileData['nama'] as String? ??
                          'Guru',
                    );
                  }

                  return const StudentDashboardScreen();
                },
              );
            },
          ),
        );
      },
    );
  }
}

class _LoadingScreen extends StatelessWidget {
  const _LoadingScreen();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(
        child: CircularProgressIndicator(),
      ),
    );
  }
}

class _MessageScreen extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const _MessageScreen({
    required this.message,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.info_outline,
                size: 48,
                color: Colors.orange,
              ),
              const SizedBox(height: 16),
              Text(
                message,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 20),
              FilledButton(
                onPressed: onRetry,
                child: const Text(
                  'Kembali ke halaman login',
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
