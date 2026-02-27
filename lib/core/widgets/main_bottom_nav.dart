import 'package:flutter/material.dart';
import '../localization/app_localizations.dart';

class MainBottomNav extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTap;

  const MainBottomNav({
    super.key,
    required this.currentIndex,
    required this.onTap,
  });

  /// Construye la barra inferior reutilizable para navegación principal.
  @override
  Widget build(BuildContext context) {
    return Theme(
      data: Theme.of(context).copyWith(splashColor: Colors.transparent, highlightColor: Colors.transparent),
      child: BottomNavigationBar(
        currentIndex: currentIndex,
        onTap: onTap,
        type: BottomNavigationBarType.fixed,
        elevation: 0,
        iconSize: 31,
        backgroundColor: const Color(0xFF171734),
        selectedItemColor: const Color(0xFF5AA8FF),
        unselectedItemColor: Colors.white70,
        selectedFontSize: 15,
        unselectedFontSize: 15,
        selectedLabelStyle: const TextStyle(fontWeight: FontWeight.w500, height: 1.25),
        unselectedLabelStyle: const TextStyle(fontWeight: FontWeight.w500, height: 1.25),
        items: [
          BottomNavigationBarItem(
            icon: const Icon(Icons.home_rounded),
            activeIcon: const Icon(Icons.home_rounded),
            label: context.tr('home'),
          ),
          BottomNavigationBarItem(
            icon: const Icon(Icons.bar_chart_rounded),
            activeIcon: const Icon(Icons.bar_chart_rounded),
            label: context.tr('statistics'),
          ),
          BottomNavigationBarItem(
            icon: const Icon(Icons.access_time_filled_rounded),
            activeIcon: const Icon(Icons.access_time_filled_rounded),
            label: context.tr('history'),
          ),
          BottomNavigationBarItem(
            icon: const Icon(Icons.contacts_rounded),
            activeIcon: const Icon(Icons.contacts_rounded),
            label: context.tr('contacts'),
          ),
          BottomNavigationBarItem(
            icon: const Icon(Icons.settings_rounded),
            activeIcon: const Icon(Icons.settings_rounded),
            label: context.tr('settings'),
          ),
        ],
        showSelectedLabels: true,
        showUnselectedLabels: true,
        selectedIconTheme: const IconThemeData(size: 31),
        unselectedIconTheme: const IconThemeData(size: 31),
      ),
    );
  }
}