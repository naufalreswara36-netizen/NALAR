import 'teacher_scores_screen.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import 'manage_assignments_screen.dart';
import 'manage_borrowings_screen.dart';
import 'manage_learning_content_screen.dart';
import 'manage_materials_screen.dart';
import 'manage_videos_screen.dart';

class TeacherDashboardScreen extends StatelessWidget {
  const TeacherDashboardScreen({
    super.key,
    required this.nama,
  });

  final String nama;

  @override
  Widget build(BuildContext context) {
    final menu = [
      {
        'judul': 'Kelola Materi',
        'deskripsi': 'Tambah dan atur materi pembelajaran.',
        'ikon': Icons.menu_book_rounded,
        'warna': const Color(0xFF356AE6),
      },
      {
        'judul': 'Video Pembelajaran',
        'deskripsi': 'Kelola video per modul untuk siswa.',
        'ikon': Icons.play_circle_fill_rounded,
        'warna': const Color(0xFFE85D75),
      },
      {
        'judul': 'Kuis',
        'deskripsi': 'Buat, kelola, dan publikasikan soal kuis dari setiap materi.',
        'ikon': Icons.quiz_rounded,
        'warna': const Color(0xFFE69A35),
      },
      {
        'judul': 'Peminjaman Alat Laboratorium',
        'deskripsi': 'Setujui atau tolak peminjaman alat dari siswa.',
        'ikon': Icons.inventory_2_rounded,
        'warna': const Color(0xFF249B83),
      },
      {
        'judul': 'Nilai dan Progres',
        'deskripsi': 'Pantau hasil belajar siswa.',
        'ikon': Icons.bar_chart_rounded,
        'warna': const Color(0xFF5271A8),
      },
    ];

    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FB),
      appBar: AppBar(
        title: const Text(
          'NALAR - Guru',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        actions: [
          IconButton(
            tooltip: 'Keluar',
            onPressed: () async {
              await FirebaseAuth.instance.signOut();
            },
            icon: const Icon(Icons.logout_rounded),
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Container(
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [
                    Color(0xFFFF765F),
                    Color(0xFFFF5B4D),
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(22),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'DASHBOARD GURU',
                    style: TextStyle(
                      color: Colors.white70,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1.2,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Halo, $nama!',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 25,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Kelola pembelajaran dan bantu siswa belajar lebih terarah.',
                    style: TextStyle(
                      color: Colors.white,
                      height: 1.5,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 26),
            const Text(
              'Menu Pembelajaran',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Color(0xFF263247),
              ),
            ),
            const SizedBox(height: 14),
            ...menu.map((item) {
              final color = item['warna'] as Color;
              final icon = item['ikon'] as IconData;

              return Card(
                margin: const EdgeInsets.only(bottom: 12),
                elevation: 0,
                color: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                  side: const BorderSide(
                    color: Color(0xFFE9EDF4),
                  ),
                ),
                child: ListTile(
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 10,
                  ),
                  leading: Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(
                      icon,
                      color: color,
                      size: 27,
                    ),
                  ),
                  title: Text(
                    item['judul'] as String,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                    ),
                  ),
                  subtitle: Padding(
                    padding: const EdgeInsets.only(top: 5),
                    child: Text(item['deskripsi'] as String),
                  ),
                  trailing: const Icon(
                    Icons.arrow_forward_ios_rounded,
                    size: 16,
                    color: Colors.grey,
                  ),
                  onTap: () {
                    _openMenu(
                      context,
                      item['judul'] as String,
                    );
                  },
                ),
              );
            }),
          ],
        ),
      ),
    );
  }

  void _openMenu(BuildContext context, String menu) {
    if (menu == 'Kelola Materi') {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => const ManageMaterialsScreen(),
        ),
      );
      return;
    }

    if (menu == 'Video Pembelajaran') {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => const ManageVideosScreen(),
        ),
      );
      return;
    }

    // Menu Kuis menggunakan sistem pengelolaan soal
    // yang sebelumnya berada di menu Tugas Siswa.
    if (menu == 'Kuis') {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => const ManageAssignmentsScreen(),
        ),
      );
      return;
    }

    if (menu == 'Peminjaman Alat Laboratorium') {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => const ManageBorrowingsScreen(),
        ),
      );
      return;
    }

    final config = <String, Map<String, dynamic>>{};

    if (menu == 'Nilai dan Progres') {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => const TeacherScoresScreen(),
        ),
      );
      return;
    }

    final item = config[menu];

    if (item == null) return;

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ManageLearningContentScreen(
          title: menu,
          collectionName: item['collection'] as String,
          contentLabel: item['contentLabel'] as String,
          icon: item['icon'] as IconData,
          urlLabel: item['urlLabel'] as String?,
        ),
      ),
    );
  }
}