import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/app_provider.dart';

typedef _QDoc = QueryDocumentSnapshot<Map<String, dynamic>>;

/// Layar pengerjaan tugas pilihan ganda untuk satu materi.
/// [preview] = true dipakai guru: nilai dihitung tapi TIDAK disimpan.
class MaterialQuizScreen extends StatefulWidget {
  const MaterialQuizScreen({
    super.key,
    required this.materialId,
    required this.materialTitle,
    this.preview = false,
  });

  final String materialId;
  final String materialTitle;
  final bool preview;

  @override
  State<MaterialQuizScreen> createState() => _MaterialQuizScreenState();
}

class _MaterialQuizScreenState extends State<MaterialQuizScreen> {
  static const Color accent = Color(0xFFFF5B4D);

  late Future<List<_QDoc>> _future;
  final Map<int, int> _answers = {};
  bool _submitted = false;
  bool _saving = false;
  int _correct = 0;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  Future<List<_QDoc>> _load() async {
    final snap = await FirebaseFirestore.instance
        .collection('materials')
        .doc(widget.materialId)
        .collection('questions')
        .get();
    final docs = snap.docs.toList();
    docs.sort((a, b) {
      final oa = (a.data()['order'] as num?) ?? 0;
      final ob = (b.data()['order'] as num?) ?? 0;
      return oa.compareTo(ob);
    });
    return docs;
  }

  Future<void> _submit(List<_QDoc> questions) async {
    if (_answers.length < questions.length) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Jawab semua soal dulu ya.')),
      );
      return;
    }

    int correct = 0;
    for (var i = 0; i < questions.length; i++) {
      final key = (questions[i].data()['correctIndex'] as num?)?.toInt();
      if (_answers[i] == key) correct++;
    }
    final total = questions.length;
    final score = ((correct / total) * 100).round();

    if (!widget.preview) {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Sesi login berakhir.')),
        );
        return;
      }
      final name = context.read<AppProvider>().profile.name;

      setState(() => _saving = true);
      try {
        await FirebaseFirestore.instance
            .collection('materials')
            .doc(widget.materialId)
            .collection('results')
            .doc(user.uid)
            .set({
          'studentId': user.uid,
          'studentName': name,
          'score': score,
          'correct': correct,
          'total': total,
          'answers': List<int>.generate(total, (i) => _answers[i]!),
          'submittedAt': FieldValue.serverTimestamp(),
        });
      } on FirebaseException catch (e) {
        if (!mounted) return;
        setState(() => _saving = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal menyimpan: ${e.message ?? e.code}')),
        );
        return;
      }
    }

    if (!mounted) return;
    setState(() {
      _saving = false;
      _submitted = true;
      _correct = correct;
    });
  }

  void _retry() {
    setState(() {
      _answers.clear();
      _submitted = false;
      _correct = 0;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FB),
      appBar: AppBar(
        title: Text(widget.preview ? 'Preview Tugas' : 'Tugas Pilihan Ganda'),
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
      ),
      body: FutureBuilder<List<_QDoc>>(
        future: _future,
        builder: (context, snap) {
          if (snap.hasError) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'Soal gagal dimuat. Periksa koneksi dan aturan Firestore.',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }
          if (!snap.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final questions = snap.data!;
          if (questions.isEmpty) {
            return const Center(child: Text('Belum ada soal untuk materi ini.'));
          }

          final score = ((_correct / questions.length) * 100).round();

          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
            children: [
              Text(
                widget.materialTitle,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 4),
              Text('${questions.length} soal pilihan ganda'),
              const SizedBox(height: 12),
              if (_submitted)
                Card(
                  color: const Color(0xFFFFE8E4),
                  elevation: 0,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Nilai: $score',
                          style: const TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                            color: accent,
                          ),
                        ),
                        Text('$_correct dari ${questions.length} soal benar'),
                        if (widget.preview)
                          const Padding(
                            padding: EdgeInsets.only(top: 6),
                            child: Text(
                              'Mode preview: nilai tidak disimpan.',
                              style: TextStyle(fontStyle: FontStyle.italic),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              for (var i = 0; i < questions.length; i++)
                _buildQuestion(i, questions[i].data()),
              const SizedBox(height: 8),
              if (!_submitted)
                FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: accent,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  onPressed: _saving ? null : () => _submit(questions),
                  child: Text(_saving ? 'Menyimpan...' : 'Kumpulkan Jawaban'),
                )
              else
                OutlinedButton.icon(
                  onPressed: _retry,
                  icon: const Icon(Icons.refresh_rounded),
                  label: const Text('Kerjakan Ulang'),
                ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildQuestion(int index, Map<String, dynamic> data) {
    final options = List<String>.from(data['options'] ?? const []);
    final correctIndex = (data['correctIndex'] as num?)?.toInt() ?? -1;

    return Card(
      color: Colors.white,
      elevation: 0,
      margin: const EdgeInsets.only(top: 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: Color(0xFFE9EDF4)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${index + 1}. ${data['question'] ?? ''}',
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
            ),
            const SizedBox(height: 8),
            for (var j = 0; j < options.length; j++)
              _buildOption(index, j, options[j], correctIndex),
          ],
        ),
      ),
    );
  }

  Widget _buildOption(int qIndex, int j, String text, int correctIndex) {
    final selected = _answers[qIndex] == j;
    final isCorrect = correctIndex == j;

    Color? bg;
    IconData icon =
    selected ? Icons.radio_button_checked : Icons.radio_button_unchecked;
    Color iconColor = selected ? accent : Colors.grey;

    if (_submitted) {
      if (isCorrect) {
        bg = Colors.green.shade50;
        icon = Icons.check_circle;
        iconColor = Colors.green;
      } else if (selected) {
        bg = Colors.red.shade50;
        icon = Icons.cancel;
        iconColor = Colors.red;
      } else {
        icon = Icons.radio_button_unchecked;
        iconColor = Colors.grey;
      }
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Material(
        color: bg ?? const Color(0xFFF8F9FC),
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: _submitted ? null : () => setState(() => _answers[qIndex] = j),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Row(
              children: [
                Icon(icon, color: iconColor, size: 22),
                const SizedBox(width: 10),
                Expanded(child: Text('${String.fromCharCode(65 + j)}. $text')),
              ],
            ),
          ),
        ),
      ),
    );
  }
}