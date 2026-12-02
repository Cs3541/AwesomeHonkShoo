import 'package:awesome_honk_shoo_app/views/day_overview.dart';
import 'package:flutter/material.dart';

import 'home_screen.dart';

class MainNavigationScreen extends StatefulWidget {
  const MainNavigationScreen({super.key});

  @override
  State<MainNavigationScreen> createState() => _MainNavigationScreenState();
}

class _MainNavigationScreenState extends State<MainNavigationScreen> {
  int _selectedIndex = 0;
  bool _isSleeping = false;

  void _onSleepStatusChanged(bool isSleeping) {
    setState(() {
      _isSleeping = isSleeping;
    });
  }

  void _onItemTapped(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

  bool _isNapping = false;

  void _onNapStatusChanged(bool isNapping) {
    setState(() {
      _isNapping = isNapping;
    });
  }

  @override
  Widget build(BuildContext context) {
    // Keep only the primary Home and Review destinations in bottom navigation.
    // The calendar is opened from Day Overview when the user needs another date.
    final List<Widget> _screens = [
      HomeScreen(
        isSleeping: _isSleeping,
        onSleepStatusChanged: _onSleepStatusChanged,
        isNapping: _isNapping,
        onNapStatusChanged: _onNapStatusChanged,
      ),
      DayOverviewScreen(isActive: _selectedIndex == 1),
    ];

    return Scaffold(
      // Keep Home and Day Overview state alive while switching tabs.
      body: IndexedStack(index: _selectedIndex, children: _screens),

      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _selectedIndex,
        onTap: _onItemTapped,

        backgroundColor: _isSleeping || _isNapping
            ? const Color(0xFF151326)
            : Colors.white,

        selectedItemColor: _isSleeping || _isNapping
            ? Colors.white
            : Colors.deepPurple,

        unselectedItemColor: _isSleeping || _isNapping
            ? Colors.white54
            : Colors.grey,

        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.home), label: 'Home'),

          BottomNavigationBarItem(
            icon: Icon(Icons.nightlight_round_outlined),
            label: 'Review',
          ),
        ],
      ),
    );
  }
}
