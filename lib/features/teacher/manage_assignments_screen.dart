import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../data/materials_sort.dart';
import '../student/material_quiz_screen.dart';

const Color _accent = Color(0xFFFF5B4D);

CollectionReference<Map<String, dynamic>> _questionsOf(String materialId) =>
    FirebaseFirestore.instance
        .collection('materials')
        .doc(materialId)
        .collection('questions');

String _formatDate(Timestamp? ts) {
  if (ts == null) return '-';
  final d = ts.toDate();
  String two(int n) => n.toString().padLeft(2, '0');
  return '${two(d.day)}/${two(d.month)}/${d.year} ${two(d.hour)}:${two(d.minute)}';
}

// ---------------------------------------------------------------------------
// 1. DAFTAR MATERI -> TUGAS PILIHAN GANDA
// ---------------------------------------------------------------------------
class ManageAssignmentsScreen extends StatelessWidget {
  const ManageAssignmentsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FB),
      appBar: AppBar(
        title: const Text('Kuis'),
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
      ),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance.collection('materials').snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'Data gagal dimuat. Periksa koneksi dan aturan Firestore.',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          final materials = sortMaterials(snapshot.data?.docs ?? []);

          if (materials.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'Belum ada materi. Tambahkan materi di menu Kelola Materi, '
                      'lalu judulnya otomatis muncul di sini.',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
            itemCount: materials.length,
            itemBuilder: (context, index) {
              final doc = materials[index];
              final data = doc.data();
              final title = data['title'] as String? ?? 'Tanpa judul';
              final quizPublished = data['quizPublished'] == true;
              final materialPublished = data['published'] == true;

              return Card(
                color: Colors.white,
                elevation: 0,
                margin: const EdgeInsets.only(bottom: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                  side: const BorderSide(color: Color(0xFFE9EDF4)),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const CircleAvatar(
                            backgroundColor: Color(0xFFFFF1DE),
                            child: Icon(
                              Icons.assignment_rounded,
                              color: Color(0xFFE69A35),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  title,
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                _QuestionCount(materialId: doc.id),
                                const SizedBox(height: 4),
                                Text(
                                  quizPublished
                                      ? 'Tugas dipublikasikan'
                                      : 'Tugas masih draf',
                                  style: TextStyle(
                                    color: quizPublished
                                        ? Colors.green
                                        : Colors.orange.shade800,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                if (!materialPublished)
                                  Padding(
                                    padding: const EdgeInsets.only(top: 4),
                                    child: Text(
                                      'Materi masih draf, siswa belum bisa melihatnya.',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: Colors.grey.shade600,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const Divider(height: 24),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          FilledButton.tonalIcon(
                            onPressed: () => showQuestionForm(
                              context,
                              materialId: doc.id,
                            ),
                            icon: const Icon(Icons.add),
                            label: const Text('Tambah Soal'),
                          ),
                          OutlinedButton.icon(
                            onPressed: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => ManageQuestionsScreen(
                                  materialId: doc.id,
                                  materialTitle: title,
                                ),
                              ),
                            ),
                            icon: const Icon(Icons.list_alt_rounded),
                            label: const Text('Kelola Soal'),
                          ),
                          OutlinedButton.icon(
                            onPressed: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => MaterialQuizScreen(
                                  materialId: doc.id,
                                  materialTitle: title,
                                  preview: true,
                                ),
                              ),
                            ),
                            icon: const Icon(Icons.visibility_outlined),
                            label: const Text('Preview'),
                          ),
                          OutlinedButton.icon(
                            onPressed: () => _toggleQuizPublished(
                              context,
                              doc.id,
                              quizPublished,
                            ),
                            icon: Icon(
                              quizPublished
                                  ? Icons.unpublished_outlined
                                  : Icons.publish_outlined,
                            ),
                            label: Text(
                              quizPublished ? 'Jadikan Draf' : 'Terbitkan',
                            ),
                          ),
                          OutlinedButton.icon(
                            onPressed: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => AssignmentResultsScreen(
                                  materialId: doc.id,
                                  materialTitle: title,
                                ),
                              ),
                            ),
                            icon: const Icon(Icons.bar_chart_rounded),
                            label: const Text('Hasil'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }

  Future<void> _toggleQuizPublished(
      BuildContext context,
      String materialId,
      bool current,
      ) async {
    try {
      if (!current) {
        final any = await _questionsOf(materialId).limit(1).get();
        if (any.docs.isEmpty) {
          if (context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Tambahkan minimal 1 soal sebelum menerbitkan.'),
              ),
            );
          }
          return;
        }
      }

      await FirebaseFirestore.instance
          .collection('materials')
          .doc(materialId)
          .update({
        'quizPublished': !current,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              current
                  ? 'Tugas dijadikan draf.'
                  : 'Tugas dipublikasikan ke siswa.',
            ),
          ),
        );
      }
    } on FirebaseException catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal: ${e.message ?? e.code}')),
        );
      }
    }
  }
}

