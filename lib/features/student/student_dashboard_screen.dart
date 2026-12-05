import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../providers/app_provider.dart';
import '../../core/widgets/nalar_bottom_navigation.dart';

import '../home/home_screen.dart';
import 'teacher_materials_screen.dart';
import '../simulations/simulation_selector_screen.dart';
import '../video/video_list_screen.dart';
import '../menu/menu_screen.dart';

class StudentDashboardScreen extends StatefulWidget {
  const StudentDashboardScreen({super.key});

  @override
  State<StudentDashboardScreen> createState() =>
      _StudentDashboardScreenState();
}

class _StudentDashboardScreenState
    extends State<StudentDashboardScreen> {
  bool _exitDialogOpen = false;

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AppProvider>();

    final pages = [
      const HomeScreen(),
      const TeacherMaterialsScreen(),
      const SimulationSelectorScreen(),
      const VideoListScreen(),
      const MenuScreen(),
    ];

    final currentIndex =
    provider.currentBottomNavIndex.clamp(0, pages.length - 1);

    return PopScope<Object?>(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop || !mounted) return;

        // Jika sedang berada di tab selain Home,
        // Back akan mengarahkan pengguna ke Home.
        if (provider.currentBottomNavIndex != 0) {
          provider.setBottomNavIndex(0);
          return;
        }

        // Jika berada di Home, tampilkan dialog keluar.
        _showExitDialog();
      },
      child: Scaffold(
        body: IndexedStack(
          index: currentIndex,
          children: pages,
        ),
        bottomNavigationBar: NalarBottomNavigation(
          currentIndex: currentIndex,
          onTap: provider.setBottomNavIndex,
        ),
      ),
    );
  }

  Future<void> _showExitDialog() async {
    if (_exitDialogOpen || !mounted) return;

    _exitDialogOpen = true;

    try {
      final shouldExit = await showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Keluar dari NALAR?'),
          content: const Text(
            'Apakah kamu yakin ingin keluar dari aplikasi?',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(dialogContext).pop(false);
              },
              child: const Text('Tidak'),
            ),
            TextButton(
              onPressed: () {
                Navigator.of(dialogContext).pop(true);
              },
              child: const Text('Ya, keluar'),
            ),
          ],
        ),
      );

      if (shouldExit == true && mounted) {
        await SystemNavigator.pop();
      }
    } finally {
      _exitDialogOpen = false;
    }
  }
}