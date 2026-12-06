import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../data/database_helper.dart';
import '../../models/models.dart';
import '../../services/whatsapp_service.dart';

class HistoryScreen extends StatefulWidget {
  final String gender;
  const HistoryScreen({super.key, required this.gender});
  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  final _db = DatabaseHelper.instance;
  int? _classId;
  String? _date;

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

  @override
  Widget build(BuildContext context) {
    return Column(children: [
      Padding(
        padding: const EdgeInsets.all(12),
        child: Row(children: [
          Expanded(
            child: FutureBuilder<List<ClassRoom>>(
              future: _db.getClasses(),
              builder: (_, snap) => DropdownButtonFormField<int>(
                value: _classId,
                decoration: const InputDecoration(
                    labelText: 'الفصل', filled: true),
                items: [
                  for (final c in (snap.data ?? []).where((c) =>
                      c.gender == 'mixed' || c.gender == widget.gender))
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
              label: Text(_date ?? 'كل الأيام')),
        ]),
      ),
      Expanded(
        child: FutureBuilder<List<AttendanceRecord>>(
          future: _db.getAttendance(date: _date, classId: _classId),
          builder: (_, snap) {
            if (!snap.hasData) return const Center(child: CircularProgressIndicator());
            final records = snap.data!;
            if (records.isEmpty) {
              return const Center(child: Text('لا توجد سجلات سابقة'));
            }
            return FutureBuilder<List<Student>>(
              future: _db.getStudents(),
              builder: (_, sSnap) {
                final byId = {for (var s in sSnap.data ?? []) s.id!: s};
                return ListView.builder(
                  padding: const EdgeInsets.all(12),
                  itemCount: records.length,
                  itemBuilder: (_, i) {
                    final r = records[i];
                    final st = byId[r.studentId];
                    final color = switch (r.status) {
                      'absent' => Colors.red,
                      'late' => Colors.orange,
                      _ => Colors.green,
                    };
                    return Card(
                      child: ListTile(
                        leading: Icon(Icons.circle, color: color, size: 14),
                        title: Text(st?.name ?? 'طالب محذوف'),
                        subtitle: Text('${r.date} • ${r.period}'
                            '${r.note?.isNotEmpty == true ? ' • ${r.note}' : ''}'),
                        trailing: Chip(
                          label: Text(WhatsappService.statusLabel(r.status)),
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
        ),
      ),
    ]);
  }
}
