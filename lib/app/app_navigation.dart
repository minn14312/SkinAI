
import 'package:flutter/material.dart';

import '../features/home/home_screen.dart';
import '../features/questionnaire/questionnaire_screen.dart';
import '../features/skin_profile/skin_profile_screen.dart';
import '../features/face_scan/face_scan_screen.dart';
import '../features/progress/scan_history_screen.dart';
import '../features/discover/discover_screen.dart';

class AppNavigation extends StatefulWidget {
  const AppNavigation({super.key});

  @override
  State<AppNavigation> createState() => _AppNavigationState();
}

class _AppNavigationState extends State<AppNavigation> {
  int _selectedIndex = 0;

  final GlobalKey<DiscoverScreenState> _discoverKey =
      GlobalKey<DiscoverScreenState>();

  // Open the questionnaire screen.
  Future<void> _openQuestionnaire() async {
    final completed = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (context) => const QuestionnaireScreen(),
      ),
    );

    if (!mounted) return;

    if (completed == true) {
      // Refresh Discover recommendations.
      await _discoverKey.currentState?.refresh();

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Your questionnaire was saved successfully!'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final List<Widget> pages = [
      HomeScreen(
        onQuestionnaireTap: _openQuestionnaire,
        onScanTap: () {
          setState(() {
            _selectedIndex = 1;
          });
        },
        onDiscoverTap: () {
          setState(() {
            _selectedIndex = 2;
          });
        },
      ),

      FaceScanScreen(isActive: _selectedIndex == 1),

      DiscoverScreen(
        key: _discoverKey,
        onQuestionnaireTap: _openQuestionnaire,
      ),

      ScanHistoryScreen(isActive: _selectedIndex == 3),

      SkinProfileScreen(isActive: _selectedIndex == 4),
    ];

    return Scaffold(
      body: SafeArea(
        child: IndexedStack(
          index: _selectedIndex,
          children: pages,
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (index) {
          final previousIndex = _selectedIndex;

          setState(() {
            _selectedIndex = index;
          });

          // Refresh Discover when returning from another tab.
          if (index == 2 && previousIndex != 2) {
            _discoverKey.currentState?.refresh();
          }
        },
        
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.camera_alt_outlined),
            selectedIcon: Icon(Icons.camera_alt),
            label: 'Scan',
          ),
          NavigationDestination(
            icon: Icon(Icons.shopping_bag_outlined),
            selectedIcon: Icon(Icons.shopping_bag),
            label: 'Discover',
          ),
          NavigationDestination(
            icon: Icon(Icons.trending_up),
            selectedIcon: Icon(Icons.trending_up),
            label: 'Progress',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person),
            label: 'Profile',
          ),
        ],
      ),
    );
  }
}
