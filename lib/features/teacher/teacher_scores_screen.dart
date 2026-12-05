
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../data/materials_sort.dart';
import 'manage_assignments_screen.dart';

class TeacherScoresScreen extends StatelessWidget {
  const TeacherScoresScreen({super.key});

  static const Color accent = Color(0xFFFF5B4D);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FB),
      appBar: AppBar(
        title: const Text(
          'Nilai dan Progres',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
      ),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance
            .collection('materials')
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'Data modul gagal dimuat. Periksa koneksi dan aturan Firestore.',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }

          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          // Menggunakan pengurutan modul yang sudah tersedia
          // di project NALAR.
          final materials = sortMaterials(
            snapshot.data?.docs ?? [],
          );

          if (materials.isEmpty) {
            return const Center(
              child: Text('Belum ada materi pembelajaran.'),
            );
          }

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [
                      Color(0xFFFF765F),
                      Color(0xFFFF5B4D),
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'PEMANTAUAN HASIL BELAJAR',
                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1,
                      ),
                    ),
                    SizedBox(height: 9),
                    Text(
                      'Nilai Siswa',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 23,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(height: 5),
                    Text(
                      'Pilih modul untuk melihat rata-rata nilai dan hasil kuis setiap siswa.',
                      style: TextStyle(
                        color: Colors.white,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 22),
              const Text(
                'Daftar Modul',
                style: TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFFFF5B4D),
                ),
              ),
              const SizedBox(height: 12),

              for (int index = 0; index < materials.length; index++)
                _MaterialScoreCard(
                  materialId: materials[index].id,
                  title: materials[index].data()['title'] as String? ??
                      'Tanpa judul',
                  moduleNumber: index + 1,
                ),
            ],
          );
        },
      ),
    );
  }
}

class _MaterialScoreCard extends StatelessWidget {
  const _MaterialScoreCard({
    required this.materialId,
    required this.title,
    required this.moduleNumber,
  });

  final String materialId;
  final String title;
  final int moduleNumber;

  @override
  Widget build(BuildContext context) {
    final resultsReference = FirebaseFirestore.instance
        .collection('materials')
        .doc(materialId)
        .collection('results');

    return Card(
      color: Colors.white,
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(
          color: Color(0xFFE9EDF4),
        ),
      ),
      child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: resultsReference.snapshots(),
        builder: (context, snapshot) {
          final students = snapshot.data?.docs ?? [];

          final totalStudents = students.length;

          final average = totalStudents == 0
              ? 0.0
              : students.fold<double>(
            0,
                (sum, doc) {
              final score =
                  (doc.data()['score'] as num?)?.toDouble() ?? 0;
              return sum + score;
            },
          ) /
              totalStudents;

          return ListTile(
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 12,
            ),
            leading: InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: () => _openResults(context),
              child: Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: const Color(0xFFE9F0FF),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(
                  Icons.menu_book_rounded,
                  color: Color(0xFFFF5B4D),
                  size: 27,
                ),
              ),
            ),
            title: Text(
              title,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 15,
              ),
            ),
            subtitle: Padding(
              padding: const EdgeInsets.only(top: 6),
              child: snapshot.connectionState == ConnectionState.waiting
                  ? const Text('Memuat hasil kuis...')
                  : Text(
                totalStudents == 0
                    ? 'Belum ada siswa yang mengerjakan'
                    : '$totalStudents siswa sudah mengerjakan',
                style: const TextStyle(
                  color: Colors.black54,
                  fontSize: 12,
                ),
              ),
            ),
            trailing: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                if (snapshot.connectionState != ConnectionState.waiting &&
                    totalStudents > 0)
                  Text(
                    average.toStringAsFixed(1),
                    style: const TextStyle(
                      color: Color(0xFFFF5B4D),
                      fontWeight: FontWeight.bold,
                      fontSize: 19,
                    ),
                  )
                else
                  const Icon(
                    Icons.bar_chart_rounded,
                    color: Color(0xFFFF5B4D),
                    size: 25,
                  ),
                const SizedBox(height: 2),
                const Text(
                  'Rata-rata',
                  style: TextStyle(
                    fontSize: 10,
                    color: Colors.black54,
                  ),
                ),
              ],
            ),
            onTap: () => _openResults(context),
          );
        },
      ),
    );
  }

  void _openResults(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => AssignmentResultsScreen(
          materialId: materialId,
          materialTitle: title,
        ),
      ),
    );
  }
}
