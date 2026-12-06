import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../core/theme.dart';
import '../../data/database_helper.dart';
import '../../models/models.dart';
import 'attendance_screen.dart';
import 'history_screen.dart';
import '../about_screen.dart';

class TeacherHome extends StatefulWidget {
  final UserRole role; // femaleTeacher | maleTeacher
  final SchoolSettings settings;
  const TeacherHome({super.key, required this.role, required this.settings});
  @override
  State<TeacherHome> createState() => _TeacherHomeState();
}

class _TeacherHomeState extends State<TeacherHome> {
  final _db = DatabaseHelper.instance;
  int _index = 0;

  Color get _accent => widget.role == UserRole.femaleTeacher
      ? AppColors.femalePink
      : AppColors.maleBlue;

  @override
  Widget build(BuildContext context) {
    final gender = widget.role == UserRole.femaleTeacher ? 'female' : 'male';
    final pages = [
      AttendanceScreen(role: widget.role, settings: widget.settings),
      HistoryScreen(gender: gender),
      const AboutScreen(),
    ];
    const titles = ['رصد الحضور', 'السجل السابق', 'حول'];

    return Scaffold(
      appBar: AppBar(
        title: Text('${widget.settings.schoolName} – ${titles[_index]}'),
        backgroundColor: _accent,
        foregroundColor: Colors.white,
      ),
      body: Container(
        color: (widget.role == UserRole.femaleTeacher
                ? AppColors.femalePinkLight
                : AppColors.maleBlueLight)
            .withOpacity(0.4),
        child: pages[_index],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.fact_check), label: 'الرصد'),
          NavigationDestination(icon: Icon(Icons.history), label: 'السجل'),
          NavigationDestination(icon: Icon(Icons.info), label: 'حول'),
        ],
      ),
    );
  }
}