class _QuestionCount extends StatelessWidget {
  const _QuestionCount({required this.materialId});
  final String materialId;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: _questionsOf(materialId).snapshots(),
      builder: (context, snap) {
        final n = snap.data?.docs.length;
        return Text(
          n == null ? 'Memuat soal...' : '$n soal pilihan ganda',
          style: const TextStyle(
            fontWeight: FontWeight.w600,
            color: _accent,
          ),
        );
      },
    );
  }
}

// ---------------------------------------------------------------------------
// 2. DAFTAR SOAL PER MATERI
// ---------------------------------------------------------------------------
class ManageQuestionsScreen extends StatelessWidget {
  const ManageQuestionsScreen({
    super.key,
    required this.materialId,
    required this.materialTitle,
  });

  final String materialId;
  final String materialTitle;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FB),
      appBar: AppBar(
        title: Text(materialTitle, overflow: TextOverflow.ellipsis),
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => showQuestionForm(context, materialId: materialId),
        icon: const Icon(Icons.add),
        label: const Text('Tambah Soal'),
        backgroundColor: _accent,
        foregroundColor: Colors.white,
      ),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: _questionsOf(materialId).snapshots(),
        builder: (context, snap) {
          if (snap.hasError) {
            return const Center(child: Text('Soal gagal dimuat.'));
          }
          if (!snap.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final docs = snap.data!.docs.toList()
            ..sort((a, b) {
              final oa = (a.data()['order'] as num?) ?? 0;
              final ob = (b.data()['order'] as num?) ?? 0;
              return oa.compareTo(ob);
            });

          if (docs.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'Belum ada soal. Tekan tombol Tambah Soal.',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
            itemCount: docs.length,
            itemBuilder: (context, i) {
              final doc = docs[i];
              final d = doc.data();
              final options = List<String>.from(d['options'] ?? const []);
              final correct = (d['correctIndex'] as num?)?.toInt() ?? -1;

              return Card(
                color: Colors.white,
                elevation: 0,
                margin: const EdgeInsets.only(bottom: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                  side: const BorderSide(color: Color(0xFFE9EDF4)),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${i + 1}. ${d['question'] ?? ''}',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                        ),
                      ),
                      const SizedBox(height: 8),
                      for (var j = 0; j < options.length; j++)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 4),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Icon(
                                j == correct
                                    ? Icons.check_circle
                                    : Icons.circle_outlined,
                                size: 18,
                                color: j == correct
                                    ? Colors.green
                                    : Colors.grey,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  '${String.fromCharCode(65 + j)}. ${options[j]}',
                                  style: TextStyle(
                                    fontWeight: j == correct
                                        ? FontWeight.w700
                                        : FontWeight.normal,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      const Divider(height: 20),
                      Wrap(
                        spacing: 8,
                        children: [
                          FilledButton.tonalIcon(
                            onPressed: () => showQuestionForm(
                              context,
                              materialId: materialId,
                              questionId: doc.id,
                              initial: d,
                            ),
                            icon: const Icon(Icons.edit_outlined),
                            label: const Text('Edit'),
                          ),
                          OutlinedButton.icon(
                            onPressed: () => _delete(context, doc.id),
                            icon: const Icon(
                              Icons.delete_outline,
                              color: Colors.red,
                            ),
                            label: const Text(
                              'Hapus',
                              style: TextStyle(color: Colors.red),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }

  Future<void> _delete(BuildContext context, String questionId) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hapus soal?'),
        content: const Text('Soal ini akan dihapus permanen.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;

    try {
      await _questionsOf(materialId).doc(questionId).delete();
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Soal dihapus.')),
        );
      }
    } on FirebaseException catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal menghapus: ${e.message ?? e.code}')),
        );
      }
    }
  }
}

// ---------------------------------------------------------------------------
// 3. FORM TAMBAH / EDIT SOAL
// ---------------------------------------------------------------------------
Future<void> showQuestionForm(
    BuildContext context, {
      required String materialId,
      String? questionId,
      Map<String, dynamic>? initial,
    }) async {
  final initOptions = List<String>.from(initial?['options'] ?? const []);
  String opt(int i) => i < initOptions.length ? initOptions[i] : '';

  final questionC = TextEditingController(text: initial?['question'] ?? '');
  final optionCs = List<TextEditingController>.generate(
    4,
        (i) => TextEditingController(text: opt(i)),
  );
  int correct = (initial?['correctIndex'] as num?)?.toInt() ?? -1;
  String? error;
  bool saving = false;

  final saved = await showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (dialogContext) {
      return StatefulBuilder(
        builder: (context, setStateDialog) {
          return AlertDialog(
            title: Text(questionId == null ? 'Tambah Soal' : 'Edit Soal'),
            content: SingleChildScrollView(
              child: SizedBox(
                width: 500,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TextField(
                      controller: questionC,
                      maxLines: 3,
                      decoration: const InputDecoration(
                        labelText: 'Pertanyaan',
                        border: OutlineInputBorder(),
                        alignLabelWithHint: true,
                      ),
                    ),
                    const SizedBox(height: 12),
                    for (var i = 0; i < 4; i++) ...[
                      TextField(
                        controller: optionCs[i],
                        decoration: InputDecoration(
                          labelText: 'Pilihan ${String.fromCharCode(65 + i)}',
                          border: const OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 10),
                    ],
                    const Text(
                      'Jawaban benar:',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 8,
                      children: [
                        for (var i = 0; i < 4; i++)
                          ChoiceChip(
                            label: Text(String.fromCharCode(65 + i)),
                            selected: correct == i,
                            selectedColor: const Color(0xFFFFD9D4),
                            onSelected: (_) =>
                                setStateDialog(() => correct = i),
                          ),
                      ],
                    ),
                    if (error != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 10),
                        child: Text(
                          error!,
                          style: const TextStyle(color: Colors.red),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed:
                saving ? null : () => Navigator.pop(dialogContext, false),
                child: const Text('Batal'),
              ),
              FilledButton(
                style: FilledButton.styleFrom(backgroundColor: _accent),
                onPressed: saving
                    ? null
                    : () async {
                  final q = questionC.text.trim();
                  final opts =
                  optionCs.map((c) => c.text.trim()).toList();

                  if (q.isEmpty || opts.any((o) => o.isEmpty)) {
                    setStateDialog(() => error =
                    'Pertanyaan dan keempat pilihan wajib diisi.');
                    return;
                  }
                  if (correct < 0) {
                    setStateDialog(
                            () => error = 'Pilih jawaban yang benar.');
                    return;
                  }
                  final user = FirebaseAuth.instance.currentUser;
                  if (user == null) {
                    setStateDialog(() =>
                    error = 'Sesi login berakhir. Login ulang.');
                    return;
                  }

                  setStateDialog(() {
                    error = null;
                    saving = true;
                  });

                  final payload = <String, dynamic>{
                    'question': q,
                    'options': opts,
                    'correctIndex': correct,
                    'createdBy': user.uid,
                    'updatedAt': FieldValue.serverTimestamp(),
                    if (questionId == null) ...{
                      'createdAt': FieldValue.serverTimestamp(),
                      'order': DateTime.now().millisecondsSinceEpoch,
                    },
                  };

                  try {
                    final col = _questionsOf(materialId);
                    if (questionId == null) {
                      await col.add(payload);
                    } else {
                      await col.doc(questionId).update(payload);
                    }
                    if (!dialogContext.mounted) return;
                    Navigator.pop(dialogContext, true);
                  } on FirebaseException catch (e) {
                    if (!dialogContext.mounted) return;
                    setStateDialog(() {
                      saving = false;
                      error = 'Gagal menyimpan: ${e.message ?? e.code}';
                    });
                  }
                },
                child: Text(saving ? 'Menyimpan...' : 'Simpan'),
              ),
            ],
          );
        },
      );
    },
  );

  // Controller sengaja tidak di-dispose di sini: dialog masih dianimasikan
  // saat ditutup dan dispose lebih awal bisa memicu error.

  if (saved == true && context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Soal berhasil disimpan.'),
        backgroundColor: Colors.green,
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// 4. HASIL PENGERJAAN SISWA
// ---------------------------------------------------------------------------
class AssignmentResultsScreen extends StatelessWidget {
  const AssignmentResultsScreen({
    super.key,
    required this.materialId,
    required this.materialTitle,
  });

  final String materialId;
  final String materialTitle;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FB),
      appBar: AppBar(
        title: Text('Hasil: $materialTitle', overflow: TextOverflow.ellipsis),
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
      ),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance
            .collection('materials')
            .doc(materialId)
            .collection('results')
            .snapshots(),
        builder: (context, snap) {
          if (snap.hasError) {
            return const Center(child: Text('Hasil gagal dimuat.'));
          }
          if (!snap.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final docs = snap.data!.docs.toList()
            ..sort((a, b) => (a.data()['studentName'] ?? '')
                .toString()
                .toLowerCase()
                .compareTo(
                (b.data()['studentName'] ?? '').toString().toLowerCase()));

          if (docs.isEmpty) {
            return const Center(child: Text('Belum ada siswa yang mengerjakan.'));
          }

          final scores =
          docs.map((d) => (d.data()['score'] as num?) ?? 0).toList();
          final avg = scores.reduce((a, b) => a + b) / scores.length;

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Card(
                color: const Color(0xFFFFE8E4),
                elevation: 0,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(
                    '${docs.length} siswa mengerjakan  •  '
                        'Rata-rata nilai: ${avg.toStringAsFixed(1)}',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              for (final d in docs)
                Card(
                  color: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                    side: const BorderSide(color: Color(0xFFE9EDF4)),
                  ),
                  child: ListTile(
                    title: Text(
                      (d.data()['studentName'] ?? 'Tanpa nama').toString(),
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    subtitle: Text(
                      '${d.data()['correct'] ?? 0}/${d.data()['total'] ?? 0} benar  •  '
                          '${_formatDate(d.data()['submittedAt'] as Timestamp?)}',
                    ),
                    trailing: Text(
                      '${(d.data()['score'] as num?)?.toInt() ?? 0}',
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: _accent,
                      ),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}