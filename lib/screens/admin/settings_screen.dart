import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import '../../data/database_helper.dart';
import '../../models/models.dart';

class SettingsScreen extends StatefulWidget {
  final SchoolSettings settings;
  final ValueChanged<SchoolSettings> onChanged;
  const SettingsScreen(
      {super.key, required this.settings, required this.onChanged});
  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _db = DatabaseHelper.instance;
  late SchoolSettings _s;
  late TextEditingController _schoolName;
  late TextEditingController _threshold;
  late TextEditingController _rules;
  late TextEditingController _template;
  late TextEditingController _adminPass;
  late TextEditingController _femalePass;
  late TextEditingController _malePass;
  List<String> _periods = [];

  @override
  void initState() {
    super.initState();
    _s = widget.settings;
    _schoolName = TextEditingController(text: _s.schoolName);
    _threshold = TextEditingController(text: '${_s.absenceThreshold}');
    _rules = TextEditingController(text: _s.rulesText);
    _template = TextEditingController(text: _s.whatsappTemplate);
    _adminPass = TextEditingController(text: _s.adminPassword);
    _femalePass = TextEditingController(text: _s.femaleTeacherPassword);
    _malePass = TextEditingController(text: _s.maleTeacherPassword);
    _loadPeriods();
  }

  Future<void> _loadPeriods() async {
    _periods = await _db.getPeriods();
    if (mounted) setState(() {});
  }

  Future<void> _save() async {
    _s = SchoolSettings(
      schoolName: _schoolName.text.trim().isEmpty
          ? 'اسم المدرسة'
          : _schoolName.text.trim(),
      logoPath: _s.logoPath,
      absenceThreshold: int.tryParse(_threshold.text) ?? 10,
      rulesText: _rules.text,
      whatsappTemplate: _template.text,
      adminPassword: _adminPass.text.trim().isEmpty ? '147' : _adminPass.text.trim(),
      femaleTeacherPassword:
          _femalePass.text.trim().isEmpty ? '334' : _femalePass.text.trim(),
      maleTeacherPassword:
          _malePass.text.trim().isEmpty ? '771' : _malePass.text.trim(),
    );
    await _db.saveSettings(_s);
    await _db.savePeriods(_periods);
    widget.onChanged(_s);
    if (mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('تم حفظ الإعدادات')));
    }
  }

  Future<void> _pickLogo() async {
    final res = await FilePicker.platform.pickFiles(type: FileType.image);
    if (res != null && res.files.single.path != null) {
      final dir = await getApplicationDocumentsDirectory();
      final dest = File('${dir.path}/school_logo.png');
      await dest.writeAsBytes(File(res.files.single.path!).readAsBytesSync());
      setState(() => _s.logoPath = dest.path);
    }
  }

  Future<void> _exportBackup() async {
    final json = await _db.exportBackup();
    final dir = await getApplicationDocumentsDirectory();
    final file = File('${dir.path}/backup_smart_reports.json');
    await file.writeAsString(json);
    if (mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('تم إنشاء نسخة احتياطية: ${file.path}')));
      Share.shareXFiles([XFile(file.path)]);
    }
  }

  Future<void> _importBackup() async {
    final res = await FilePicker.platform.pickFiles(type: FileType.any);
    if (res != null && res.files.single.path != null) {
      try {
        final json = File(res.files.single.path!).readAsStringSync();
        await _db.importBackup(json);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('تمت استعادة النسخة الاحتياطية بنجاح')));
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context)
              .showSnackBar(SnackBar(content: Text('فشلت الاستعادة: $e')));
        }
      }
    }
  }

  void _editPeriods() {
    final ctrl = TextEditingController(text: _periods.join('\n'));
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('الحصص الدراسية (سطر لكل حصة)'),
        content: TextField(
          controller: ctrl,
          maxLines: 10,
          decoration: const InputDecoration(border: OutlineInputBorder()),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('إلغاء')),
          FilledButton(
            onPressed: () {
              setState(() => _periods = ctrl.text
                  .split('\n')
                  .map((e) => e.trim())
                  .where((e) => e.isNotEmpty)
                  .toList());
              Navigator.pop(context);
            },
            child: const Text('حفظ'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(12),
      children: [
        const _SectionTitle('بيانات المدرسة'),
        TextField(
            controller: _schoolName,
            decoration: const InputDecoration(
                labelText: 'اسم المدرسة', filled: true)),
        const SizedBox(height: 8),
        Row(children: [
          if (_s.logoPath != null && File(_s.logoPath!).existsSync())
            Padding(
              padding: const EdgeInsets.only(left: 8),
              child: Image.file(File(_s.logoPath!),
                  width: 48, height: 48, fit: BoxFit.contain),
            ),
          Expanded(
            child: OutlinedButton.icon(
                onPressed: _pickLogo,
                icon: const Icon(Icons.image),
                label: const Text('اختيار شعار المدرسة')),
          ),
        ]),
        const _SectionTitle('كلمات المرور'),
        TextField(
            controller: _adminPass,
            decoration: const InputDecoration(
                labelText: 'كلمة مرور المدير', filled: true)),
        const SizedBox(height: 8),
        TextField(
            controller: _femalePass,
            decoration: const InputDecoration(
                labelText: 'كلمة مرور المعلمات', filled: true)),
        const SizedBox(height: 8),
        TextField(
            controller: _malePass,
            decoration: const InputDecoration(
                labelText: 'كلمة مرور المعلمين', filled: true)),
        const _SectionTitle('نظام الحضور واللائحة'),
        TextField(
            controller: _threshold,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
                labelText: 'نسبة الغياب المحددة (%)', filled: true)),
        const SizedBox(height: 8),
        TextField(
            controller: _rules,
            maxLines: 5,
            decoration: const InputDecoration(
                labelText: 'اللائحة والإجراءات المدرسية',
                hintText: 'اكتب الإجراء المستحق حسب نسبة الغياب...',
                filled: true)),
        const _SectionTitle('قالب رسالة واتساب'),
        TextField(
            controller: _template,
            maxLines: 4,
            decoration: const InputDecoration(
                labelText: 'الرسالة الجاهزة',
                hintText: 'المتغيرات: {name} {date} {status}',
                filled: true)),
        const SizedBox(height: 8),
        OutlinedButton.icon(
            onPressed: _editPeriods,
            icon: const Icon(Icons.schedule),
            label: Text('تعديل الحصص الدراسية (${_periods.length})')),
        const _SectionTitle('النسخ الاحتياطي'),
        Row(children: [
          Expanded(
            child: OutlinedButton.icon(
                onPressed: _exportBackup,
                icon: const Icon(Icons.backup),
                label: const Text('تصدير نسخة')),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: OutlinedButton.icon(
                onPressed: _importBackup,
                icon: const Icon(Icons.restore),
                label: const Text('استعادة نسخة')),
          ),
        ]),
        const SizedBox(height: 20),
        SizedBox(
          width: double.infinity,
          height: 50,
          child: FilledButton.icon(
              onPressed: _save,
              icon: const Icon(Icons.save),
              label: const Text('حفظ جميع الإعدادات')),
        ),
      ],
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String text;
  const _SectionTitle(this.text);
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Text(text,
            style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: Colors.black87)),
      );
}
