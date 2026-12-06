import 'package:flutter/material.dart';
import '../core/theme.dart';
import '../data/database_helper.dart';
import '../models/models.dart';
import 'admin/admin_home.dart';
import 'teacher/teacher_home.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _passwordCtrl = TextEditingController();
  UserRole _role = UserRole.admin;
  SchoolSettings? _settings;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    _settings = await DatabaseHelper.instance.getSettings();
    if (mounted) setState(() {});
  }

  void _login() {
    final s = _settings!;
    final pass = _passwordCtrl.text.trim();
    String correct;
    switch (_role) {
      case UserRole.admin:
        correct = s.adminPassword;
        break;
      case UserRole.femaleTeacher:
        correct = s.femaleTeacherPassword;
        break;
      case UserRole.maleTeacher:
        correct = s.maleTeacherPassword;
        break;
    }
    if (pass == correct) {
      Widget home;
      if (_role == UserRole.admin) {
        home = AdminHome(settings: s);
      } else {
        home = TeacherHome(role: _role, settings: s);
      }
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => home),
      );
    } else {
      setState(() => _error = 'كلمة المرور غير صحيحة');
    }
  }

  Color get _accent => switch (_role) {
        UserRole.admin => AppColors.adminGold,
        UserRole.femaleTeacher => AppColors.femalePink,
        UserRole.maleTeacher => AppColors.maleBlue,
      };

  Color get _bg => switch (_role) {
        UserRole.admin => AppColors.adminBlack,
        UserRole.femaleTeacher => AppColors.femalePinkLight,
        UserRole.maleTeacher => AppColors.maleBlueLight,
      };

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                children: [
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: _role == UserRole.admin
                          ? AppColors.adminGold
                          : Colors.white,
                      shape: BoxShape.circle,
                      boxShadow: const [BoxShadow(blurRadius: 12, color: Colors.black26)],
                    ),
                    child: Icon(Icons.school,
                        size: 56,
                        color: _role == UserRole.admin
                            ? AppColors.adminBlack
                            : _accent),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'منصة التقارير الذكية',
                    style: TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.bold,
                      color: _role == UserRole.admin
                          ? AppColors.adminGold
                          : _accent,
                    ),
                  ),
                  Text('نظام إدارة الحضور والغياب المدرسي',
                      style: TextStyle(
                          color: _role == UserRole.admin
                              ? Colors.white70
                              : Colors.black54)),
                  const SizedBox(height: 24),
                  SegmentedButton<UserRole>(
                    segments: const [
                      ButtonSegment(
                          value: UserRole.admin,
                          label: Text('المدير'),
                          icon: Icon(Icons.admin_panel_settings)),
                      ButtonSegment(
                          value: UserRole.femaleTeacher,
                          label: Text('المعلمات'),
                          icon: Icon(Icons.woman)),
                      ButtonSegment(
                          value: UserRole.maleTeacher,
                          label: Text('المعلمين'),
                          icon: Icon(Icons.man)),
                    ],
                    selected: {_role},
                    onSelectionChanged: (v) =>
                        setState(() => _role = v.first),
                    style: ButtonStyle(
                      backgroundColor: WidgetStateProperty.resolveWith((s) =>
                          s.contains(WidgetState.selected)
                              ? _accent
                              : Colors.transparent),
                      foregroundColor: WidgetStateProperty.resolveWith((s) =>
                          s.contains(WidgetState.selected)
                              ? Colors.white
                              : _accent),
                    ),
                  ),
                  const SizedBox(height: 20),
                  TextField(
                    controller: _passwordCtrl,
                    obscureText: true,
                    keyboardType: TextInputType.number,
                    style: TextStyle(
                        color: _role == UserRole.admin
                            ? Colors.white
                            : Colors.black),
                    decoration: InputDecoration(
                      labelText: 'كلمة المرور',
                      errorText: _error,
                      prefixIcon: Icon(Icons.lock, color: _accent),
                      labelStyle: TextStyle(
                          color: _role == UserRole.admin
                              ? Colors.white70
                              : Colors.black54),
                      filled: true,
                      fillColor: _role == UserRole.admin
                          ? Colors.white12
                          : Colors.white,
                      border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14)),
                    ),
                    onSubmitted: (_) => _login(),
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: ElevatedButton.icon(
                      onPressed: _settings == null ? null : _login,
                      icon: const Icon(Icons.login),
                      label: const Text('تسجيل الدخول',
                          style: TextStyle(fontSize: 18)),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _accent,
                        foregroundColor:
                            _role == UserRole.admin ? Colors.black : Colors.white,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14)),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
