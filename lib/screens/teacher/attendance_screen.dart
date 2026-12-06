import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../core/theme.dart';
import '../../data/database_helper.dart';
import '../../models/models.dart';
import '../../services/whatsapp_service.dart';

/// دورة الحالات بالضغط: غائب → متأخر → حاضر
const _cycle = ['absent', 'late', 'present'];

class AttendanceScreen extends StatefulWidget {
  final UserRole role;
  final SchoolSettings settings;
  const AttendanceScreen(
      {super.key, required this.role, required this.settings});
  @override
  State<AttendanceScreen> createState() => _AttendanceScreenState();
}

class _AttendanceScreenState extends State<AttendanceScreen> {
  final _db = DatabaseHelper.instance;
  int? _classId;
  String _period = '';
  String _date = DateFormat('yyyy-MM-dd').format(DateTime.now());
  List<String> _periods = [];
  Map<int, String> _status = {}; // studentId -> status
  Map<int, String?> _notes = {};
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    _periods = await _db.getPeriods();
    if (_periods.isNotEmpty) _period = _periods.first;
    if (mounted) setState(() {});
  }

  Future<void> _loadExisting() async {
    if (_classId == null) return;
    final records = await _db.getAttendance(date: _date, classId: _classId);
    setState(() {
      _status = {
        for (final r in records.where((r) => r.period == _period))
          r.studentId: r.status
      };
      _notes = {
        for (final r in records.where((r) => r.period == _period))
          r.studentId: r.note
      };
      _loaded = true;
    });
  }

  Future<void> _pickDate() async {
    final d = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
      locale: const Locale('ar'),
    );
    if (d != null) {
      setState(() {
        _date = DateFormat('yyyy-MM-dd').format(d);
        _loaded = false;
      });
      _loadExisting();
    }
  }

  Future<void> _save() async {
    if (_classId == null || _period.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('اختر الفصل والحصة أولاً')));
      return;
    }
    final students = await _db.getStudents(
        classId: _classId,
        gender: widget.role == UserRole.femaleTeacher ? 'female' : 'male');
    final absentStudents = students.where((s) => _status[s.id] == 'absent');
    for (final s in students) {
      final st = _status[s.id] ?? 'present';
      await _db.upsertAttendance(AttendanceRecord(
        studentId: s.id!,
        date: _date,
        period: _period,
        status: st,
        note: _notes[s.id],
      ));
    }
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تم رفع نتائج الرصد إلى لوحة المدير')));
      // اقتراح إرسال إشعارات لأولياء أمور الغائبين والمتأخرين
      final notify = absentStudents.where((s) => s.parentPhone.isNotEmpty);
      final lateStudents = students.where(
          (s) => _status[s.id] == 'late' && s.parentPhone.isNotEmpty);
      final toNotify = [...notify, ...lateStudents];
      if (toNotify.isNotEmpty) {
        _offerNotifications(toNotify);
      }
    }
  }

  void _offerNotifications(List<Student> students) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('إرسال إشعارات أولياء الأمور'),
        content: Text(
            'يوجد ${students.length} من الطلاب الغائبين/المتأخرين لديهم أرقام مسجلة. هل تريد فتح واتساب لإشعارهم؟'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('لاحقاً')),
          FilledButton(
            onPressed: () {
              Navigator.pop(context);
              for (final s in students) {
                WhatsappService.sendToParent(
                  phone: s.parentPhone,
                  studentName: s.name,
                  date: _date,
                  status: _status[s.id] ?? 'absent',
                  settings: widget.settings,
                );
              }
            },
            child: const Text('فتح واتساب'),
          ),
        ],
      ),
    );
  }

  Future<void> _editNote(Student s) async {
    final ctrl = TextEditingController(text: _notes[s.id]);
    final saved = await showDialog<String>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text('ملاحظة على ${s.name}'),
        content: TextField(
          controller: ctrl,
          maxLines: 3,
          decoration: const InputDecoration(
              hintText: 'اكتب الملاحظة...', border: OutlineInputBorder()),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('إلغاء')),
          FilledButton(
              onPressed: () => Navigator.pop(context, ctrl.text),
              child: const Text('حفظ')),
        ],
      ),
    );
    if (saved != null && s.id != null) {
      setState(() => _notes[s.id!] = saved.trim());
    }
  }

  Future<void> _sendNow(Student s) async {
    final st = _status[s.id] ?? 'absent';
    final ok = await WhatsappService.sendToParent(
      phone: s.parentPhone,
      studentName: s.name,
      date: _date,
      status: st,
      settings: widget.settings,
    );
    if (!ok && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تعذر فتح واتساب — تحقق من تثبيته')));
    }
  }

  Color _statusColor(String? s) => switch (s) {
        'absent' => Colors.red,
        'late' => Colors.orange,
        'present' => Colors.green,
        _ => Colors.grey.shade400,
      };

  String _statusLabel(String? s) => switch (s) {
        'absent' => 'غائب',
        'late' => 'متأخر',
        'present' => 'حاضر',
        _ => 'لم يُرصد',
      };

  @override
  Widget build(BuildContext context) {
    final gender = widget.role == UserRole.femaleTeacher ? 'female' : 'male';
    final accent = widget.role == UserRole.femaleTeacher
        ? AppColors.femalePink
        : AppColors.maleBlue;

    return Column(children: [
      Padding(
        padding: const EdgeInsets.all(12),
        child: Column(children: [
          Row(children: [
            Expanded(
              child: FutureBuilder<List<ClassRoom>>(
                future: _db.getClasses(),
                builder: (_, snap) => DropdownButtonFormField<int>(
                  value: _classId,
                  decoration: const InputDecoration(
                      labelText: 'الفصل الدراسي', filled: true),
                  items: [
                    for (final c in (snap.data ?? []).where((c) =>
                        c.gender == 'mixed' || c.gender == gender))
                      DropdownMenuItem(value: c.id, child: Text(c.name)),
                  ],
                  onChanged: (v) {
                    setState(() {
                      _classId = v;
                      _loaded = false;
                    });
                    _loadExisting();
                  },
                ),
              ),
            ),
            const SizedBox(width: 8),
            OutlinedButton.icon(
                onPressed: _pickDate,
                icon: const Icon(Icons.calendar_month),
                label: Text(_date)),
          ]),
          const SizedBox(height: 8),
          DropdownButtonFormField<String>(
            value: _period.isEmpty ? null : _period,
            decoration:
                const InputDecoration(labelText: 'الحصة', filled: true),
            items: [
              for (final p in _periods)
                DropdownMenuItem(value: p, child: Text(p)),
            ],
            onChanged: (v) {
              setState(() => _period = v!);
              _loadExisting();
            },
          ),
        ]),
      ),
      Expanded(
        child: _classId == null
            ? const Center(child: Text('اختر الفصل لعرض قائمة الطلاب'))
            : FutureBuilder<List<Student>>(
                future: _db.getStudents(classId: _classId, gender: gender),
                builder: (_, snap) {
                  if (!snap.hasData) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  final students = snap.data!;
                  if (!_loaded) _loadExisting();
                  if (students.isEmpty) {
                    return const Center(
                        child: Text('لا يوجد طلاب في هذا الفصل'));
                  }
                  return ListView.builder(
                    padding: const EdgeInsets.all(12),
                    itemCount: students.length,
                    itemBuilder: (_, i) {
                      final s = students[i];
                      final st = _status[s.id];
                      final hasNote = _notes[s.id]?.isNotEmpty == true;
                      return Card(
                        child: ListTile(
                          onTap: () {
                            // ضغطة واحدة: غائب → متأخر → حاضر
                            final cur = st == null ? -1 : _cycle.indexOf(st);
                            final next = _cycle[(cur + 1) % _cycle.length];
                            setState(() => _status[s.id!] = next);
                          },
                          leading: CircleAvatar(
                            backgroundColor: _statusColor(st).withOpacity(0.2),
                            child: Text('${i + 1}'),
                          ),
                          title: Row(children: [
                            Flexible(child: Text(s.name)),
                            if (hasNote)
                              const Padding(
                                padding: EdgeInsets.only(right: 6),
                                child: Icon(Icons.note, size: 16),
                              ),
                          ]),
                          subtitle: Text(
                              '${_statusLabel(st)} • ضغطة للتبديل: غائب ← متأخر ← حاضر',
                              style: TextStyle(
                                  fontSize: 11,
                                  color: _statusColor(st))),
                          trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                            IconButton(
                              tooltip: 'ملاحظة',
                              icon: const Icon(Icons.note_add, size: 20),
                              onPressed: () => _editNote(s),
                            ),
                            if (s.parentPhone.isNotEmpty)
                              IconButton(
                                tooltip: 'إشعار ولي الأمر عبر واتساب',
                                icon: const Icon(Icons.chat, size: 20, color: Colors.green),
                                onPressed: () => _sendNow(s),
                              ),
                          ]),
                        ),
                      );
                    },
                  );
                },
              ),
      ),
      Padding(
        padding: const EdgeInsets.all(12),
        child: SizedBox(
          width: double.infinity,
          height: 50,
          child: FilledButton.icon(
            onPressed: _save,
            icon: const Icon(Icons.cloud_upload),
            label: const Text('حفظ ورفع نتائج الرصد'),
            style: FilledButton.styleFrom(backgroundColor: accent),
          ),
        ),
      ),
    ]);
  }
}
