
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class NalarUser {
  final String uid;
  final String nama;
  final String email;
  final String role;
  final String kelas;

  const NalarUser({
    required this.uid,
    required this.nama,
    required this.email,
    required this.role,
    this.kelas = '',
  });
}

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  User? get currentUser => _auth.currentUser;

  Stream<User?> get authStateChanges => _auth.authStateChanges();

  Future<NalarUser> login({
    required String email,
    required String password,
  }) async {
    try {
      final credential = await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );

      final firebaseUser = credential.user;

      if (firebaseUser == null) {
        throw Exception('Pengguna tidak ditemukan.');
      }

      final snapshot = await _firestore
          .collection('users')
          .doc(firebaseUser.uid)
          .get();

      if (!snapshot.exists || snapshot.data() == null) {
        await _auth.signOut();
        throw Exception('Data pengguna tidak ditemukan di database.');
      }

      final data = snapshot.data()!;

      final role = (data['role'] ?? '').toString().toLowerCase();
      final aktif = data['aktif'] == true;

      if (!aktif) {
        await _auth.signOut();
        throw Exception('Akun kamu belum aktif.');
      }

      if (role != 'guru' && role != 'siswa') {
        await _auth.signOut();
        throw Exception('Role akun tidak valid.');
      }

      return NalarUser(
        uid: firebaseUser.uid,
        nama: (data['nama'] ?? 'Pengguna NALAR').toString(),
        email: firebaseUser.email ?? email.trim(),
        role: role,
        kelas: (data['kelas'] ?? '').toString(),
      );
    } on FirebaseAuthException catch (e) {
      throw Exception(_authErrorMessage(e.code));
    }
  }

  Future<void> logout() async {
    await _auth.signOut();
  }

  String _authErrorMessage(String code) {
    switch (code) {
      case 'invalid-credential':
      case 'wrong-password':
      case 'user-not-found':
        return 'Email atau password salah.';
      case 'invalid-email':
        return 'Format email tidak valid.';
      case 'user-disabled':
        return 'Akun ini telah dinonaktifkan.';
      case 'too-many-requests':
        return 'Terlalu banyak percobaan. Coba lagi nanti.';
      case 'network-request-failed':
        return 'Tidak dapat terhubung ke internet.';
      case 'operation-not-allowed':
        return 'Login email/password belum diaktifkan di Firebase.';
      default:
        return 'Login gagal. Silakan coba kembali.';
    }
  }
}

