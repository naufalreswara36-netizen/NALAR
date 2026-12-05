import 'package:cloud_firestore/cloud_firestore.dart';

/// Info singkat sebuah materi yang kuisnya sudah diterbitkan guru.
class QuizMaterialInfo {
  final String id;
  final String title;
  final int? moduleNumber;

  const QuizMaterialInfo({
    required this.id,
    required this.title,
    required this.moduleNumber,
  });

  factory QuizMaterialInfo.fromMap(String id, Map<String, dynamic> m) {
    final title = (m['title'] ?? 'Tanpa judul').toString();
    final match = RegExp(r'^\s*(?:modul|bab)\s*(\d+)', caseSensitive: false)
        .firstMatch(title);
    return QuizMaterialInfo(
      id: id,
      title: title,
      moduleNumber: match == null ? null : int.parse(match.group(1)!),
    );
  }
}

/// Hasil pengerjaan kuis oleh siswa (dokumen materials/{id}/results/{uid}).
class MaterialQuizProgress {
  final String materialId;
  final int score;
  final int correct;
  final int total;
  final DateTime submittedAt;

  const MaterialQuizProgress({
    required this.materialId,
    required this.score,
    required this.correct,
    required this.total,
    required this.submittedAt,
  });

  factory MaterialQuizProgress.fromMap(String materialId, Map<String, dynamic> d) {
    final ts = d['submittedAt'];
    return MaterialQuizProgress(
      materialId: materialId,
      score: (d['score'] as num?)?.toInt() ?? 0,
      correct: (d['correct'] as num?)?.toInt() ?? 0,
      total: (d['total'] as num?)?.toInt() ?? 0,
      // Kalau server belum mengisi waktu (baru dikirim), pakai waktu sekarang.
      submittedAt: ts is Timestamp ? ts.toDate() : DateTime.now(),
    );
  }
}

/// Satu baris daftar kuis: materi + hasil siswa (null = belum dikerjakan).
class QuizProgressItem {
  final QuizMaterialInfo info;
  final MaterialQuizProgress? result;

  const QuizProgressItem({required this.info, this.result});

  bool get isDone => result != null;
}

enum ActivityType { quiz, project, attendance }

/// Satu baris pada "Rincian Aktivitas".
class ProgressActivity {
  final ActivityType type;
  final String title;
  final String detail;
  final DateTime? date;

  const ProgressActivity({
    required this.type,
    required this.title,
    required this.detail,
    required this.date,
  });
}