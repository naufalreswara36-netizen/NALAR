import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../data/demo/demo_data.dart';
import '../../data/materials_sort.dart';
import '../../data/video_utils.dart';
import '../video/video_player_screen.dart';

/// Ubah ke false kalau tombol impor video bawaan tidak ingin ditampilkan lagi
/// (tombol hanya muncul saat daftar video masih kosong).
const bool kAllowVideoImport = true;

class ManageVideosScreen extends StatelessWidget {
  const ManageVideosScreen({super.key});

  static const Color accent = Color(0xFFFF5B4D);

  // Pemetaan video bawaan -> nomor modul (bab) yang paling sesuai.
  static const Map<String, int> _importModuleMap = {
    'v4': 4, // Komponen Hardware PC  -> Perangkat Keras dan Perangkat Lunak
    'v5': 6, // Packet Tracer VLAN    -> Topologi Jaringan
    'v2': 7, // MikroTik Winbox       -> Perangkat Jaringan
    'v1': 8, // Pengkabelan UTP       -> Media Transmisi
    'v6': 8, // Fusion Splicer        -> Media Transmisi
    'v3': 9, // Subnetting            -> IP Address dan Subnetting Dasar
  };

  CollectionReference<Map<String, dynamic>> get _col =>
      FirebaseFirestore.instance.collection('videos');

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FB),
      appBar: AppBar(
        title: const Text('Video Pembelajaran'),
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showVideoForm(context),
        icon: const Icon(Icons.add),
        label: const Text('Tambah Video'),
        backgroundColor: accent,
        foregroundColor: Colors.white,
      ),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: _col.snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'Video gagal dimuat. Periksa koneksi dan aturan Firestore.',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          final videos = sortVideos(snapshot.data?.docs ?? []);

          if (videos.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.video_library_outlined,
                        size: 48, color: Colors.grey),
                    const SizedBox(height: 12),
                    const Text(
                      'Belum ada video. Tekan Tambah Video untuk membuat baru.',
                      textAlign: TextAlign.center,
                    ),
                    if (kAllowVideoImport) ...[
                      const SizedBox(height: 16),
                      FilledButton.icon(
                        style: FilledButton.styleFrom(backgroundColor: accent),
                        onPressed: () => _importDefaultVideos(context),
                        icon: const Icon(Icons.cloud_download_rounded),
                        label: const Text('Impor 6 Video Bawaan Siswa'),
                      ),
                    ],
                  ],
                ),
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
            itemCount: videos.length,
            itemBuilder: (context, index) {
              final doc = videos[index];
              final data = doc.data();
              final title = (data['title'] ?? 'Tanpa judul').toString();
              final description = (data['description'] ?? '').toString();
              final duration = (data['duration'] ?? '').toString();
              final published = data['published'] == true;
              final moduleLabel = videoModuleLabel(data);
              final ytId = (data['youtubeVideoId'] ?? '').toString();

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
                          ClipRRect(
                            borderRadius: BorderRadius.circular(10),
                            child: SizedBox(
                              width: 88,
                              height: 56,
                              child: ytId.isEmpty
                                  ? const ColoredBox(
                                color: Color(0xFFFFE8E4),
                                child: Icon(Icons.play_circle_fill_rounded,
                                    color: accent),
                              )
                                  : Image.network(
                                'https://img.youtube.com/vi/$ytId/hqdefault.jpg',
                                fit: BoxFit.cover,
                                errorBuilder: (_, __, ___) =>
                                const ColoredBox(
                                  color: Color(0xFFFFE8E4),
                                  child: Icon(
                                      Icons.play_circle_fill_rounded,
                                      color: accent),
                                ),
                              ),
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
                                const SizedBox(height: 4),
                                Text(
                                  moduleLabel,
                                  style: const TextStyle(
                                    color: accent,
                                    fontWeight: FontWeight.w600,
                                    fontSize: 12,
                                  ),
                                ),
                                if (duration.isNotEmpty)
                                  Text('Durasi: $duration',
                                      style: const TextStyle(fontSize: 12)),
                              ],
                            ),
                          ),
                        ],
                      ),
                      if (description.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Text(description,
                            maxLines: 2, overflow: TextOverflow.ellipsis),
                      ],
                      const SizedBox(height: 8),
                      Text(
                        published ? 'Dipublikasikan' : 'Draf',
                        style: TextStyle(
                          color: published
                              ? Colors.green
                              : Colors.orange.shade800,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const Divider(height: 24),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          OutlinedButton.icon(
                            onPressed: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => VideoPlayerScreen(
                                  video: videoFromData(doc.id, data),
                                ),
                              ),
                            ),
                            icon: const Icon(Icons.visibility_outlined),
                            label: const Text('Preview'),
                          ),
                          FilledButton.tonalIcon(
                            onPressed: () => _showVideoForm(
                              context,
                              documentId: doc.id,
                              initialData: data,
                            ),
                            icon: const Icon(Icons.edit_outlined),
                            label: const Text('Edit'),
                          ),
                          OutlinedButton.icon(
                            onPressed: () =>
                                _togglePublished(context, doc.id, published),
                            icon: Icon(
                              published
                                  ? Icons.unpublished_outlined
                                  : Icons.publish_outlined,
                            ),
                            label: Text(
                                published ? 'Jadikan Draf' : 'Terbitkan'),
                          ),
                          OutlinedButton.icon(
                            onPressed: () =>
                                _deleteVideo(context, doc.id, title),
                            icon: const Icon(Icons.delete_outline,
                                color: Colors.red),
                            label: const Text('Hapus',
                                style: TextStyle(color: Colors.red)),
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

  // ---------------------------------------------------------------------
  // TAMBAH / EDIT
  // ---------------------------------------------------------------------
  Future<void> _showVideoForm(
      BuildContext context, {
        String? documentId,
        Map<String, dynamic>? initialData,
      }) async {
    // Ambil daftar materi untuk pilihan Modul/Bab.
    List<MaterialDoc> materials = [];
    try {
      final snap =
      await FirebaseFirestore.instance.collection('materials').get();
      materials = sortMaterials(snap.docs);
    } catch (_) {
      // Kalau gagal, form tetap bisa dipakai tanpa pilihan modul.
    }
    if (!context.mounted) return;

    final titleC = TextEditingController(text: initialData?['title'] ?? '');
    final urlC = TextEditingController(text: initialData?['url'] ?? '');
    final descC =
    TextEditingController(text: initialData?['description'] ?? '');
    final durationC =
    TextEditingController(text: initialData?['duration'] ?? '');
    bool published = initialData?['published'] == true;

    // Pilihan awal modul: cocokkan berdasarkan nomor modul yang tersimpan.
    String selectedMaterialId = '';
    final storedNumber = (initialData?['moduleNumber'] as num?)?.toInt();
    final storedTitle = (initialData?['moduleTitle'] ?? '').toString();
    for (final m in materials) {
      final t = (m.data()['title'] ?? '').toString();
      if ((storedNumber != null && moduleNumberFromTitle(t) == storedNumber) ||
          (storedTitle.isNotEmpty && t == storedTitle)) {
        selectedMaterialId = m.id;
        break;
      }
    }

    String? error;
    bool saving = false;

    final saved = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setStateDialog) {
            return AlertDialog(
              title: Text(documentId == null ? 'Tambah Video' : 'Edit Video'),
              content: SingleChildScrollView(
                child: SizedBox(
                  width: 500,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      TextField(
                        controller: titleC,
                        decoration: const InputDecoration(
                          labelText: 'Judul Video',
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: urlC,
                        keyboardType: TextInputType.url,
                        decoration: const InputDecoration(
                          labelText: 'Link YouTube',
                          hintText: 'https://www.youtube.com/watch?v=...',
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 12),
                      InputDecorator(
                        decoration: const InputDecoration(
                          labelText: 'Modul / Bab',
                          border: OutlineInputBorder(),
                          contentPadding:
                          EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                        ),
                        child: DropdownButtonHideUnderline(
                          child: DropdownButton<String>(
                            isExpanded: true,
                            value: selectedMaterialId,
                            items: [
                              const DropdownMenuItem(
                                value: '',
                                child: Text('Tanpa modul (Umum)'),
                              ),
                              for (final m in materials)
                                DropdownMenuItem(
                                  value: m.id,
                                  child: Text(
                                    (m.data()['title'] ?? 'Tanpa judul')
                                        .toString(),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                            ],
                            onChanged: (v) => setStateDialog(
                                    () => selectedMaterialId = v ?? ''),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: descC,
                        maxLines: 3,
                        decoration: const InputDecoration(
                          labelText: 'Ringkasan / Deskripsi',
                          border: OutlineInputBorder(),
                          alignLabelWithHint: true,
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: durationC,
                        decoration: const InputDecoration(
                          labelText: 'Durasi (opsional, contoh 12:45)',
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 12),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Publikasikan ke Siswa'),
                        value: published,
                        onChanged: (v) => setStateDialog(() => published = v),
                      ),
                      if (error != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Text(error!,
                              style: const TextStyle(color: Colors.red)),
                        ),
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: saving
                      ? null
                      : () => Navigator.pop(dialogContext, false),
                  child: const Text('Batal'),
                ),
                FilledButton(
                  style: FilledButton.styleFrom(backgroundColor: accent),
                  onPressed: saving
                      ? null
                      : () async {
                    final title = titleC.text.trim();
                    final ytId = extractYoutubeId(urlC.text);

                    if (title.isEmpty) {
                      setStateDialog(
                              () => error = 'Judul video wajib diisi.');
                      return;
                    }
                    if (ytId == null) {
                      setStateDialog(() => error =
                      'Link YouTube tidak valid. Tempel link video yang benar.');
                      return;
                    }
                    final user = FirebaseAuth.instance.currentUser;
                    if (user == null) {
                      setStateDialog(() => error =
                      'Sesi login berakhir. Silakan login ulang.');
                      return;
                    }

                    // Cari materi yang dipilih.
                    String moduleTitle = '';
                    int? moduleNumber;
                    if (selectedMaterialId.isNotEmpty) {
                      for (final m in materials) {
                        if (m.id == selectedMaterialId) {
                          moduleTitle =
                              (m.data()['title'] ?? '').toString();
                          moduleNumber =
                              moduleNumberFromTitle(moduleTitle);
                          break;
                        }
                      }
                    }

                    setStateDialog(() {
                      error = null;
                      saving = true;
                    });

                    final payload = <String, dynamic>{
                      'title': title,
                      'description': descC.text.trim(),
                      'content': '',
                      'url': urlC.text.trim(),
                      'youtubeVideoId': ytId,
                      'duration': durationC.text.trim(),
                      'moduleNumber': moduleNumber,
                      'moduleTitle': moduleTitle,
                      'published': published,
                      'updatedAt': FieldValue.serverTimestamp(),
                      if (documentId == null) ...{
                        'createdBy': user.uid,
                        'createdAt': FieldValue.serverTimestamp(),
                        'order':
                        DateTime.now().millisecondsSinceEpoch,
                      },
                    };

                    try {
                      if (documentId == null) {
                        await _col.add(payload);
                      } else {
                        await _col.doc(documentId).update(payload);
                      }
                      if (!dialogContext.mounted) return;
                      Navigator.pop(dialogContext, true);
                    } on FirebaseException catch (e) {
                      if (!dialogContext.mounted) return;
                      setStateDialog(() {
                        saving = false;
                        error =
                        'Gagal menyimpan: ${e.message ?? e.code}';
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

    // Controller sengaja tidak di-dispose: dialog masih beranimasi saat ditutup.

    if (saved == true && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Video berhasil disimpan.'),
          backgroundColor: Colors.green,
        ),
      );
    }
  }

  // ---------------------------------------------------------------------
  // TERBITKAN / DRAF
  // ---------------------------------------------------------------------
  Future<void> _togglePublished(
      BuildContext context,
      String docId,
      bool current,
      ) async {
    try {
      await _col.doc(docId).update({
        'published': !current,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(current
                ? 'Video dijadikan draf.'
                : 'Video dipublikasikan ke siswa.'),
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

  // ---------------------------------------------------------------------
  // HAPUS
  // ---------------------------------------------------------------------
  Future<void> _deleteVideo(
      BuildContext context,
      String id,
      String title,
      ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hapus video?'),
        content: Text('Video "$title" akan dihapus permanen.'),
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
    if (confirmed != true || !context.mounted) return;

    try {
      await _col.doc(id).delete();
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Video berhasil dihapus.')),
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

  // ---------------------------------------------------------------------
  // IMPOR VIDEO BAWAAN SISWA (hanya muncul saat daftar kosong)
  // ---------------------------------------------------------------------
  Future<void> _importDefaultVideos(BuildContext context) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Silakan login kembali.')),
      );
      return;
    }

    try {
      final batch = FirebaseFirestore.instance.batch();
      final base = DateTime.now().millisecondsSinceEpoch;
      var i = 0;

      for (final v in DemoData.tjktVideos) {
        final n = _importModuleMap[v.id];
        final mod = n == null
            ? null
            : DemoData.modules.firstWhere((x) => x.id == n);

        batch.set(_col.doc('video_${v.id}'), {
          'title': v.title,
          'description': v.description,
          'content': '',
          'url': v.youtubeUrl,
          'youtubeVideoId': v.youtubeVideoId,
          'duration': v.duration,
          'moduleNumber': n,
          'moduleTitle': mod == null ? '' : 'Modul ${mod.id}: ${mod.title}',
          'order': base + i,
          'published': true,
          'createdBy': user.uid,
          'createdAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        });
        i++;
      }

      await batch.commit();

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('6 video berhasil diimpor.'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } on FirebaseException catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal mengimpor: ${e.message ?? e.code}')),
        );
      }
    }
  }
}