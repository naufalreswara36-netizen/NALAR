
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class ManageLearningContentScreen extends StatefulWidget {
  const ManageLearningContentScreen({
    super.key,
    required this.title,
    required this.collectionName,
    required this.contentLabel,
    required this.icon,
    this.urlLabel,
  });

  final String title;
  final String collectionName;
  final String contentLabel;
  final IconData icon;
  final String? urlLabel;

  @override
  State<ManageLearningContentScreen> createState() =>
      _ManageLearningContentScreenState();
}

class _ManageLearningContentScreenState
    extends State<ManageLearningContentScreen> {
  static const Color accent = Color(0xFFFF5B4D);

  late final CollectionReference<Map<String, dynamic>> _collection;

  late final Stream<QuerySnapshot<Map<String, dynamic>>> _contentStream;

  @override
  void initState() {
    super.initState();

    _collection = FirebaseFirestore.instance.collection(
      widget.collectionName,
    );

    // Stream dibuat sekali, bukan setiap build.
    _contentStream = _collection
        .orderBy('createdAt', descending: true)
        .snapshots();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FB),
      appBar: AppBar(
        title: Text(widget.title),
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showForm(context),
        icon: const Icon(Icons.add),
        label: Text('Tambah ${widget.title}'),
        backgroundColor: accent,
        foregroundColor: Colors.white,
      ),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: _contentStream,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const _MessageView(
              icon: Icons.cloud_off_outlined,
              message:
              'Data gagal dimuat. Periksa koneksi internet dan aturan keamanan Firestore.',
            );
          }

          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          final documents = snapshot.data?.docs ?? [];

          if (documents.isEmpty) {
            return _MessageView(
              icon: widget.icon,
              message:
              'Belum ada data ${widget.title}. Tekan tombol Tambah untuk membuat data baru.',
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
            itemCount: documents.length,
            itemBuilder: (context, index) {
              final document = documents[index];
              final data = document.data();

              final itemTitle =
                  data['title'] as String? ?? 'Tanpa judul';

              final description =
                  data['description'] as String? ?? '';

              final isPublished = data['published'] == true;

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
                          CircleAvatar(
                            backgroundColor: const Color(0xFFFFE8E4),
                            child: Icon(
                              widget.icon,
                              color: accent,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment:
                              CrossAxisAlignment.start,
                              children: [
                                Text(
                                  itemTitle,
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                if (description.isNotEmpty) ...[
                                  const SizedBox(height: 5),
                                  Text(
                                    description,
                                    maxLines: 3,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ],
                                const SizedBox(height: 8),
                                Text(
                                  isPublished
                                      ? 'Dipublikasikan'
                                      : 'Draf',
                                  style: TextStyle(
                                    color: isPublished
                                        ? Colors.green.shade700
                                        : Colors.orange.shade800,
                                    fontWeight: FontWeight.w600,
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
                          OutlinedButton.icon(
                            onPressed: () {
                              _showPreview(context, data);
                            },
                            icon: const Icon(
                              Icons.visibility_outlined,
                            ),
                            label: const Text('Lihat'),
                          ),
                          FilledButton.tonalIcon(
                            onPressed: () {
                              _showForm(
                                context,
                                documentId: document.id,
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
                                document.id,
                                isPublished,
                              );
                            },
                            icon: Icon(
                              isPublished
                                  ? Icons.unpublished_outlined
                                  : Icons.publish_outlined,
                            ),
                            label: Text(
                              isPublished
                                  ? 'Jadikan Draf'
                                  : 'Terbitkan',
                            ),
                          ),
                          OutlinedButton.icon(
                            onPressed: () {
                              _delete(
                                context,
                                document.id,
                                itemTitle,
                              );
                            },
                            icon: const Icon(
                              Icons.delete_outline,
                              color: Colors.red,
                            ),
                            label: const Text(
                              'Hapus',
                              style: TextStyle(
                                color: Colors.red,
                              ),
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

  // FORM TAMBAH DAN EDIT
  Future<void> _showForm(
      BuildContext context, {
        String? documentId,
        Map<String, dynamic>? initialData,
      }) async {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Sesi login berakhir. Silakan login kembali.',
          ),
        ),
      );
      return;
    }

    final result = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) {
        return _LearningContentFormDialog(
          title: widget.title,
          contentLabel: widget.contentLabel,
          urlLabel: widget.urlLabel,
          initialData: initialData,
          isNew: documentId == null,
          onSave: (payload) async {
            if (documentId == null) {
              await _collection.add(payload);
            } else {
              await _collection.doc(documentId).update(payload);
            }
          },
        );
      },
    );

    if (!mounted || !context.mounted) return;

    if (result == true) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '${widget.title} berhasil disimpan.',
          ),
        ),
      );
    }
  }

  // PREVIEW KONTEN
  void _showPreview(
      BuildContext context,
      Map<String, dynamic> data,
      ) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: Text(
            data['title'] as String? ?? 'Preview',
          ),
          content: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  data['description'] as String? ?? '',
                ),
                const SizedBox(height: 16),
                SelectableText(
                  data['content'] as String? ?? 'Belum ada isi.',
                ),
                if ((data['url'] as String? ?? '').isNotEmpty) ...[
                  const SizedBox(height: 16),
                  SelectableText(
                    'Tautan: ${data['url']}',
                  ),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(dialogContext).pop();
              },
              child: const Text('Tutup'),
            ),
          ],
        );
      },
    );
  }

  // TERBITKAN ATAU JADIKAN DRAF
  Future<void> _togglePublished(
      BuildContext context,
      String id,
      bool current,
      ) async {
    try {
      await _collection.doc(id).update({
        'published': !current,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      if (!mounted || !context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            current
                ? 'Konten dipindahkan ke draf.'
                : 'Konten berhasil diterbitkan.',
          ),
        ),
      );
    } on FirebaseException catch (error) {
      if (!mounted || !context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Gagal mengubah status: ${error.message ?? error.code}',
          ),
        ),
      );
    } catch (error) {
      if (!mounted || !context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Terjadi kesalahan: $error',
          ),
        ),
      );
    }
  }

  // HAPUS KONTEN
  Future<void> _delete(
      BuildContext context,
      String id,
      String itemTitle,
      ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Hapus konten?'),
          content: Text(
            'Konten "$itemTitle" akan dihapus secara permanen.',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(dialogContext).pop(false);
              },
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: () {
                Navigator.of(dialogContext).pop(true);
              },
              child: const Text('Hapus'),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !mounted) return;

    try {
      await _collection.doc(id).delete();

      if (!mounted || !context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Konten berhasil dihapus.'),
        ),
      );
    } on FirebaseException catch (error) {
      if (!mounted || !context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Gagal menghapus: ${error.message ?? error.code}',
          ),
        ),
      );
    } catch (error) {
      if (!mounted || !context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Terjadi kesalahan: $error',
          ),
        ),
      );
    }
  }
}

