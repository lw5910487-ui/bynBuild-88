import 'package:flutter/material.dart';
import '../../data/database_helper.dart';
import '../../models/models.dart';

class ClassesScreen extends StatefulWidget {
  final SchoolSettings settings;
  const ClassesScreen({super.key, required this.settings});
  @override
  State<ClassesScreen> createState() => _ClassesScreenState();
}

class _ClassesScreenState extends State<ClassesScreen> {
  final _db = DatabaseHelper.instance;

  void _edit([ClassRoom? c]) {
    final nameCtrl = TextEditingController(text: c?.name ?? '');
    String gender = c?.gender ?? 'mixed';
    showDialog(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (ctx, setD) => AlertDialog(
          title: Text(c == null ? 'إضافة فصل' : 'تعديل فصل'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameCtrl,
                decoration: const InputDecoration(labelText: 'اسم الفصل'),
              ),
              const SizedBox(height: 8),
              DropdownButtonFormField<String>(
                value: gender,
                decoration: const InputDecoration(labelText: 'نوع الفصل'),
                items: const [
                  DropdownMenuItem(value: 'male', child: Text('طلاب')),
                  DropdownMenuItem(value: 'female', child: Text('طالبات')),
                  DropdownMenuItem(value: 'mixed', child: Text('مختلط')),
                ],
                onChanged: (v) => gender = v!,
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء')),
            FilledButton(
              onPressed: () async {
                if (nameCtrl.text.trim().isEmpty) return;
                final item = ClassRoom(id: c?.id, name: nameCtrl.text.trim(), gender: gender);
                if (c == null) {
                  await _db.insertClass(item);
                } else {
                  await _db.updateClass(item);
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
        icon: const Icon(Icons.add),
        label: const Text('إضافة فصل'),
      ),
      body: FutureBuilder<List<ClassRoom>>(
        future: _db.getClasses(),
        builder: (_, snap) {
          if (!snap.hasData) return const Center(child: CircularProgressIndicator());
          final classes = snap.data!;
          if (classes.isEmpty) {
            return const Center(child: Text('لا توجد فصول — اضغط زر الإضافة لإنشاء فصل جديد'));
          }
          return ListView.builder(
            padding: const EdgeInsets.all(12),
            itemCount: classes.length,
            itemBuilder: (_, i) {
              final c = classes[i];
              return Card(
                child: ListTile(
                  leading: CircleAvatar(child: Text('${i + 1}')),
                  title: Text(c.name),
                  subtitle: Text(switch (c.gender) {
                    'male' => 'طلاب',
                    'female' => 'طالبات',
                    _ => 'مختلط',
                  }),
                  trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                    IconButton(icon: const Icon(Icons.edit), onPressed: () => _edit(c)),
                    IconButton(
                      icon: const Icon(Icons.delete, color: Colors.red),
                      onPressed: () async {
                        final ok = await showDialog<bool>(
                          context: context,
                          builder: (_) => AlertDialog(
                            title: const Text('حذف الفصل'),
                            content: const Text('سيتم حذف الفصل وجميع طلابه وسجلات حضورهم. متابعة؟'),
                            actions: [
                              TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('إلغاء')),
                              FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('حذف')),
                            ],
                          ),
                        );
                        if (ok == true) {
                          await _db.deleteClass(c.id!);
                          setState(() {});
                        }
                      },
                    ),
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
