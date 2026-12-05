import 'package:cloud_firestore/cloud_firestore.dart';

typedef MaterialDoc = QueryDocumentSnapshot<Map<String, dynamic>>;

int? _moduleNumber(String title) {
  final m = RegExp(r'^\s*(?:modul|bab)\s*(\d+)', caseSensitive: false)
      .firstMatch(title);
  return m == null ? null : int.parse(m.group(1)!);
}

/// Urutan: "Modul 1, 2, ... 12, 13" dulu (berdasarkan nomor),
/// lalu materi tanpa nomor berdasarkan waktu dibuat (lama -> baru).
List<MaterialDoc> sortMaterials(Iterable<MaterialDoc> docs) {
  final list = docs.toList();
  list.sort((a, b) {
    final da = a.data();
    final db = b.data();
    final na = _moduleNumber((da['title'] ?? '').toString());
    final nb = _moduleNumber((db['title'] ?? '').toString());

    if (na != null && nb != null) return na.compareTo(nb);
    if (na != null) return -1;
    if (nb != null) return 1;

    final ta = da['createdAt'] as Timestamp?;
    final tb = db['createdAt'] as Timestamp?;
    if (ta == null && tb == null) return 0;
    if (ta == null) return 1;
    if (tb == null) return -1;
    return ta.compareTo(tb);
  });
  return list;
}