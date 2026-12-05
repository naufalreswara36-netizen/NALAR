import 'package:cloud_firestore/cloud_firestore.dart';

import 'models/video_model.dart';

typedef VideoDoc = QueryDocumentSnapshot<Map<String, dynamic>>;

/// Mengambil ID video YouTube (11 karakter) dari berbagai bentuk link.
/// Mengembalikan null kalau link tidak valid.
String? extractYoutubeId(String input) {
  final text = input.trim();
  if (text.isEmpty) return null;

  final idPattern = RegExp(r'^[A-Za-z0-9_-]{11}$');
  if (idPattern.hasMatch(text)) return text; // user menempel ID saja

  final uri = Uri.tryParse(text.contains('://') ? text : 'https://$text');
  if (uri == null) return null;

  final host = uri.host.toLowerCase();
  String? candidate;

  if (host == 'youtu.be' || host == 'www.youtu.be') {
    if (uri.pathSegments.isNotEmpty) candidate = uri.pathSegments.first;
  } else if (host.endsWith('youtube.com') ||
      host.endsWith('youtube-nocookie.com')) {
    candidate = uri.queryParameters['v'];
    if (candidate == null) {
      final seg = uri.pathSegments;
      final i = seg.indexWhere(
              (s) => s == 'shorts' || s == 'embed' || s == 'live' || s == 'v');
      if (i != -1 && i + 1 < seg.length) candidate = seg[i + 1];
    }
  }

  if (candidate != null && idPattern.hasMatch(candidate)) return candidate;
  return null;
}

/// "Modul 8: Media Transmisi" -> 8
int? moduleNumberFromTitle(String title) {
  final m = RegExp(r'^\s*(?:modul|bab)\s*(\d+)', caseSensitive: false)
      .firstMatch(title);
  return m == null ? null : int.parse(m.group(1)!);
}

/// Urutan video: berdasarkan nomor modul/bab (yang tanpa modul di akhir),
/// lalu berdasarkan urutan input guru.
List<VideoDoc> sortVideos(Iterable<VideoDoc> docs) {
  final list = docs.toList();
  list.sort((a, b) {
    final da = a.data();
    final db = b.data();
    final na = (da['moduleNumber'] as num?)?.toInt();
    final nb = (db['moduleNumber'] as num?)?.toInt();

    if (na != null && nb != null && na != nb) return na.compareTo(nb);
    if (na != null && nb == null) return -1;
    if (na == null && nb != null) return 1;

    final oa = (da['order'] as num?) ?? 0;
    final ob = (db['order'] as num?) ?? 0;
    final c = oa.compareTo(ob);
    if (c != 0) return c;
    return (da['title'] ?? '')
        .toString()
        .toLowerCase()
        .compareTo((db['title'] ?? '').toString().toLowerCase());
  });
  return list;
}

/// Kunci pengelompokan untuk filter: "Modul 8" atau "Umum".
String videoModuleKey(Map<String, dynamic> m) {
  final n = (m['moduleNumber'] as num?)?.toInt();
  return n == null ? 'Umum' : 'Modul $n';
}

/// Label lengkap: "Modul 8: Media Transmisi" atau "Umum".
String videoModuleLabel(Map<String, dynamic> m) {
  final title = (m['moduleTitle'] ?? '').toString();
  if (title.isNotEmpty) return title;
  return videoModuleKey(m);
}

/// Mengubah dokumen Firestore menjadi model video yang dipakai layar pemutar.
TjktVideo videoFromData(String id, Map<String, dynamic> m) {
  final url = (m['url'] ?? '').toString();
  final storedId = (m['youtubeVideoId'] ?? '').toString();
  final ytId = storedId.isNotEmpty ? storedId : (extractYoutubeId(url) ?? '');
  final duration = (m['duration'] ?? '').toString().trim();

  return TjktVideo(
    id: id,
    title: (m['title'] ?? 'Tanpa judul').toString(),
    description: (m['description'] ?? '').toString(),
    youtubeUrl: url.isNotEmpty ? url : 'https://www.youtube.com/watch?v=$ytId',
    youtubeVideoId: ytId,
    duration: duration.isEmpty ? '-' : duration,
    category: videoModuleLabel(m),
  );
}