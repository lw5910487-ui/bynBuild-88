import 'dart:io';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:path_provider/path_provider.dart';
import 'package:printing/printing.dart';
import 'package:intl/intl.dart';
import '../models/models.dart';

class PdfService {
  static pw.ThemeData get _theme => pw.ThemeData.withFont(
        base: pw.Font.helvetica(),
      );

  /// كشف حضور وغياب لفصل معين في يوم معين
  static Future<File> classAttendanceSheet({
    required SchoolSettings settings,
    required ClassRoom classRoom,
    required String date,
    required List<MapEntry<Student, String?>> rows, // طالب + حالته
  }) async {
    final pdf = pw.Document(theme: _theme);
    final now = DateFormat('yyyy/MM/dd').format(DateTime.now());

    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        textDirection: pw.TextDirection.rtl,
        build: (ctx) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            // الترويسة الرسمية
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                if (settings.logoPath != null && File(settings.logoPath!).existsSync())
                  pw.Image(pw.MemoryImage(File(settings.logoPath!).readAsBytesSync()),
                      width: 60, height: 60),
                pw.Column(children: [
                  pw.Text(settings.schoolName,
                      style: pw.TextStyle(
                          fontSize: 20, fontWeight: pw.FontWeight.bold)),
                  pw.Text('كشف حضور وغياب', style: const pw.TextStyle(fontSize: 16)),
                ]),
                pw.Text('تاريخ الطباعة: $now', style: const pw.TextStyle(fontSize: 10)),
              ],
            ),
            pw.SizedBox(height: 8),
            pw.Text('الفصل: ${classRoom.name}    التاريخ: $date',
                style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
            pw.SizedBox(height: 12),
            pw.TableHelper.fromTextArray(
              headers: ['م', 'اسم الطالب/ة', 'الحالة', 'ملاحظات'],
              cellAlignments: {0: pw.Alignment.center, 2: pw.Alignment.center},
              data: [
                for (var i = 0; i < rows.length; i++)
                  [
                    '${i + 1}',
                    rows[i].key.name,
                    rows[i].value == null
                        ? '—'
                        : rows[i].value == 'present'
                            ? 'حاضر'
                            : rows[i].value == 'absent'
                                ? 'غائب'
                                : 'متأخر',
                    '',
                  ],
              ],
            ),
            pw.SizedBox(height: 20),
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Text('توقيع المعلم: ..............................'),
                pw.Text('توقيع المدير: ..............................'),
              ],
            ),
          ],
        ),
      ),
    );

    return _save(pdf, 'كشف حضور ${classRoom.name} $date.pdf');
  }

  /// تقرير إحصائي شهري
  static Future<File> monthlyReport({
    required SchoolSettings settings,
    required String monthLabel,
    required List<Map<String, dynamic>> classStats, // اسم الفصل + حاضر/غائب/متأخر
    required List<Map<String, dynamic>> warnedStudents, // أسماء تجاوزت النسبة
  }) async {
    final pdf = pw.Document(theme: _theme);
    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        textDirection: pw.TextDirection.rtl,
        build: (ctx) => [
          pw.Center(
            child: pw.Text(settings.schoolName,
                style: pw.TextStyle(fontSize: 20, fontWeight: pw.FontWeight.bold)),
          ),
          pw.Center(child: pw.Text('التقرير الشهري – $monthLabel')),
          pw.SizedBox(height: 16),
          pw.TableHelper.fromTextArray(
            headers: ['الفصل', 'الحاضرون', 'الغائبون', 'المتأخرون', 'نسبة الغياب'],
            data: [
              for (final s in classStats)
                [
                  s['class'],
                  '${s['present']}',
                  '${s['absent']}',
                  '${s['late']}',
                  '${s['rate']}%',
                ],
            ],
          ),
          pw.SizedBox(height: 16),
          pw.Text('الطلاب المتجاوزون لنسبة الغياب المحددة (${settings.absenceThreshold}%):',
              style: pw.TextStyle(fontWeight: pw.FontWeight.bold, color: PdfColors.red)),
          if (warnedStudents.isEmpty)
            pw.Text('لا يوجد')
          else
            for (final s in warnedStudents)
              pw.Text('• ${s['name']} – الفصل: ${s['class']} – نسبة الغياب: ${s['rate']}%'),
        ],
      ),
    );
    return _save(pdf, 'التقرير الشهري $monthLabel.pdf');
  }

  static Future<File> _save(pw.Document pdf, String name) async {
    final dir = await getApplicationDocumentsDirectory();
    final file = File('${dir.path}/$name');
    await file.writeAsBytes(await pdf.save());
    return file;
  }

  static Future<void> printFile(File f) =>
      Printing.layoutPdf(onLayout: (_) => f.readAsBytes());
}
