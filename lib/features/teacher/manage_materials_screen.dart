import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../data/materials_sort.dart';

class ManageMaterialsScreen extends StatelessWidget {
  const ManageMaterialsScreen({super.key});

  static const Color accent = Color(0xFFFF5B4D);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FB),
      appBar: AppBar(
        title: const Text('Kelola Materi'),
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showMaterialForm(context),
        icon: const Icon(Icons.add),
        label: const Text('Tambah Materi'),
        backgroundColor: accent,
        foregroundColor: Colors.white,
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
                  'Materi gagal dimuat. Periksa koneksi '
                      'dan aturan keamanan Firestore.',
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

          final materials = sortMaterials(snapshot.data?.docs ?? []);

          if (materials.isEmpty) {
            return const Center(
              child: Text('Belum ada materi.'),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
            itemCount: materials.length,
            itemBuilder: (context, index) {
              final doc = materials[index];
              final data = doc.data();

              final title = data['title'] as String? ?? 'Tanpa judul';
              final description = data['description'] as String? ?? '';
              final content = data['content'] as String? ?? '';
              final assignmentTitle =
                  data['assignmentTitle'] as String? ?? '';
              final assignmentDescription =
                  data['assignmentDescription'] as String? ?? '';
              final published = data['published'] == true;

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
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const CircleAvatar(
                            backgroundColor: Color(0xFFFFE8E4),
                            child: Icon(
                              Icons.menu_book_rounded,
                              color: accent,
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
                                Text(
                                  description.isEmpty
                                      ? 'Tidak ada deskripsi'
                                      : description,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  published
                                      ? 'Dipublikasikan'
                                      : 'Draf',
                                  style: TextStyle(
                                    color: published
                                        ? Colors.green
                                        : Colors.orange.shade800,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                if (assignmentTitle.isNotEmpty) ...[
                                  const SizedBox(height: 6),
                                  Text(
                                    'Tugas: $assignmentTitle',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w600,
                                      color: accent,
                                    ),
                                  ),
                                ],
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
                          OutlinedButton.icon(
                            onPressed: () {
                              _showPreview(
                                context,
                                title,
                                description,
                                content,
                                assignmentTitle,
                                assignmentDescription,
                              );
                            },
                            icon: const Icon(
                              Icons.visibility_outlined,
                            ),
                            label: const Text('Preview'),
                          ),
                          FilledButton.tonalIcon(
                            onPressed: () {
                              _showMaterialForm(
                                context,
                                documentId: doc.id,
                                initialData: data,
                              );
                            },
                            icon: const Icon(
                              Icons.edit_outlined,
                            ),
                            label: const Text('Edit'),
                          ),
                          OutlinedButton.icon(
                            onPressed: () {
                              _togglePublished(
                                context,
                                doc.id,
                                published,
                              );
                            },
                            icon: Icon(
                              published
                                  ? Icons.unpublished_outlined
                                  : Icons.publish_outlined,
                            ),
                            label: Text(
                              published
                                  ? 'Jadikan Draf'
                                  : 'Terbitkan',
                            ),
                          ),
                          OutlinedButton.icon(
                            onPressed: () {
                              _deleteMaterial(
                                context,
                                doc.id,
                                title,
                              );
                            },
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

  Future<void> _showMaterialForm(
      BuildContext context, {
        String? documentId,
        Map<String, dynamic>? initialData,
      }) async {
    final titleController = TextEditingController(
      text: initialData?['title'] ?? '',
    );
    final descController = TextEditingController(
      text: initialData?['description'] ?? '',
    );
    final contentController = TextEditingController(
      text: initialData?['content'] ?? '',
    );
    final assignmentTitleController = TextEditingController(
      text: initialData?['assignmentTitle'] ?? '',
    );
    final assignmentDescController = TextEditingController(
      text: initialData?['assignmentDescription'] ?? '',
    );

    bool published = initialData?['published'] == true;

    final result = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setStateDialog) {
            return AlertDialog(
              title: Text(
                documentId == null ? 'Tambah Materi' : 'Edit Materi',
              ),
              content: SingleChildScrollView(
                child: SizedBox(
                  width: 500,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      TextField(
                        controller: titleController,
                        decoration: const InputDecoration(
                          labelText: 'Judul Materi',
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: descController,
                        maxLines: 2,
                        decoration: const InputDecoration(
                          labelText: 'Deskripsi Singkat',
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: contentController,
                        maxLines: 6,
                        decoration: const InputDecoration(
                          labelText: 'Isi Materi Lengkap',
                          border: OutlineInputBorder(),
                          alignLabelWithHint: true,
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: assignmentTitleController,
                        decoration: const InputDecoration(
                          labelText: 'Judul Tugas (Opsional)',
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: assignmentDescController,
                        maxLines: 3,
                        decoration: const InputDecoration(
                          labelText: 'Instruksi Tugas (Opsional)',
                          border: OutlineInputBorder(),
                          alignLabelWithHint: true,
                        ),
                      ),
                      const SizedBox(height: 12),
                      SwitchListTile(
                        title: const Text('Publikasikan ke Siswa'),
                        value: published,
                        onChanged: (val) {
                          setStateDialog(() {
                            published = val;
                          });
                        },
                      ),
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () {
                    Navigator.pop(dialogContext, false);
                  },
                  child: const Text('Batal'),
                ),
                FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: accent,
                  ),
                  onPressed: () async {
                    if (titleController.text.trim().isEmpty) {
                      return;
                    }

                    final user = FirebaseAuth.instance.currentUser;

                    if (user == null) {
                      ScaffoldMessenger.of(dialogContext).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'Sesi login berakhir. Silakan login kembali.',
                          ),
                        ),
                      );
                      return;
                    }

                    final payload = <String, dynamic>{
                      'title': titleController.text.trim(),
                      'description': descController.text.trim(),
                      'content': contentController.text.trim(),
                      'assignmentTitle':
                      assignmentTitleController.text.trim(),
                      'assignmentDescription':
                      assignmentDescController.text.trim(),
                      'published': published,
                      'createdBy': user.uid,
                      'updatedAt': FieldValue.serverTimestamp(),
                      if (documentId == null)
                        'createdAt': FieldValue.serverTimestamp(),
                    };

                    try {
                      if (documentId == null) {
                        await FirebaseFirestore.instance
                            .collection('materials')
                            .add(payload);
                      } else {
                        await FirebaseFirestore.instance
                            .collection('materials')
                            .doc(documentId)
                            .update(payload);
                      }

                      if (!dialogContext.mounted) return;

                      Navigator.pop(dialogContext, true);
                    } on FirebaseException catch (error) {
                      if (!dialogContext.mounted) return;

                      ScaffoldMessenger.of(dialogContext).showSnackBar(
                        SnackBar(
                          content: Text(
                            'Gagal menyimpan: '
                                '${error.message ?? error.code}',
                          ),
                        ),
                      );
                    } catch (error) {
                      if (!dialogContext.mounted) return;

                      ScaffoldMessenger.of(dialogContext).showSnackBar(
                        SnackBar(
                          content: Text('Terjadi kesalahan: $error'),
                        ),
                      );
                    }
                  },
                  child: const Text('Simpan'),
                ),
              ],
            );
          },
        );
      },
    );

    titleController.dispose();
    descController.dispose();
    contentController.dispose();
    assignmentTitleController.dispose();
    assignmentDescController.dispose();

    if (result == true && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Materi berhasil disimpan.'),
          backgroundColor: Colors.green,
        ),
      );
    }
  }

  void _showPreview(
      BuildContext context,
      String title,
      String description,
      String content,
      String assignmentTitle,
      String assignmentDescription,
      ) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: Text(title),
          content: SingleChildScrollView(
            child: SizedBox(
              width: 500,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (description.isNotEmpty) ...[
                    Text(
                      description,
                      style: TextStyle(
                        color: Colors.grey.shade700,
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                    const Divider(height: 24),
                  ],
                  const Text(
                    'Isi Materi:',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 6),
                  SelectableText(content),
                  if (assignmentTitle.isNotEmpty) ...[
                    const Divider(height: 24),
                    const Text(
                      'Tugas:',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: accent,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      assignmentTitle,
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(assignmentDescription),
                  ],
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text(
                'Tutup',
                style: TextStyle(color: accent),
              ),
            ),
          ],
        );
      },
    );
  }

  Future<void> _togglePublished(
      BuildContext context,
      String docId,
      bool currentStatus,
      ) async {
    try {
      await FirebaseFirestore.instance
          .collection('materials')
          .doc(docId)
          .update({
        'published': !currentStatus,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              currentStatus
                  ? 'Materi berhasil dijadikan draf.'
                  : 'Materi berhasil dipublikasikan.',
            ),
          ),
        );
      }
    } on FirebaseException catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Gagal mengubah status: '
                  '${error.message ?? error.code}',
            ),
          ),
        );
      }
    } catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Terjadi kesalahan: $error')),
        );
      }
    }
  }

  Future<void> _deleteMaterial(
      BuildContext context,
      String id,
      String title,
      ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Hapus materi?'),
          content: Text(
            'Materi "$title" akan dihapus permanen.',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, false);
              },
              child: const Text('Batal'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: Colors.red,
              ),
              onPressed: () {
                Navigator.pop(dialogContext, true);
              },
              child: const Text('Hapus'),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !context.mounted) return;

    try {
      await FirebaseFirestore.instance
          .collection('materials')
          .doc(id)
          .delete();

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Materi berhasil dihapus.'),
          ),
        );
      }
    } on FirebaseException catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Gagal menghapus: '
                  '${error.message ?? error.code}',
            ),
          ),
        );
      }
    } catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Terjadi kesalahan: $error'),
          ),
        );
      }
    }
  }
}