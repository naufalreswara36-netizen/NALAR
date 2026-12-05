
import 'dart:async';
import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../data/local/nalar_storage.dart';
import '../data/demo/demo_data.dart';
import '../data/models/user_profile.dart';
import '../data/models/module_model.dart';
import '../data/models/quiz_model.dart';
import '../data/models/borrowing_model.dart';
import '../data/models/project_model.dart';
import '../data/models/checkin_model.dart';
import '../data/models/notification_model.dart';
import '../data/models/badge_model.dart';
import '../data/models/progress_models.dart';

class AppProvider extends ChangeNotifier {
  final NalarStorage storage;
  final bool enableCloudSync;

  late UserProfile _profile;
  late Set<String> _completedSubchapters;
  late Set<int> _completedModules;
  late List<QuizResult> _quizResults;
  late List<BorrowingRecord> _borrowings;
  late List<StudentProject> _projects;
  late List<AttendanceCheckIn> _checkIns;
  late List<NalarNotification> _notifications;

  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _borrowSub;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>?
  _quizMaterialsSub;

  final Map<String,
      StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>>
  _quizResultSubs = {};

  Map<String, QuizMaterialInfo> _quizMaterials = {};
  final Map<String, MaterialQuizProgress> _quizProgress = {};

  late int _streakDays;
  late double _learningHours;
  late bool _notificationsEnabled;

  int _currentBottomNavIndex = 0;

  AppProvider(
      this.storage, {
        this.enableCloudSync = false,
      }) {
    _loadAllData();

    if (enableCloudSync) {
      _pullFromCloud();
      _listenBorrowings();
      _listenQuizProgress();
    }
  }

  // ============================================================
  // INISIALISASI DATA
  // ============================================================

  /// Membuat template proyek baru dengan seluruh checklist belum selesai.
  ///
  /// Fungsi ini hanya dipakai sebagai data awal apabila akun belum
  /// memiliki data proyek tersimpan.
  ///
  /// Data proyek yang sudah tersimpan tidak akan di-reset.
  List<StudentProject> _createFreshProjectTemplates() {
    return DemoData.studentProjects.map((project) {
      return StudentProject(
        id: project.id,
        title: project.title,
        description: project.description,
        objective: project.objective,
        targetDate: project.targetDate,
        checklist: project.checklist.map((item) {
          return ProjectChecklistItem(
            id: item.id,
            taskName: item.taskName,
            isCompleted: false,
            completedAt: null,
          );
        }).toList(),
        studentNotes: '',
        isCompleted: false,
      );
    }).toList();
  }

  void _loadAllData() {
    _profile = storage.getUserProfile();

    _completedSubchapters = storage.getCompletedSubchapters();
    _completedModules = storage.getCompletedModules();

    _quizResults = storage.getQuizResults();
    _borrowings = storage.getBorrowings();

    // Akun siswa baru memperoleh template proyek dengan progres 0%.
    // Jika akun sudah memiliki data lokal, data lamanya tetap digunakan.
    _projects = storage.getStudentProjects(
      enableCloudSync
          ? _createFreshProjectTemplates()
          : DemoData.studentProjects,
    );

    // Data check_1 adalah data contoh, bukan absensi asli.
    _checkIns = storage
        .getCheckIns()
        .where((c) => c.id != 'check_1')
        .toList();

    _notifications = storage.getNotifications(
      DemoData.initialNotifications,
    );

    _streakDays = storage.getStreakDays();
    _learningHours = storage.getTotalLearningHours();
    _notificationsEnabled = storage.getNotificationsEnabled();
  }

  // ============================================================
  // GETTERS
  // ============================================================

  UserProfile get profile => _profile;

  Set<String> get completedSubchapters => _completedSubchapters;
  Set<int> get completedModules => _completedModules;

  List<QuizResult> get quizResults => _quizResults;
  List<BorrowingRecord> get borrowings => _borrowings;
  List<StudentProject> get projects => _projects;
  List<AttendanceCheckIn> get checkIns => _checkIns;
  List<NalarNotification> get notifications => _notifications;

  int get streakDays {
    return _checkIns
        .map((c) => DateTime(
      c.date.year,
      c.date.month,
      c.date.day,
    ))
        .toSet()
        .length;
  }

  double get learningHours => _learningHours;

  bool get notificationsEnabled => _notificationsEnabled;

  int get currentBottomNavIndex => _currentBottomNavIndex;

  List<LearningModule> get allModules => DemoData.modules;

