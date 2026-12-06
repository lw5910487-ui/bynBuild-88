import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import 'package:share_plus/share_plus.dart';
import '../../data/database_helper.dart';
import '../../models/models.dart';
import '../../services/pdf_service.dart';

class ReportsScreen extends StatefulWidget {
  final SchoolSettings settings;
  const ReportsScreen({super.key, required this.settings});
  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  final _db = DatabaseHelper.instance;

  Future<void> _exportMonthly() async {
    final now = DateTime.now();
    final monthLabel = DateFormat('yyyy-MM').format(now);
    final from = '$monthLabel-01';
    final to = DateFormat('yyyy-MM-dd')
        .format(DateTime(now.year, now.month + 1, 0));

    final classes = await _db.getClasses();
    final classStats = <Map<String, dynamic>>[];
    final warned = <Map<String, dynamic>>[];

    for (final c in classes) {
      final stats = await _db.statsForClass(c.id!, from: from, to: to);
      final total =
          stats['present']! + stats['absent']! + stats['late']!;
      final rate =
          total == 0 ? 0.0 : (stats['absent']! / total * 100).roundToDouble();
      classStats.add({
        'class': c.name,
        'present': stats['present'],
        'absent': stats['absent'],
        'late': stats['late'],
        'rate': rate,
      });
      final students = await _db.getStudents(classId: c.id);
      for (final s in students) {
        final r = await _db.absenceRate(s.id!);
        if (r > widget.settings.absenceThreshold) {
          warned.add({
            'name': s.name,
            'class': c.name,
            'rate': r.toStringAsFixed(1),
          });
        }
      }
    }

    final file = await PdfService.monthlyReport(
      settings: widget.settings,
      monthLabel: monthLabel,
      classStats: classStats,
      warnedStudents: warned,
    );
    if (mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('تم إنشاء: ${file.path}')));
      Share.shareXFiles([XFile(file.path)]);
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<ClassRoom>>(
      future: _db.getClasses(),
      builder: (_, cSnap) {
        if (!cSnap.hasData) return const Center(child: CircularProgressIndicator());
        final classes = cSnap.data!;
        if (classes.isEmpty) {
          return const Center(child: Text('أضف فصولاً أولاً لعرض التقارير'));
        }
        return FutureBuilder<Map<int, Map<String, int>>>(
          future: Future.wait(classes.map((c) => _db.statsForClass(c.id!)))
              .then((list) => {for (var i = 0; i < classes.length; i++) classes[i].id!: list[i]}),
          builder: (_, sSnap) {
            if (!sSnap.hasData) return const Center(child: CircularProgressIndicator());
            final stats = sSnap.data!;

            final totalP = stats.values.fold(0, (a, m) => a + m['present']!);
            final totalA = stats.values.fold(0, (a, m) => a + m['absent']!);
            final totalL = stats.values.fold(0, (a, m) => a + m['late']!);

            return ListView(
              padding: const EdgeInsets.all(12),
              children: [
                Row(children: [
                  Expanded(child: _statCard('الحاضرون', '$totalP', Colors.green, Icons.check_circle)),
                  const SizedBox(width: 8),
                  Expanded(child: _statCard('الغائبون', '$totalA', Colors.red, Icons.cancel)),
                  const SizedBox(width: 8),
                  Expanded(child: _statCard('المتأخرون', '$totalL', Colors.orange, Icons.access_time)),
                ]),
                const SizedBox(height: 16),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(children: [
                      const Text('نسبة الغياب لكل فصل',
                          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                      const SizedBox(height: 12),
                      SizedBox(
                        height: 200,
                        child: BarChart(
                          BarChartData(
                            barGroups: [
                              for (var i = 0; i < classes.length; i++)
                                BarChartGroupData(x: i, barRods: [
                                  BarChartRodData(
                                    toY: _rate(stats[classes[i].id]!),
                                    color: _rate(stats[classes[i].id]!) >
                                            widget.settings.absenceThreshold
                                        ? Colors.red
                                        : Colors.blue,
                                    width: 18,
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                ]),
                            ],
                            titlesData: FlTitlesData(
                              bottomTitles: AxisTitles(
                                sideTitles: SideTitles(
                                  showTitles: true,
                                  getTitlesWidget: (v, _) {
                                    final i = v.toInt();
                                    if (i < 0 || i >= classes.length) return const SizedBox();
                                    return Text(classes[i].name,
                                        style: const TextStyle(fontSize: 9));
                                  },
                                ),
                              ),
                              topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                              rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                            ),
                          ),
                        ),
                      ),
                    ]),
                  ),
                ),
                const SizedBox(height: 12),
                const Text('نسبة الغياب لكل طالب',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                const SizedBox(height: 8),
                for (final c in classes)
                  FutureBuilder<List<Student>>(
                    future: _db.getStudents(classId: c.id),
                    builder: (_, stSnap) {
                      if (!stSnap.hasData || stSnap.data!.isEmpty) {
                        return const SizedBox();
                      }
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 4),
                            child: Text(c.name,
                                style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: Colors.black54)),
                          ),
                          for (final s in stSnap.data!)
                            FutureBuilder<double>(
                              future: _db.absenceRate(s.id!),
                              builder: (_, rSnap) {
                                final rate = rSnap.data ?? 0;
                                final exceeded =
                                    rate > widget.settings.absenceThreshold;
                                return Card(
                                  color: exceeded ? Colors.red.shade50 : null,
                                  child: ListTile(
                                    dense: true,
                                    title: Text(s.name,
                                        style: TextStyle(
                                            color: exceeded
                                                ? Colors.red
                                                : null,
                                            fontWeight: exceeded
                                                ? FontWeight.bold
                                                : null)),
                                    subtitle: Text('الفصل: ${c.name}'),
                                    trailing: Text('${rate.toStringAsFixed(1)}%',
                                        style: TextStyle(
                                            color: exceeded
                                                ? Colors.red
                                                : Colors.green,
                                            fontWeight: FontWeight.bold)),
                                  ),
                                );
                              },
                            ),
                        ],
                      );
                    },
                  ),
                if (widget.settings.rulesText.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  const Text('اللائحة والإجراءات المدرسية',
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Text(widget.settings.rulesText),
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: _exportMonthly,
                    icon: const Icon(Icons.picture_as_pdf),
                    label: const Text('تصدير التقرير الشهري PDF'),
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  double _rate(Map<String, int> m) {
    final total = m['present']! + m['absent']! + m['late']!;
    if (total == 0) return 0;
    return m['absent']! / total * 100;
  }

  Widget _statCard(String title, String value, Color color, IconData icon) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(children: [
          Icon(icon, color: color, size: 32),
          const SizedBox(height: 4),
          Text(value,
              style: TextStyle(
                  fontSize: 22, fontWeight: FontWeight.bold, color: color)),
          Text(title, style: const TextStyle(fontSize: 12)),
        ]),
      ),
    );
  }
}
