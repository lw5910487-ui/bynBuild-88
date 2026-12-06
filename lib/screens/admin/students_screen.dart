import 'package:flutter/material.dart';
import '../../data/database_helper.dart';
import '../../models/models.dart';

class StudentsScreen extends StatefulWidget {
  final SchoolSettings settings;
  const StudentsScreen({super.key, required this.settings});
  @override
  State<StudentsScreen> createState() => _StudentsScreenState();
}

class _StudentsScreenState extends State<StudentsScreen> {
  final _db = DatabaseHelper.instance;
  int? _filterClassId;
  String _search = '';

  Future<void> _edit([Student? s]) async {
    final classes = await _db.getClasses();
    if (!mounted) return;
    if (classes.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('أضف فصلاً أولاً قبل إضافة الطلاب')));
      return;
    }
    final nameCtrl = TextEditingController(text: s?.name ?? '');
    final phoneCtrl = TextEditingController(text: s?.parentPhone ?? '');
    int classId = s?.classId ?? classes.first.id!;
    String gender = s?.gender ?? 'male';

    showDialog(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (ctx, setD) => AlertDialog(
          title: Text(s == null ? 'إضافة طالب' : 'تعديل بيانات طالب'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                    controller: nameCtrl,
                    decoration: const InputDecoration(labelText: 'اسم الطالب/ة')),
                const SizedBox(height: 8),
                TextField(
                    controller: phoneCtrl,
                    keyboardType: TextInputType.phone,
                    decoration: const InputDecoration(
                        labelText: 'رقم هاتف ولي الأمر (واتساب)')),
                const SizedBox(height: 8),
                DropdownButtonFormField<int>(
                  value: classId,
                  decoration: const InputDecoration(labelText: 'الفصل'),
                  items: [
                    for (final c in classes)
                      DropdownMenuItem(value: c.id, child: Text(c.name)),
                  ],
                  onChanged: (v) => classId = v!,
                ),
                DropdownButtonFormField<String>(
                  value: gender,
                  decoration: const InputDecoration(labelText: 'النوع'),
                  items: const [
                    DropdownMenuItem(value: 'male', child: Text('طالب')),
                    DropdownMenuItem(value: 'female', child: Text('طالبة')),
                  ],
                  onChanged: (v) => gender = v!,
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء')),
            FilledButton(
              onPressed: () async {
                if (nameCtrl.text.trim().isEmpty) return;
                final item = Student(
                    id: s?.id,
                    name: nameCtrl.text.trim(),
                    classId: classId,
                    parentPhone: phoneCtrl.text.trim(),
                    gender: gender);
                if (s == null) {
                  await _db.insertStudent(item);
                } else {
                  await _db.updateStudent(item);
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
        label: const Text('إضافة طالب'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
              decoration: const InputDecoration(
                hintText: 'بحث باسم الطالب...',
                prefixIcon: Icon(Icons.search),
                filled: true,
              ),
              onChanged: (v) => setState(() => _search = v),
            ),
          ),
          FutureBuilder<List<ClassRoom>>(
            future: _db.getClasses(),
            builder: (_, snap) {
              if (!snap.hasData) return const SizedBox();
              return SizedBox(
                height: 48,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(left: 8),
                      child: FilterChip(
                        label: const Text('الكل'),
                        selected: _filterClassId == null,
                        onSelected: (_) => setState(() => _filterClassId = null),
                      ),
                    ),
                    for (final c in snap.data!)
                      Padding(
                        padding: const EdgeInsets.only(left: 8),
                        child: FilterChip(
                          label: Text(c.name),
                          selected: _filterClassId == c.id,
                          onSelected: (_) =>
                              setState(() => _filterClassId = c.id),
                        ),
                      ),
                  ],
                ),
              );
            },
          ),
          Expanded(
            child: FutureBuilder<List<Student>>(
              future: _db.getStudents(classId: _filterClassId),
              builder: (_, snap) {
                if (!snap.hasData) return const Center(child: CircularProgressIndicator());
                var students = snap.data!;
                if (_search.isNotEmpty) {
                  students = students
                      .where((s) => s.name.contains(_search))
                      .toList();
                }
                if (students.isEmpty) {
                  return const Center(child: Text('لا يوجد طلاب مطابقون'));
                }
                return ListView.builder(
                  padding: const EdgeInsets.all(12),
                  itemCount: students.length,
                  itemBuilder: (_, i) {
                    final s = students[i];
                    return Card(
                      child: ListTile(
                        leading: Icon(
                            s.gender == 'female' ? Icons.girl : Icons.boy,
                            color: s.gender == 'female'
                                ? Colors.pink
                                : Colors.blue),
                        title: Text(s.name),
                        subtitle: Text('ولي الأمر: ${s.parentPhone.isEmpty ? 'غير مسجل' : s.parentPhone}'),
                        trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                          IconButton(icon: const Icon(Icons.edit), onPressed: () => _edit(s)),
                          IconButton(
                            icon: const Icon(Icons.delete, color: Colors.red),
                            onPressed: () async {
                              await _db.deleteStudent(s.id!);
                              setState(() {});
                            },
                          ),
                        ]),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