  void setBottomNavIndex(int index) {
    _currentBottomNavIndex = index;
    notifyListeners();
  }

  // ============================================================
  // FIRESTORE
  // ============================================================

  DocumentReference<Map<String, dynamic>>? get _cloudDoc {
    final uid = FirebaseAuth.instance.currentUser?.uid;

    if (!enableCloudSync || uid == null) {
      return null;
    }

    return FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .collection('progress')
        .doc('main');
  }

  /// Mengambil data progres dari Firestore.
  ///
  /// Apabila dokumen cloud belum memiliki field projects,
  /// data proyek lokal tetap dipertahankan.
  Future<void> _pullFromCloud() async {
    final doc = _cloudDoc;

    if (doc == null) return;

    try {
      final snap = await doc.get();
      final data = snap.data();

      if (data == null) {
        // Dokumen cloud baru. Kirim data lokal yang sudah tersedia.
        await _pushToCloud();
        return;
      }

      _completedSubchapters = List<String>.from(
        data['completedSubchapters'] ?? const [],
      ).toSet();

      _completedModules = List<dynamic>.from(
        data['completedModules'] ?? const [],
      ).map((e) => (e as num).toInt()).toSet();

      _streakDays =
          (data['streakDays'] as num?)?.toInt() ?? _streakDays;

      _learningHours =
          (data['learningHours'] as num?)?.toDouble() ??
              _learningHours;

      final quiz = List<String>.from(
        data['quizResults'] ?? const [],
      );

      _quizResults = quiz
          .map(
            (e) => QuizResult.fromJson(
          jsonDecode(e) as Map<String, dynamic>,
        ),
      )
          .toList();

      // Ambil proyek cloud hanya jika field projects tersedia.
      // Jika belum ada, jangan menimpa proyek lokal yang lama.
      if (data['projects'] is List) {
        final cloudProjects =
        List<dynamic>.from(data['projects']);

        _projects = cloudProjects.map((item) {
          return StudentProject.fromJson(
            Map<String, dynamic>.from(item as Map),
          );
        }).toList();

        await storage.saveStudentProjects(_projects);
      }

      await storage.saveCompletedSubchapters(
        _completedSubchapters,
      );

      await storage.saveCompletedModules(
        _completedModules,
      );

      await storage.saveQuizResults(_quizResults);

      await storage.saveStreakDays(_streakDays);

      await storage.saveTotalLearningHours(_learningHours);

      // Pastikan data proyek lokal lama yang belum ada di cloud
      // ikut dikirim tanpa di-reset.
      await _pushToCloud();

      notifyListeners();
    } catch (e) {
      debugPrint('Sinkronisasi cloud (ambil) gagal: $e');
    }
  }

