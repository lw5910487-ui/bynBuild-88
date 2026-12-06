import 'package:flutter/material.dart';
import '../../data/database_helper.dart';
import '../../models/models.dart';

class TeachersScreen extends StatefulWidget {
  final SchoolSettings settings;
  const TeachersScreen({super.key, required this.settings});
  @override
  State<TeachersScreen> createState() => _TeachersScreenState();
}

class _TeachersScreenState extends State<TeachersScreen> {
  final _db = DatabaseHelper.instance;

  void _edit([Teacher? t]) {
    final nameCtrl = TextEditingController(text: t?.name ?? '');
    String type = t?.type ?? 'male';
    showDialog(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (ctx, setD) => AlertDialog(
          title: Text(t == null ? 'إضافة معلم/ة' : 'تعديل'),
          content: Column(mainAxisSize: MainAxisSize.min, children: [
            TextField(
                controller: nameCtrl,
                decoration: const InputDecoration(labelText: 'الاسم')),
            const SizedBox(height: 8),
            DropdownButtonFormField<String>(
              value: type,
              decoration: const InputDecoration(labelText: 'النوع'),
              items: const [
                DropdownMenuItem(value: 'male', child: Text('معلم')),
                DropdownMenuItem(value: 'female', child: Text('معلمة')),
              ],
              onChanged: (v) => type = v!,
            ),
          ]),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء')),
            FilledButton(
              onPressed: () async {
                if (nameCtrl.text.trim().isEmpty) return;
                final item =
                    Teacher(id: t?.id, name: nameCtrl.text.trim(), type: type);
                if (t == null) {
                  await _db.insertTeacher(item);
                } else {
                  await _db.updateTeacher(item);
                }
                if (ctx.mounted) Navigator.pop(ctx);
                setState(() {});
              },
              child: const Text('حفظ'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _edit(),
        icon: const Icon(Icons.person_add),
        label: const Text('إضافة معلم/ة'),
      ),
      body: FutureBuilder<List<Teacher>>(
        future: _db.getTeachers(),
        builder: (_, snap) {
          if (!snap.hasData) return const Center(child: CircularProgressIndicator());
          final list = snap.data!;
          if (list.isEmpty) {
            return const Center(child: Text('لا يوجد معلمون مسجلون'));
          }
          return ListView.builder(
            padding: const EdgeInsets.all(12),
            itemCount: list.length,
            itemBuilder: (_, i) {
              final t = list[i];
              return Card(
                child: ListTile(
                  leading: Icon(
                      t.type == 'female' ? Icons.woman : Icons.man,
                      color: t.type == 'female' ? Colors.pink : Colors.blue),
                  title: Text(t.name),
                  subtitle: Text(t.type == 'female' ? 'معلمة' : 'معلم'),
                  trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                    IconButton(icon: const Icon(Icons.edit), onPressed: () => _edit(t)),
                    IconButton(
                        icon: const Icon(Icons.delete, color: Colors.red),
                        onPressed: () async {
                          await _db.deleteTeacher(t.id!);
                          setState(() {});
                        }),
                  ]),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
