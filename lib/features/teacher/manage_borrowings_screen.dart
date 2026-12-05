import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

/// Menu guru: Peminjaman Alat Laboratorium.
/// Menampilkan semua pengajuan siswa (koleksi Firestore `borrowings`)
/// dan memungkinkan guru menyetujui / menolak.
class ManageBorrowingsScreen extends StatefulWidget {
  const ManageBorrowingsScreen({super.key});

  @override
  State<ManageBorrowingsScreen> createState() => _ManageBorrowingsScreenState();
}

class _ManageBorrowingsScreenState extends State<ManageBorrowingsScreen> {
  static const Color accent = Color(0xFFFF5B4D);

  // 'all' atau salah satu nilai status.
  String _filter = 'pending';

  late final Stream<QuerySnapshot<Map<String, dynamic>>> _stream =
  FirebaseFirestore.instance.collection('borrowings').snapshots();

  static const _filters = <String, String>{
    'pending': 'Menunggu',
    'approved': 'Disetujui',
    'rejected': 'Ditolak',
    'returned': 'Dikembalikan',
    'all': 'Semua',
  };

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FB),
      appBar: AppBar(
        title: const Text('Peminjaman Alat Laboratorium'),
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
      ),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: _stream,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'Data peminjaman gagal dimuat. Periksa koneksi dan aturan Firestore.',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final all = snapshot.data!.docs.toList()
            ..sort((a, b) {
              final ta = a.data()['createdAt'] as Timestamp?;
              final tb = b.data()['createdAt'] as Timestamp?;
              // createdAt null = baru dibuat (belum dikonfirmasi server) -> paling atas.
              if (ta == null && tb == null) return 0;
              if (ta == null) return -1;
              if (tb == null) return 1;
              return tb.compareTo(ta);
            });

          int count(String status) =>
              all.where((d) => d.data()['status'] == status).length;

          final shown = _filter == 'all'
              ? all
              : all.where((d) => d.data()['status'] == _filter).toList();

          return Column(
            children: [
              SizedBox(
                height: 52,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  children: [
                    for (final e in _filters.entries)
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          showCheckmark: false,
                          label: Text(
                            e.key == 'all'
                                ? e.value
                                : '${e.value} (${count(e.key)})',
                          ),
                          selected: _filter == e.key,
                          selectedColor: accent,
                          labelStyle: TextStyle(
                            color: _filter == e.key
                                ? Colors.white
                                : Colors.black87,
                            fontWeight: _filter == e.key
                                ? FontWeight.bold
                                : FontWeight.normal,
                            fontSize: 12,
                          ),
                          onSelected: (_) => setState(() => _filter = e.key),
                        ),
                      ),
                  ],
                ),
              ),
              Expanded(
                child: shown.isEmpty
                    ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      all.isEmpty
                          ? 'Belum ada pengajuan peminjaman dari siswa.'
                          : 'Tidak ada pengajuan dengan status ini.',
                      textAlign: TextAlign.center,
                    ),
                  ),
                )
                    : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
                  itemCount: shown.length,
                  itemBuilder: (context, i) => _buildCard(shown[i]),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  // ---------------------------------------------------------------------
  Widget _buildCard(QueryDocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data();
    final status = (d['status'] ?? 'pending').toString();
    final itemName = (d['itemName'] ?? '-').toString();
    final borrower = (d['borrowerName'] ?? '-').toString();
    final kelas = (d['borrowerClass'] ?? '').toString();
    final qty = (d['quantity'] as num?)?.toInt() ?? 1;
    final purpose = (d['purpose'] ?? '').toString();
    final notes = (d['notes'] ?? '').toString().trim();
    final teacherNote = (d['teacherNote'] ?? '').toString().trim();
    final borrowDate = _fmtDate(d['borrowDate']);
    final returnDate = _fmtDate(d['returnDate']);
    final createdAt = d['createdAt'] is Timestamp
        ? _fmtDateTime(d['createdAt'] as Timestamp)
        : null;

    final (statusLabel, statusColor) = _statusStyle(status);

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
                  backgroundColor: Color(0xFFE3F5F0),
                  child: Icon(Icons.inventory_2_rounded,
                      color: Color(0xFF249B83)),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    itemName,
                    style: const TextStyle(
                        fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                ),
                Container(
                  padding:
                  const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: statusColor.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    statusLabel,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: statusColor,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            _row(Icons.person_outline, 'Nama peminjam',
                kelas.isEmpty ? borrower : '$borrower ($kelas)'),
            _row(Icons.numbers_rounded, 'Jumlah alat', '$qty unit'),
            _row(Icons.event_outlined, 'Tanggal peminjaman', borrowDate),
            _row(Icons.event_available_outlined, 'Tanggal pengembalian',
                returnDate),
            _row(Icons.flag_outlined, 'Keperluan',
                purpose.isEmpty ? '-' : purpose),
            _row(Icons.notes_rounded, 'Catatan', notes.isEmpty ? '-' : notes),
            if (status == 'rejected' && teacherNote.isNotEmpty)
              _row(Icons.info_outline, 'Alasan penolakan', teacherNote),
            if (createdAt != null)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text('Diajukan: $createdAt',
                    style:
                    TextStyle(fontSize: 11, color: Colors.grey.shade600)),
              ),
            if (status == 'pending') ...[
              const Divider(height: 24),
              Row(
                children: [
                  Expanded(
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(
                          backgroundColor: const Color(0xFF249B83)),
                      onPressed: () => _approve(doc.id, itemName, borrower),
                      icon: const Icon(Icons.check_circle_outline),
                      label: const Text('Setujui'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.red,
                        side: const BorderSide(color: Colors.red),
                      ),
                      onPressed: () => _reject(doc.id, itemName, borrower),
                      icon: const Icon(Icons.cancel_outlined),
                      label: const Text('Tolak'),
                    ),
                  ),
                ],
              ),
            ],
            if (status == 'approved') ...[
              const Divider(height: 24),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () => _markReturned(doc.id, itemName, borrower),
                  icon: const Icon(Icons.assignment_turned_in_outlined),
                  label: const Text('Tandai Sudah Dikembalikan'),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _row(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 16, color: Colors.grey.shade600),
          const SizedBox(width: 8),
          SizedBox(
            width: 118,
            child: Text(label,
                style: TextStyle(fontSize: 12, color: Colors.grey.shade700)),
          ),
          Expanded(
            child: Text(value,
                style:
                const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    );
  }

  (String, Color) _statusStyle(String status) {
    switch (status) {
      case 'approved':
        return ('Disetujui', const Color(0xFF249B83));
      case 'rejected':
        return ('Ditolak', Colors.red);
      case 'returned':
        return ('Dikembalikan', Colors.blueGrey);
      case 'borrowed':
        return ('Sedang Dipinjam', Colors.blue);
      default:
        return ('Menunggu', const Color(0xFFE69A35));
    }
  }

  // ---------------------------------------------------------------------
  // AKSI GURU
  // ---------------------------------------------------------------------
  Future<void> _approve(String id, String itemName, String borrower) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Setujui peminjaman?'),
        content: Text(
          'Peminjaman "$itemName" oleh $borrower akan disetujui. '
              'Siswa akan menerima notifikasi.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFF249B83)),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Setujui'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    await _updateStatus(id, 'approved', 'Peminjaman disetujui.');
  }

  Future<void> _reject(String id, String itemName, String borrower) async {
    final reasonC = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Tolak peminjaman?'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Peminjaman "$itemName" oleh $borrower akan ditolak.'),
            const SizedBox(height: 12),
            TextField(
              controller: reasonC,
              maxLines: 2,
              decoration: const InputDecoration(
                labelText: 'Alasan penolakan (opsional)',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Tolak'),
          ),
        ],
      ),
    );
    final reason = reasonC.text.trim();
    // Controller sengaja tidak di-dispose: dialog masih beranimasi saat ditutup.
    if (ok != true) return;
    await _updateStatus(id, 'rejected', 'Peminjaman ditolak.', note: reason);
  }

  Future<void> _markReturned(
      String id, String itemName, String borrower) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Alat sudah dikembalikan?'),
        content: Text('Tandai "$itemName" dari $borrower sebagai sudah dikembalikan.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Ya, Sudah'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    await _updateStatus(id, 'returned', 'Alat ditandai sudah dikembalikan.');
  }

  Future<void> _updateStatus(
      String id,
      String status,
      String successMessage, {
        String? note,
      }) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      _snack('Sesi login berakhir. Silakan login ulang.');
      return;
    }

    try {
      await FirebaseFirestore.instance.collection('borrowings').doc(id).update({
        'status': status,
        if (note != null) 'teacherNote': note,
        'reviewedBy': user.uid,
        'reviewedAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
      _snack(successMessage, success: true);
    } on FirebaseException catch (e) {
      _snack('Gagal memperbarui: ${e.message ?? e.code}');
    }
  }

  void _snack(String msg, {bool success = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: success ? Colors.green : null,
      ),
    );
  }

  // ---------------------------------------------------------------------
  String _fmtDate(dynamic v) {
    if (v is! Timestamp) return '-';
    final d = v.toDate();
    return '${d.day}/${d.month}/${d.year}';
  }

  String _fmtDateTime(Timestamp ts) {
    final d = ts.toDate();
    String two(int n) => n.toString().padLeft(2, '0');
    return '${d.day}/${d.month}/${d.year} ${two(d.hour)}:${two(d.minute)}';
  }
}