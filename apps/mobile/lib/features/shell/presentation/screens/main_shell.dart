import 'package:flutter/material.dart';

import 'package:secpat_mobile/features/duty/presentation/screens/duty_home_screen.dart';
import 'package:secpat_mobile/features/incident/presentation/screens/incident_report_screen.dart';
import 'package:secpat_mobile/features/incident/presentation/screens/urgent_inbox_screen.dart';
import 'package:secpat_mobile/features/patrol/presentation/screens/patrol_screen.dart';
import 'package:secpat_mobile/features/shell/presentation/screens/profile_screen.dart';
import 'package:secpat_mobile/features/shell/presentation/widgets/bottom_nav_bar.dart';
import 'package:secpat_mobile/features/shell/presentation/widgets/sync_status_action.dart';

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _selectedIndex = 0;

  static Widget _createScreen(int index) {
    switch (index) {
      case 1:
        return const PatrolScreen();
      case 2:
        return const IncidentReportScreen();
      case 3:
        return const UrgentInboxScreen();
      case 4:
        return const ProfileScreen();
      default:
        return const DutyHomeScreen();
    }
  }

  // Tab dimaterialkan saat pertama dikunjungi; setelah itu tetap hidup
  // di IndexedStack (state tab tidak hilang saat pindah).
  final List<Widget> _screens = [
    _createScreen(0),
    const SizedBox.shrink(),
    const SizedBox.shrink(),
    const SizedBox.shrink(),
    const SizedBox.shrink(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('SecPat'),
        actions: const [SyncStatusAction()],
      ),
      body: IndexedStack(
        index: _selectedIndex,
        children: _screens,
      ),
      bottomNavigationBar: SecPatBottomNavBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (index) {
          if (_screens[index] is SizedBox) {
            _screens[index] = _createScreen(index);
          }
          setState(() {
            _selectedIndex = index;
          });
        },
      ),
    );
  }
}