// ======================================================
// DIALOG FORM
// Controller dimiliki oleh dialog dan hanya di-dispose
// ketika widget dialog benar-benar selesai dilepas.
// ======================================================

class _LearningContentFormDialog extends StatefulWidget {
  const _LearningContentFormDialog({
    required this.title,
    required this.contentLabel,
    required this.isNew,
    required this.onSave,
    this.urlLabel,
    this.initialData,
  });

  final String title;
  final String contentLabel;
  final String? urlLabel;
  final bool isNew;
  final Map<String, dynamic>? initialData;
  final Future<void> Function(Map<String, dynamic>) onSave;

  @override
  State<_LearningContentFormDialog> createState() =>
      _LearningContentFormDialogState();
}

class _LearningContentFormDialogState
    extends State<_LearningContentFormDialog> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _titleController;
  late final TextEditingController _descriptionController;
  late final TextEditingController _contentController;
  late final TextEditingController _urlController;

  bool _published = false;
  bool _saving = false;

  @override
  void initState() {
    super.initState();

    final data = widget.initialData;

    _titleController = TextEditingController(
      text: data?['title'] as String? ?? '',
    );

    _descriptionController = TextEditingController(
      text: data?['description'] as String? ?? '',
    );

    _contentController = TextEditingController(
      text: data?['content'] as String? ?? '',
    );

    _urlController = TextEditingController(
      text: data?['url'] as String? ?? '',
    );

    _published = data?['published'] == true;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _contentController.dispose();
    _urlController.dispose();

    super.dispose();
  }

  Future<void> _save() async {
    if (_saving) return;

    if (!_formKey.currentState!.validate()) return;

    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      _showError('Sesi login berakhir. Silakan login kembali.');
      return;
    }

    setState(() {
      _saving = true;
    });

    final payload = <String, dynamic>{
      'title': _titleController.text.trim(),
      'description': _descriptionController.text.trim(),
      'content': _contentController.text.trim(),
      'published': _published,
      'createdBy': user.uid,
      'updatedAt': FieldValue.serverTimestamp(),
    };

    if (widget.isNew) {
      payload['createdAt'] = FieldValue.serverTimestamp();
    }

    if (widget.urlLabel != null) {
      payload['url'] = _urlController.text.trim();
    }

    try {
      await widget.onSave(payload);

      // Pastikan widget masih aktif sebelum menutup dialog.
      if (!mounted) return;

      Navigator.of(context).pop(true);
    } on FirebaseException catch (error) {
      if (!mounted) return;

      setState(() {
        _saving = false;
      });

      _showError(
        'Gagal menyimpan: ${error.message ?? error.code}',
      );
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _saving = false;
      });

      _showError('Terjadi kesalahan: $error');
    }
  }

  void _showError(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(
        widget.isNew
            ? 'Tambah ${widget.title}'
            : 'Edit ${widget.title}',
      ),
      content: SizedBox(
        width: 480,
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: _titleController,
                  enabled: !_saving,
                  decoration: const InputDecoration(
                    labelText: 'Judul',
                    border: OutlineInputBorder(),
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Judul wajib diisi.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _descriptionController,
                  enabled: !_saving,
                  decoration: const InputDecoration(
                    labelText: 'Deskripsi singkat',
                    border: OutlineInputBorder(),
                  ),
                  minLines: 2,
                  maxLines: 3,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _contentController,
                  enabled: !_saving,
                  decoration: InputDecoration(
                    labelText: widget.contentLabel,
                    border: const OutlineInputBorder(),
                    alignLabelWithHint: true,
                  ),
                  minLines: 5,
                  maxLines: 9,
                ),
                if (widget.urlLabel != null) ...[
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _urlController,
                    enabled: !_saving,
                    decoration: InputDecoration(
                      labelText: widget.urlLabel,
                      border: const OutlineInputBorder(),
                    ),
                    keyboardType: TextInputType.url,
                  ),
                ],
                const SizedBox(height: 8),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text(
                    'Publikasikan agar dapat dilihat siswa',
                  ),
                  value: _published,
                  onChanged: _saving
                      ? null
                      : (value) {
                    setState(() {
                      _published = value;
                    });
                  },
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _saving
              ? null
              : () {
            Navigator.of(context).pop(false);
          },
          child: const Text('Batal'),
        ),
        FilledButton(
          onPressed: _saving ? null : _save,
          child: _saving
              ? const SizedBox(
            width: 18,
            height: 18,
            child: CircularProgressIndicator(
              strokeWidth: 2,
            ),
          )
              : const Text('Simpan'),
        ),
      ],
    );
  }
}

// ======================================================
// TAMPILAN KETIKA DATA KOSONG ATAU GAGAL DIMUAT
// ======================================================

class _MessageView extends StatelessWidget {
  const _MessageView({
    required this.icon,
    required this.message,
  });

  final IconData icon;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 48,
              color: Colors.grey,
            ),
            const SizedBox(height: 12),
            Text(
              message,
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