  /// Mengirim seluruh progres ke Firestore.
  Future<void> _pushToCloud() async {
    final doc = _cloudDoc;

    if (doc == null) return;

    try {
      await doc.set({
        'completedSubchapters':
        _completedSubchapters.toList(),

        'completedModules':
        _completedModules.toList(),

        'quizResults': _quizResults
            .map((e) => jsonEncode(e.toJson()))
            .toList(),

        // Data proyek praktikum ikut disinkronkan.
        'projects': _projects
            .map((project) => project.toJson())
            .toList(),

        'streakDays': _streakDays,
        'learningHours': _learningHours,

        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      debugPrint('Sinkronisasi cloud (kirim) gagal: $e');
    }
  }

  // ============================================================
  // UPDATE PROFILE
  // ============================================================

  Future<void> updateProfile(UserProfile newProfile) async {
    final user = FirebaseAuth.instance.currentUser;

    try {
      if (enableCloudSync && user != null) {
        await FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid)
            .update({
          'nama': newProfile.name,
          'kelas': newProfile.studentClass,
          'bio': newProfile.bio,
          'avatar': newProfile.avatar,
          'profileUpdatedAt': FieldValue.serverTimestamp(),
        });
      }

      _profile = newProfile;

      await storage.saveUserProfile(newProfile);

      notifyListeners();
    } catch (e) {
      debugPrint('Gagal menyimpan profil: $e');
      rethrow;
    }
  }

  // ============================================================
  // SUBCHAPTER & MODULE
  // ============================================================

  bool isSubchapterCompleted(String subChapterId) {
    return _completedSubchapters.contains(subChapterId);
  }

  bool isModuleCompleted(int moduleId) {
    return _completedModules.contains(moduleId);
  }

  Future<void> markSubchapterCompleted(
      int moduleId,
      String subChapterId,
      ) async {
    _completedSubchapters.add(subChapterId);

    await storage.saveCompletedSubchapters(
      _completedSubchapters,
    );

    final module = DemoData.modules.firstWhere(
          (m) => m.id == moduleId,
      orElse: () => DemoData.modules.first,
    );

    final allDone = module.subChapters.every(
          (sub) => _completedSubchapters.contains(sub.id),
    );

    if (allDone && !_completedModules.contains(moduleId)) {
      _completedModules.add(moduleId);

      await storage.saveCompletedModules(
        _completedModules,
      );

      _learningHours += 0.5;

      await storage.saveTotalLearningHours(
        _learningHours,
      );

      await addNotification(
        title: 'Modul Selesai!',
        body:
        'Selamat! Kamu telah menyelesaikan modul "${module.title}".',
        category: NotificationCategory.learning,
      );
    }

    notifyListeners();
    await _pushToCloud();
  }

  Future<void> setLastOpened(
      int moduleId,
      String subchapterId,
      ) async {
    await storage.saveLastOpened(
      moduleId,
      subchapterId,
    );
  }

  int get lastOpenedModuleId =>
      storage.getLastOpenedModuleId();

  String get lastOpenedSubchapterId =>
      storage.getLastOpenedSubchapterId();

  // ============================================================
  // QUIZ RESULTS
  // ============================================================

  Future<void> recordQuizResult(QuizResult result) async {
    _quizResults.insert(0, result);

    await storage.saveQuizResults(_quizResults);

    if (result.score >= 70 &&
        !_completedModules.contains(result.moduleId)) {
      _completedModules.add(result.moduleId);

      await storage.saveCompletedModules(
        _completedModules,
      );
    }

    _learningHours += 0.2;

    await storage.saveTotalLearningHours(
      _learningHours,
    );

    await addNotification(
      title: 'Kuis Selesai',
      body:
      'Nilai Kuis "${result.moduleTitle}": ${result.score}/100.',
      category: NotificationCategory.learning,
    );

    notifyListeners();
    await _pushToCloud();
  }

  int get averageQuizScore {
    if (_quizResults.isEmpty) return 0;

    final sum = _quizResults.fold(
      0,
          (prev, element) => prev + element.score,
    );

    return (sum / _quizResults.length).round();
  }

  // ============================================================
  // ATTENDANCE
  // ============================================================

  bool get isCheckedInToday {
    final now = DateTime.now();

    return _checkIns.any((c) =>
    c.date.year == now.year &&
        c.date.month == now.month &&
        c.date.day == now.day);
  }

  Future<bool> checkInToday() async {
    if (isCheckedInToday) return false;

    final now = DateTime.now();

    final timeStr =
        '${now.hour.toString().padLeft(2, '0')}:'
        '${now.minute.toString().padLeft(2, '0')} WIB';

    final newCheckIn = AttendanceCheckIn(
      id: 'check_${now.millisecondsSinceEpoch}',
      date: now,
      status: 'Hadir',
      timeString: timeStr,
    );

    _checkIns.insert(0, newCheckIn);

    await storage.saveCheckIns(_checkIns);

    _streakDays = streakDays;

    await storage.saveStreakDays(_streakDays);

    await addNotification(
      title: 'Check-In Berhasil',
      body:
      'Pencatatan absensi harian berhasil disimpan pada $timeStr.',
      category: NotificationCategory.attendance,
    );

    notifyListeners();
    await _pushToCloud();

    return true;
  }

  // ============================================================
  // BORROWINGS
  // ============================================================

  void _listenBorrowings() {
    final uid = FirebaseAuth.instance.currentUser?.uid;

    if (!enableCloudSync || uid == null) return;

    _borrowSub = FirebaseFirestore.instance
        .collection('borrowings')
        .where('studentId', isEqualTo: uid)
        .snapshots()
        .listen((snap) async {
      final previous = {
        for (final b in _borrowings) b.id: b.status
      };

      final updated = snap.docs
          .map(
            (d) => BorrowingRecord.fromFirestore(
          d.id,
          d.data(),
        ),
      )
          .toList()
        ..sort((a, b) => b.id.compareTo(a.id));

      for (final r in updated) {
        final old = previous[r.id];

        if (old != null && old != r.status) {
          await _notifyBorrowingStatus(r);
        }
      }

      _borrowings = updated;

      await storage.saveBorrowings(_borrowings);

      notifyListeners();
    }, onError: (e) {
      debugPrint('Sinkronisasi peminjaman gagal: $e');
    });
  }

  Future<void> _notifyBorrowingStatus(
      BorrowingRecord r,
      ) async {
    switch (r.status) {
      case BorrowStatus.approved:
        await addNotification(
          title: 'Peminjaman Disetujui',
          body:
          'Guru menyetujui peminjaman "${r.itemName}" '
              '(${r.quantity} unit). Silakan ambil alat sesuai jadwal.',
          category: NotificationCategory.borrowing,
        );
        break;

      case BorrowStatus.rejected:
        final reason = (r.teacherNote ?? '').isEmpty
            ? ''
            : ' Alasan: ${r.teacherNote}';

        await addNotification(
          title: 'Peminjaman Ditolak',
          body:
          'Pengajuan peminjaman "${r.itemName}" ditolak oleh guru.$reason',
          category: NotificationCategory.borrowing,
        );
        break;

      case BorrowStatus.returned:
        await addNotification(
          title: 'Pengembalian Dicatat',
          body:
          'Alat "${r.itemName}" sudah dicatat dikembalikan. Terima kasih!',
          category: NotificationCategory.borrowing,
        );
        break;

      default:
        break;
    }
  }

  Future<bool> addBorrowing(
      BorrowingRecord record,
      ) async {
    final uid = FirebaseAuth.instance.currentUser?.uid;

    if (enableCloudSync && uid != null) {
      try {
        await FirebaseFirestore.instance
            .collection('borrowings')
            .doc(record.id)
            .set(record.toFirestoreCreate(uid))
            .timeout(const Duration(seconds: 8));
      } on TimeoutException {
        // Sedang offline.
      } on FirebaseException catch (e) {
        debugPrint(
          'Gagal mengirim peminjaman: ${e.code} ${e.message}',
        );
        return false;
      }
    } else {
      _borrowings.insert(0, record);

      await storage.saveBorrowings(_borrowings);
    }

    await addNotification(
      title: 'Pengajuan Peminjaman Terkirim',
      body:
      'Permintaan peminjaman alat "${record.itemName}" menunggu persetujuan guru.',
      category: NotificationCategory.borrowing,
    );

    notifyListeners();

    return true;
  }

  Future<void> cancelBorrowing(String id) async {
    if (enableCloudSync &&
        FirebaseAuth.instance.currentUser != null) {
      try {
        await FirebaseFirestore.instance
            .collection('borrowings')
            .doc(id)
            .delete()
            .timeout(const Duration(seconds: 8));
      } on TimeoutException {
        // Antrean offline.
      } on FirebaseException catch (e) {
        debugPrint(
          'Gagal membatalkan peminjaman: ${e.code} ${e.message}',
        );
      }

      return;
    }

    _borrowings.removeWhere((b) => b.id == id);

    await storage.saveBorrowings(_borrowings);

    notifyListeners();
  }

  // ============================================================
  // PROJECT PRAKTIKUM
  // ============================================================

  Future<void> toggleProjectChecklist(
      String projectId,
      String checklistId,
      ) async {
    final projIndex = _projects.indexWhere(
          (p) => p.id == projectId,
    );

    if (projIndex == -1) return;

    final checklist = _projects[projIndex].checklist;

    final checkIndex = checklist.indexWhere(
          (c) => c.id == checklistId,
    );

    if (checkIndex == -1) return;

    checklist[checkIndex].isCompleted =
    !checklist[checkIndex].isCompleted;

    checklist[checkIndex].completedAt =
    checklist[checkIndex].isCompleted
        ? DateTime.now()
        : null;

    if (checklist.every((c) => c.isCompleted)) {
      _projects[projIndex].isCompleted = true;

      await addNotification(
        title: 'Project Selesai!',
        body:
        'Selamat! Seluruh tugas pada project '
            '"${_projects[projIndex].title}" telah tuntas.',
        category: NotificationCategory.project,
      );
    } else {
      _projects[projIndex].isCompleted = false;
    }

    // Simpan ke penyimpanan lokal.
    await storage.saveStudentProjects(_projects);

    // Sinkronkan juga ke Firestore.
    await _pushToCloud();

    notifyListeners();
  }

  Future<void> updateProjectNotes(
      String projectId,
      String notes,
      ) async {
    final projIndex = _projects.indexWhere(
          (p) => p.id == projectId,
    );

    if (projIndex == -1) return;

    _projects[projIndex].studentNotes = notes;

    await storage.saveStudentProjects(_projects);

    await _pushToCloud();

    notifyListeners();
  }

  // ============================================================
  // NOTIFICATIONS
  // ============================================================

  Future<void> addNotification({
    required String title,
    required String body,
    required NotificationCategory category,
  }) async {
    final newNotif = NalarNotification(
      id: 'notif_${DateTime.now().microsecondsSinceEpoch}',
      title: title,
      body: body,
      category: category,
      timestamp: DateTime.now(),
      isRead: false,
    );

    _notifications.insert(0, newNotif);

    await storage.saveNotifications(_notifications);

    notifyListeners();
  }

  Future<void> markNotificationRead(String id) async {
    final index = _notifications.indexWhere(
          (n) => n.id == id,
    );

    if (index == -1) return;

    _notifications[index].isRead = true;

    await storage.saveNotifications(_notifications);

    notifyListeners();
  }

  int get unreadNotificationCount =>
      _notifications.where((n) => !n.isRead).length;

  // ============================================================
  // SETTINGS
  // ============================================================

  Future<void> toggleNotificationsEnabled(bool val) async {
    _notificationsEnabled = val;

    await storage.saveNotificationsEnabled(val);

    notifyListeners();
  }

  Future<void> resetLearningData() async {
    await storage.resetLearningData();

    _completedSubchapters.clear();
    _completedModules.clear();
    _quizResults.clear();

    _streakDays = 1;
    _learningHours = 0.0;

    notifyListeners();

    await _pushToCloud();
  }

  Future<void> clearAllData() async {
    await storage.clearAllDemoData();

    _loadAllData();

    notifyListeners();
  }

  // ============================================================
  // PROGRES BELAJAR - KUIS
  // ============================================================

  void _listenQuizProgress() {
    final uid = FirebaseAuth.instance.currentUser?.uid;

    if (!enableCloudSync || uid == null) return;

    final fs = FirebaseFirestore.instance;

    _quizMaterialsSub = fs
        .collection('materials')
        .where('published', isEqualTo: true)
        .snapshots()
        .listen((snap) {
      final current = <String, QuizMaterialInfo>{};

      for (final d in snap.docs) {
        final data = d.data();

        if (data['quizPublished'] == true) {
          current[d.id] = QuizMaterialInfo.fromMap(
            d.id,
            data,
          );
        }
      }

      _quizMaterials = current;

      for (final id in _quizResultSubs.keys.toList()) {
        if (!current.containsKey(id)) {
          _quizResultSubs.remove(id)?.cancel();
          _quizProgress.remove(id);
        }
      }

      for (final id in current.keys) {
        if (_quizResultSubs.containsKey(id)) continue;

        _quizResultSubs[id] = fs
            .collection('materials')
            .doc(id)
            .collection('results')
            .doc(uid)
            .snapshots()
            .listen((doc) {
          final data = doc.data();

          if (data == null) {
            _quizProgress.remove(id);
          } else {
            _quizProgress[id] =
                MaterialQuizProgress.fromMap(id, data);
          }

          notifyListeners();
        }, onError: (e) {
          debugPrint(
            'Pemantauan hasil kuis gagal ($id): $e',
          );
        });
      }

      notifyListeners();
    }, onError: (e) {
      debugPrint('Pemantauan daftar kuis gagal: $e');
    });
  }

  bool get hasQuizzes => _quizMaterials.isNotEmpty;

  int get quizTotalCount => _quizMaterials.length;

  int get quizCompletedCount =>
      _quizProgress.keys
          .where(_quizMaterials.containsKey)
          .length;

  double get quizProgressPercentage =>
      quizTotalCount == 0
          ? 0.0
          : (quizCompletedCount / quizTotalCount) * 100.0;

  int get averageMaterialQuizScore {
    final scores = _quizProgress.entries
        .where((e) => _quizMaterials.containsKey(e.key))
        .map((e) => e.value.score)
        .toList();

    if (scores.isEmpty) return 0;

    return (scores.reduce((a, b) => a + b) /
        scores.length)
        .round();
  }

  List<QuizProgressItem> get quizProgressItems {
    final items = _quizMaterials.values
        .map(
          (m) => QuizProgressItem(
        info: m,
        result: _quizProgress[m.id],
      ),
    )
        .toList();

    items.sort((a, b) {
      final na = a.info.moduleNumber;
      final nb = b.info.moduleNumber;

      if (na != null && nb != null && na != nb) {
        return na.compareTo(nb);
      }

      if (na != null && nb == null) return -1;
      if (na == null && nb != null) return 1;

      return a.info.title
          .toLowerCase()
          .compareTo(b.info.title.toLowerCase());
    });

    return items;
  }

  // ============================================================
  // PROGRES BELAJAR - PROJECT
  // ============================================================

  int get projectTotalCount => _projects.length;

  int get projectCompletedCount =>
      _projects.where((p) => p.isCompleted).length;

  double get projectProgressPercentage {
    if (_projects.isEmpty) return 0.0;

    final total = _projects.fold<double>(
      0.0,
          (sum, project) => sum + project.progressPercentage,
    );

    return total / _projects.length;
  }

  // ============================================================
  // TOTAL PROGRES
  // ============================================================

  double get overallProgressPercentage {
    final parts = <double>[];

    if (hasQuizzes) {
      parts.add(quizProgressPercentage);
    }

    if (_projects.isNotEmpty) {
      parts.add(projectProgressPercentage);
    }

    if (parts.isEmpty) return 0.0;

    final avg =
        parts.reduce((a, b) => a + b) / parts.length;

    return avg.clamp(0.0, 100.0).toDouble();
  }

  // ============================================================
  // RINCIAN AKTIVITAS
  // ============================================================

  List<ProgressActivity> get progressActivities {
    final list = <ProgressActivity>[];

    // Aktivitas kuis.
    for (final entry in _quizProgress.entries) {
      final info = _quizMaterials[entry.key];

      if (info == null) continue;

      final r = entry.value;

      list.add(
        ProgressActivity(
          type: ActivityType.quiz,
          title: 'Mengerjakan kuis: ${info.title}',
          detail:
          'Nilai ${r.score} • ${r.correct}/${r.total} soal benar',
          date: r.submittedAt,
        ),
      );
    }

    // Aktivitas proyek praktikum.
    for (final project in _projects) {
      for (final item in project.checklist) {
        if (!item.isCompleted) continue;

        list.add(
          ProgressActivity(
            type: ActivityType.project,
            title: 'Menyelesaikan langkah: ${item.taskName}',
            detail: 'Project: ${project.title}',
            date: item.completedAt,
          ),
        );
      }
    }

    // Aktivitas absensi.
    for (final c in _checkIns) {
      list.add(
        ProgressActivity(
          type: ActivityType.attendance,
          title: 'Absen ${c.status.toLowerCase()}',
          detail: c.timeString.isEmpty
              ? 'Absensi harian'
              : 'Pukul ${c.timeString}',
          date: c.date,
        ),
      );
    }

    list.sort((a, b) {
      final da = a.date;
      final db = b.date;

      if (da == null && db == null) return 0;
      if (da == null) return 1;
      if (db == null) return -1;

      return db.compareTo(da);
    });

    return list;
  }

  // ============================================================
  // ACHIEVEMENT BADGES
  // ============================================================

  List<AchievementBadge> get achievementBadges {
    return [
      AchievementBadge(
        id: 'b1',
        title: 'Kuis Pertama',
        description:
        'Mengerjakan kuis materi untuk pertama kali.',
        iconName: 'school',
        isUnlocked: quizCompletedCount > 0,
      ),
      AchievementBadge(
        id: 'b2',
        title: 'Semua Kuis Selesai',
        description:
        'Mengerjakan seluruh kuis yang diterbitkan guru.',
        iconName: 'task_alt',
        isUnlocked:
        hasQuizzes && quizCompletedCount == quizTotalCount,
      ),
      AchievementBadge(
        id: 'b3',
        title: 'Ahli Kuis Dasar',
        description:
        'Mendapatkan nilai sempurna (100) pada salah satu kuis.',
        iconName: 'stars',
        isUnlocked:
        _quizProgress.values.any((q) => q.score == 100),
      ),
      AchievementBadge(
        id: 'b4',
        title: 'Rajin Absen',
        description: 'Sudah absen minimal 3 hari.',
        iconName: 'local_fire_department',
        isUnlocked: streakDays >= 3,
      ),
      AchievementBadge(
        id: 'b5',
        title: 'Teknisi Lab',
        description:
        'Menyelesaikan project praktikum atau mengajukan peminjaman alat lab.',
        iconName: 'construction',
        isUnlocked:
        projectCompletedCount > 0 || _borrowings.isNotEmpty,
      ),
    ];
  }

  // ============================================================
  // DISPOSE
  // ============================================================

  @override
  void dispose() {
    _borrowSub?.cancel();
    _quizMaterialsSub?.cancel();

    for (final subscription in _quizResultSubs.values) {
      subscription.cancel();
    }

    super.dispose();
  }
}
