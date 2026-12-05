import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme/nalar_colors.dart';
import '../../core/theme/nalar_text_styles.dart';
import '../../core/widgets/nalar_app_bar.dart';
import '../../core/widgets/nalar_card.dart';
import '../../data/models/progress_models.dart';
import '../../providers/app_provider.dart';

class ProgressScreen extends StatelessWidget {
  const ProgressScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<AppProvider>(context);
    final overallProgress = provider.overallProgressPercentage;
    final badges = provider.achievementBadges;
    final quizItems = provider.quizProgressItems;
    final activities = provider.progressActivities;

    return Scaffold(
      appBar: const NalarAppBar(title: 'Progres Belajar Siswa'),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ---------- Total progres ----------
              NalarCard(
                padding: const EdgeInsets.all(20),
                backgroundColor: NalarColors.softCoral,
                borderColor: NalarColors.brightCoral.withOpacity(0.3),
                child: Row(
                  children: [
                    Stack(
                      alignment: Alignment.center,
                      children: [
                        SizedBox(
                          width: 80,
                          height: 80,
                          child: CircularProgressIndicator(
                            value: overallProgress / 100.0,
                            strokeWidth: 8,
                            backgroundColor: NalarColors.white,
                            valueColor: const AlwaysStoppedAnimation<Color>(NalarColors.primaryCoral),
                          ),
                        ),
                        Text(
                          '${overallProgress.round()}%',
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: NalarColors.primaryCoral,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(width: 20),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Total Progres Belajar', style: NalarTextStyles.heading2),
                          const SizedBox(height: 4),
                          Text(
                            'Dihitung dari rata-rata progres kuis materi dan project praktikum yang kamu kerjakan.',
                            style: NalarTextStyles.bodySmall,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // ---------- Komponen progres ----------
              Text('Komponen Progres', style: NalarTextStyles.heading2),
              const SizedBox(height: 10),
              _buildComponentCard(
                icon: Icons.quiz_rounded,
                title: 'Kuis Materi',
                percentage: provider.quizProgressPercentage,
                available: provider.hasQuizzes,
                emptyText: 'Belum ada kuis yang diterbitkan guru.',
                summary:
                '${provider.quizCompletedCount} dari ${provider.quizTotalCount} kuis dikerjakan'
                    '${provider.quizCompletedCount > 0 ? ' • rata-rata nilai ${provider.averageMaterialQuizScore}' : ''}',
              ),
              const SizedBox(height: 10),
              _buildComponentCard(
                icon: Icons.construction_rounded,
                title: 'Project Praktikum',
                percentage: provider.projectProgressPercentage,
                available: provider.projectTotalCount > 0,
                emptyText: 'Belum ada project praktikum.',
                summary:
                '${provider.projectCompletedCount} dari ${provider.projectTotalCount} project selesai • '
                    'rata-rata langkah ${provider.projectProgressPercentage.round()}%',
              ),
              const SizedBox(height: 20),

              // ---------- Ringkasan angka ----------
              Text('Ringkasan', style: NalarTextStyles.heading2),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: _buildMetricCard(
                      title: 'Kuis Selesai',
                      value: '${provider.quizCompletedCount} / ${provider.quizTotalCount}',
                      icon: Icons.quiz_rounded,
                      color: NalarColors.primaryCoral,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _buildMetricCard(
                      title: 'Rata-Rata Nilai Kuis',
                      value: '${provider.averageMaterialQuizScore}',
                      icon: Icons.grade_rounded,
                      color: NalarColors.primaryCoral,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: _buildMetricCard(
                      title: 'Project Selesai',
                      value: '${provider.projectCompletedCount} / ${provider.projectTotalCount}',
                      icon: Icons.construction_rounded,
                      color: NalarColors.success,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _buildMetricCard(
                      title: 'Streak Absen',
                      value: '${provider.streakDays} Hari',
                      icon: Icons.local_fire_department_rounded,
                      color: NalarColors.warning,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                'Streak dihitung dari berapa kali kamu melakukan absen.',
                style: NalarTextStyles.caption,
              ),
              const SizedBox(height: 20),

              // ---------- Daftar kuis ----------
              Text('Kuis dari Guru', style: NalarTextStyles.heading2),
              const SizedBox(height: 10),
              if (quizItems.isEmpty)
                Text('Belum ada kuis yang diterbitkan guru.', style: NalarTextStyles.bodySmall)
              else
                ...quizItems.map(_buildQuizItem),
              const SizedBox(height: 20),

              // ---------- Rincian aktivitas ----------
              Text('Rincian Aktivitas', style: NalarTextStyles.heading2),
              const SizedBox(height: 4),
              Text(
                'Riwayat kuis, project praktikum, dan absensi yang sudah kamu kerjakan.',
                style: NalarTextStyles.caption,
              ),
              const SizedBox(height: 10),
              if (activities.isEmpty)
                Text('Belum ada aktivitas. Kerjakan kuis, project, atau absen hari ini!',
                    style: NalarTextStyles.bodySmall)
              else
                ...activities.take(25).map(_buildActivityItem),
              if (activities.length > 25)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text('Menampilkan 25 aktivitas terbaru dari ${activities.length}.',
                      style: NalarTextStyles.caption),
                ),
              const SizedBox(height: 20),

              // ---------- Lencana ----------
              Text('Lencana Pencapaian', style: NalarTextStyles.heading2),
              const SizedBox(height: 10),

              ...badges.map((badge) {
                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: NalarCard(
                    backgroundColor: badge.isUnlocked ? NalarColors.white : NalarColors.background,
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: badge.isUnlocked
                                ? NalarColors.warning.withOpacity(0.15)
                                : NalarColors.border,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            _getBadgeIcon(badge.iconName),
                            color: badge.isUnlocked ? NalarColors.warning : NalarColors.secondaryText,
                            size: 28,
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(badge.title, style: NalarTextStyles.heading3),
                                  ),
                                  if (badge.isUnlocked)
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                      decoration: BoxDecoration(
                                        color: NalarColors.success.withOpacity(0.12),
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: const Text(
                                        'Terbuka',
                                        style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: NalarColors.success),
                                      ),
                                    ),
                                ],
                              ),
                              const SizedBox(height: 2),
                              Text(badge.description, style: NalarTextStyles.bodySmall),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  // -------------------------------------------------------------------
  Widget _buildComponentCard({
    required IconData icon,
    required String title,
    required double percentage,
    required bool available,
    required String emptyText,
    required String summary,
  }) {
    return NalarCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: NalarColors.primaryCoral, size: 20),
              const SizedBox(width: 8),
              Expanded(child: Text(title, style: NalarTextStyles.heading3)),
              Text(
                available ? '${percentage.round()}%' : '-',
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                  color: NalarColors.primaryCoral,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: available ? percentage / 100.0 : 0,
              minHeight: 8,
              backgroundColor: NalarColors.border,
              valueColor: const AlwaysStoppedAnimation<Color>(NalarColors.primaryCoral),
            ),
          ),
          const SizedBox(height: 8),
          Text(available ? summary : emptyText, style: NalarTextStyles.bodySmall),
        ],
      ),
    );
  }

  Widget _buildQuizItem(QuizProgressItem item) {
    final done = item.isDone;
    final color = done ? NalarColors.success : NalarColors.secondaryText;

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: NalarCard(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            Icon(
              done ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded,
              color: color,
              size: 22,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(item.info.title, style: NalarTextStyles.heading3.copyWith(fontSize: 13)),
                  const SizedBox(height: 2),
                  Text(
                    done
                        ? '${item.result!.correct}/${item.result!.total} soal benar'
                        : 'Belum dikerjakan',
                    style: NalarTextStyles.caption,
                  ),
                ],
              ),
            ),
            if (done)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: NalarColors.success.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  'Nilai ${item.result!.score}',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: NalarColors.success,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildActivityItem(ProgressActivity a) {
    late final IconData icon;
    late final Color color;
    switch (a.type) {
      case ActivityType.quiz:
        icon = Icons.quiz_rounded;
        color = NalarColors.primaryCoral;
        break;
      case ActivityType.project:
        icon = Icons.construction_rounded;
        color = NalarColors.success;
        break;
      case ActivityType.attendance:
        icon = Icons.event_available_rounded;
        color = NalarColors.warning;
        break;
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: NalarCard(
        padding: const EdgeInsets.all(12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: color.withOpacity(0.12),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: color, size: 18),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(a.title, style: NalarTextStyles.heading3.copyWith(fontSize: 13)),
                  const SizedBox(height: 2),
                  Text(a.detail, style: NalarTextStyles.bodySmall),
                  if (a.date != null) ...[
                    const SizedBox(height: 2),
                    Text(_formatDateTime(a.date!), style: NalarTextStyles.caption),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMetricCard({
    required String title,
    required String value,
    required IconData icon,
    required Color color,
  }) {
    return NalarCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: color, size: 20),
              const SizedBox(width: 6),
              Expanded(child: Text(title, style: NalarTextStyles.caption)),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            value,
            style: NalarTextStyles.heading1.copyWith(fontSize: 20, color: NalarColors.charcoal),
          ),
        ],
      ),
    );
  }

  String _formatDateTime(DateTime d) {
    String two(int n) => n.toString().padLeft(2, '0');
    return '${d.day}/${d.month}/${d.year} ${two(d.hour)}:${two(d.minute)}';
  }

  IconData _getBadgeIcon(String iconName) {
    switch (iconName) {
      case 'school':
        return Icons.school_rounded;
      case 'task_alt':
        return Icons.task_alt_rounded;
      case 'stars':
        return Icons.stars_rounded;
      case 'local_fire_department':
        return Icons.local_fire_department_rounded;
      case 'construction':
        return Icons.construction_rounded;
      default:
        return Icons.emoji_events_rounded;
    }
  }
}