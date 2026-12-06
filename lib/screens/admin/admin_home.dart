import 'package:flutter/material.dart';
import '../../core/theme.dart';
import '../../models/models.dart';
import 'classes_screen.dart';
import 'students_screen.dart';
import 'teachers_screen.dart';
import 'records_screen.dart';
import 'reports_screen.dart';
import 'settings_screen.dart';
import '../about_screen.dart';

class AdminHome extends StatefulWidget {
  final SchoolSettings settings;
  const AdminHome({super.key, required this.settings});
  @override
  State<AdminHome> createState() => _AdminHomeState();
}

class _AdminHomeState extends State<AdminHome> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final pages = [
      ClassesScreen(settings: widget.settings),
      StudentsScreen(settings: widget.settings),
      TeachersScreen(settings: widget.settings),
      RecordsScreen(settings: widget.settings),
      ReportsScreen(settings: widget.settings),
      SettingsScreen(settings: widget.settings,
          onChanged: (s) => setState(() {})),
      const AboutScreen(),
    ];
    const titles = ['الفصول', 'الطلاب', 'المعلمون', 'سجل الحضور', 'التقارير', 'الإعدادات', 'حول'];

    return Scaffold(
      appBar: AppBar(
        title: Text('${widget.settings.schoolName} – ${titles[_index]}'),
        backgroundColor: AppColors.adminBlack,
        foregroundColor: AppColors.adminGold,
      ),
      body: Container(
        color: AppColors.adminGold.withOpacity(0.05),
        child: pages[_index],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.class_), label: 'الفصول'),
          NavigationDestination(icon: Icon(Icons.people), label: 'الطلاب'),
          NavigationDestination(icon: Icon(Icons.badge), label: 'المعلمون'),
          NavigationDestination(icon: Icon(Icons.fact_check), label: 'السجل'),
          NavigationDestination(icon: Icon(Icons.bar_chart), label: 'التقارير'),
          NavigationDestination(icon: Icon(Icons.settings), label: 'الإعدادات'),
          NavigationDestination(icon: Icon(Icons.info), label: 'حول'),
        ],
      ),
    );
  }
}
