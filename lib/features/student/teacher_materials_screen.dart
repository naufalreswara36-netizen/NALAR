import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../data/materials_sort.dart';
import 'material_quiz_screen.dart';

/// Daftar materi yang diterbitkan guru (tab "Modul" siswa).
class TeacherMaterialsScreen extends StatelessWidget {
  const TeacherMaterialsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Materi & Tugas dari Guru')),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        // Tanpa orderBy supaya tidak butuh composite index; diurutkan di bawah.
        stream: FirebaseFirestore.instance
            .collection('materials')
            .where('published', isEqualTo: true)
            .snapshots(),
        builder: (context, snap) {
          if (snap.hasError) {
            return const Center(child: Text('Materi gagal dimuat.'));
          }
          if (!snap.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final docs = sortMaterials(snap.data!.docs);
          if (docs.isEmpty) {
            return const Center(child: Text('Belum ada materi dari guru.'));
          }
          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: docs.length,
            itemBuilder: (context, i) {
              final data = docs[i].data();
              return Card(
                child: ListTile(
                  leading: const Icon(Icons.menu_book_rounded),
                  title: Text(data['title'] ?? 'Tanpa judul'),
                  subtitle: Text(data['description'] ?? '',
                      maxLines: 2, overflow: TextOverflow.ellipsis),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => _MaterialDetail(doc: docs[i]),
                    ),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}

/// Tiga materi teratas untuk ditampilkan di Beranda siswa.
class LatestMaterialsSection extends StatelessWidget {
  const LatestMaterialsSection({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('materials')
          .where('published', isEqualTo: true)
          .snapshots(),
      builder: (context, snap) {
        if (snap.hasError) return const Text('Materi gagal dimuat.');
        if (!snap.hasData) return const SizedBox.shrink();
        final docs = sortMaterials(snap.data!.docs).take(3).toList();
        if (docs.isEmpty) return const Text('Belum ada materi dari guru.');
        return Column(
          children: [
            for (final d in docs)
              Card(
                child: ListTile(
                  leading: const Icon(Icons.menu_book_rounded),
                  title: Text(d.data()['title'] ?? 'Tanpa judul'),
                  subtitle: Text(d.data()['description'] ?? '',
                      maxLines: 1, overflow: TextOverflow.ellipsis),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => _MaterialDetail(doc: d),
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _MaterialDetail extends StatelessWidget {
  const _MaterialDetail({required this.doc});
  final QueryDocumentSnapshot<Map<String, dynamic>> doc;

  @override
  Widget build(BuildContext context) {
    final d = doc.data();
    final title = (d['title'] ?? 'Materi').toString();
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(d['content'] ?? ''),
          _QuizSection(materialId: doc.id, materialTitle: title),
        ],
      ),
    );
  }
}

/// Muncul di bawah materi kalau guru sudah menerbitkan tugas pilihan ganda.
class _QuizSection extends StatelessWidget {
  const _QuizSection({required this.materialId, required this.materialTitle});

  final String materialId;
  final String materialTitle;

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    final materialRef =
    FirebaseFirestore.instance.collection('materials').doc(materialId);

    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: materialRef.snapshots(),
      builder: (context, matSnap) {
        if (matSnap.hasError || !matSnap.hasData) {
          return const SizedBox.shrink();
        }
        final quizPublished = matSnap.data!.data()?['quizPublished'] == true;

        if (!quizPublished) {
          return Padding(
            padding: const EdgeInsets.only(top: 24),
            child: Text(
              'Belum ada tugas pilihan ganda untuk materi ini.',
              style: TextStyle(color: Colors.grey.shade600),
            ),
          );
        }

        return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
          stream: uid == null
              ? const Stream.empty()
              : materialRef.collection('results').doc(uid).snapshots(),
          builder: (context, resSnap) {
            final result = resSnap.data?.data();
            final hasResult = result != null;

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Divider(height: 40),
                Text(
                  'Tugas Pilihan Ganda',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 6),
                const Text('Kerjakan setelah selesai membaca materi di atas.'),
                if (hasResult) ...[
                  const SizedBox(height: 10),
                  Text(
                    'Nilai terakhirmu: ${result['score'] ?? 0} '
                        '(${result['correct'] ?? 0}/${result['total'] ?? 0} benar)',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      color: Color(0xFFFF5B4D),
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFFFF5B4D),
                  ),
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => MaterialQuizScreen(
                        materialId: materialId,
                        materialTitle: materialTitle,
                      ),
                    ),
                  ),
                  icon: const Icon(Icons.edit_note_rounded),
                  label: Text(hasResult ? 'Kerjakan Ulang' : 'Kerjakan Tugas'),
                ),
              ],
            );
          },
        );
      },
    );
  }
}