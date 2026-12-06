import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:share_plus/share_plus.dart';
import '../../data/database_helper.dart';
import '../../models/models.dart';
import '../../services/pdf_service.dart';
import '../../services/whatsapp_service.dart';

class RecordsScreen extends StatefulWidget {
  final SchoolSettings settings;
  const RecordsScreen({super.key, required this.settings});
  @override
  State<RecordsScreen> createState() => _RecordsScreenState();
}

class _RecordsScreenState extends State<RecordsScreen> {
  final _db = DatabaseHelper.instance;
  int? _classId;
  String _date = DateFormat('yyyy-MM-dd').format(DateTime.now());

  Future<void> _pickDate() async {
    final d = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
      locale: const Locale('ar'),
    );
    if (d != null) {
      setState(() => _date = DateFormat('yyyy-MM-dd').format(d));
    }
  }

  Future<void> _exportPdf(ClassRoom c, Map<int, String?> statusByStudent,
      Map<int, Student> studentsById) async {
    final rows = studentsById.entries
        .map((e) => MapEntry(e.value, statusByStudent[e.key]))
        .toList();
    final file = await PdfService.classAttendanceSheet(
      settings: widget.settings,
      classRoom: c,
      date: _date,
      rows: rows,
    );
    if (mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('تم إنشاء الملف: ${file.path}')));
      showModalBottomSheet(
        context: context,
        builder: (_) => SafeArea(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            ListTile(
              leading: const Icon(Icons.print),
              title: const Text('طباعة'),
              onTap: () => PdfService.printFile(file),
            ),
            ListTile(
              leading: const Icon(Icons.share),
              title: const Text('مشاركة / حفظ PDF'),
              onTap: () {
                Share.shareXFiles([XFile(file.path)]);
                Navigator.pop(context);
              },
            ),
          ]),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(12),
          child: Row(children: [
            Expanded(
              child: FutureBuilder<List<ClassRoom>>(
                future: _db.getClasses(),
                builder: (_, snap) => DropdownButtonFormField<int?>(
                  value: _classId,
                  decoration: const InputDecoration(
                      labelText: 'الفصل', filled: true),
                  items: [
                    const DropdownMenuItem(value: null, child: Text('جميع الفصول')),
                    for (final c in snap.data ?? [])
                      DropdownMenuItem(value: c.id, child: Text(c.name)),
                  ],
                  onChanged: (v) => setState(() => _classId = v),
                ),
              ),
            ),
            const SizedBox(width: 8),
            OutlinedButton.icon(
              onPressed: _pickDate,
              icon: const Icon(Icons.calendar_month),
              label: Text(_date),
            ),
          ]),
        ),
        Expanded(
          child: FutureBuilder<List<AttendanceRecord>>(
            future: _db.getAttendance(date: _date, classId: _classId),
            builder: (_, snap) {
              if (!snap.hasData) return const Center(child: CircularProgressIndicator());
              final records = snap.data!;
              if (records.isEmpty) {
                return const Center(child: Text('لا توجد سجلات في هذا اليوم'));
              }
              return FutureBuilder<List<Student>>(
                future: _db.getStudents(),
                builder: (_, sSnap) {
                  if (!sSnap.hasData) return const SizedBox();
                  final studentsById = {for (var s in sSnap.data!) s.id!: s};
                  final statusByStudent = <int, String?>{};
                  final classes = <ClassRoom>[];
                  return FutureBuilder<List<ClassRoom>>(
                    future: _db.getClasses(),
                    builder: (_, cSnap) {
                      if (cSnap.hasData) classes.addAll(cSnap.data!);
                      final classById = {for (var c in classes) c.id!: c};
                      return ListView.builder(
                        padding: const EdgeInsets.all(12),
                        itemCount: records.length,
                        itemBuilder: (_, i) {
                          final r = records[i];
                          final st = studentsById[r.studentId];
                          statusByStudent[r.studentId] = r.status;
                          final color = switch (r.status) {
                            'absent' => Colors.red,
                            'late' => Colors.orange,
                            _ => Colors.green,
                          };
                          final label = WhatsappService.statusLabel(r.status);
                          return Card(
                            child: ListTile(
                              leading: Icon(Icons.circle, color: color, size: 14),
                              title: Text(st?.name ?? 'طالب محذوف'),
                              subtitle: Text(
                                  '${classById[st?.classId]?.name ?? ''} • ${r.period}${r.note != null && r.note!.isNotEmpty ? ' • ملاحظة: ${r.note}' : ''}'),
                              trailing: Chip(
                                label: Text(label),
                                backgroundColor: color.withOpacity(0.15),
                                labelStyle: TextStyle(color: color),
                              ),
                            ),
                          );
                        },
                      );
                    },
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
            child: FilledButton.icon(
              onPressed: () async {
                if (_classId == null) {
                  ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('اختر فصلاً محدداً لتصدير الكشف')));
                  return;
                }
                final classes = await _db.getClasses();
                final c = classes.firstWhere((e) => e.id == _classId);
                final students = await _db.getStudents(classId: _classId);
                final records =
                    await _db.getAttendance(date: _date, classId: _classId);
                final status = {for (var r in records) r.studentId: r.status};
                _exportPdf(c, status, {for (var s in students) s.id!: s});
              },
              icon: const Icon(Icons.picture_as_pdf),
              label: const Text('تصدير كشف الحضور PDF'),
            ),
          ),
        ),
      ],
    );
  }
}
