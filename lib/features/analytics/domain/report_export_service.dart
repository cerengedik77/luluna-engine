import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../domain/analytics_models.dart';

/// PDF + metin özeti.
abstract class ReportExportService {
  Future<String> exportStudentReport(StudentReport report);
  Future<Uint8List> exportStudentReportPdf(StudentReport report);
}

class TextReportExportService implements ReportExportService {
  String _date(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')}.'
      '${d.month.toString().padLeft(2, '0')}.'
      '${d.year}';

  String _pct(double rate) => '${(rate * 100).round()}%';

  @override
  Future<String> exportStudentReport(StudentReport report) async {
    final buf = StringBuffer()
      ..writeln('LuLuna Öğrenci Raporu')
      ..writeln('')
      ..writeln('Öğrenci: ${report.studentName}')
      ..writeln(
        'Tarih aralığı: ${_date(report.dateRangeStart)} – ${_date(report.dateRangeEnd)}',
      )
      ..writeln('')
      ..writeln('ÖZET')
      ..writeln('------------------------------')
      ..writeln('Etkinlik\t${report.completedActivities}')
      ..writeln('Doğru\t${report.correctCount}')
      ..writeln('Yanlış\t${report.wrongCount}')
      ..writeln('Başarı\t${_pct(report.successRate)}')
      ..writeln('Hata oranı\t${_pct(report.errorRate)}')
      ..writeln('')
      ..writeln('BECERİ TABLOSU')
      ..writeln('Beceri\tDoğru\tYanlış\tDeneme\tBaşarı')
      ..writeln('------------------------------');
    if (report.skillScores.isEmpty) {
      buf.writeln('(Beceri verisi yok)');
    } else {
      for (final s in report.skillScores) {
        buf.writeln(
          '${s.label}\t${s.correct}\t${s.wrong}\t${s.attempts}\t${_pct(s.successRate)}',
        );
      }
    }
    if (report.teacherNotes.isNotEmpty) {
      buf
        ..writeln('')
        ..writeln('Notlar: ${report.teacherNotes}');
    }
    return buf.toString();
  }

  @override
  Future<Uint8List> exportStudentReportPdf(StudentReport report) async {
    final fontData = await rootBundle.load('assets/fonts/Manrope-Regular.ttf');
    final font = pw.Font.ttf(fontData);
    final base = pw.TextStyle(font: font, fontSize: 11);
    final bold = pw.TextStyle(font: font, fontSize: 11, fontWeight: pw.FontWeight.bold);
    final title = pw.TextStyle(font: font, fontSize: 18, fontWeight: pw.FontWeight.bold);
    final headerCell = pw.TextStyle(
      font: font,
      fontSize: 10,
      fontWeight: pw.FontWeight.bold,
      color: PdfColors.blue900,
    );

    pw.Widget cell(String text, {pw.TextStyle? style, pw.Alignment align = pw.Alignment.centerLeft}) {
      return pw.Padding(
        padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        child: pw.Align(
          alignment: align,
          child: pw.Text(text, style: style ?? base),
        ),
      );
    }

    final doc = pw.Document();
    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(40),
        build: (ctx) => [
          pw.Text('LuLuna Öğrenci Raporu', style: title),
          pw.SizedBox(height: 12),
          pw.Text('Öğrenci: ${report.studentName}', style: bold),
          pw.SizedBox(height: 4),
          pw.Text(
            'Tarih: ${_date(report.dateRangeStart)} – ${_date(report.dateRangeEnd)}',
            style: base,
          ),
          pw.SizedBox(height: 20),
          pw.Text('Özet', style: bold),
          pw.SizedBox(height: 8),
          pw.Table(
            border: pw.TableBorder.all(color: PdfColors.blueGrey200, width: 0.6),
            columnWidths: {
              0: const pw.FlexColumnWidth(2),
              1: const pw.FlexColumnWidth(1.2),
            },
            children: [
              for (final row in [
                ('Etkinlik', '${report.completedActivities}'),
                ('Doğru', '${report.correctCount}'),
                ('Yanlış', '${report.wrongCount}'),
                ('Başarı', _pct(report.successRate)),
                ('Hata oranı', _pct(report.errorRate)),
              ])
                pw.TableRow(
                  children: [
                    cell(row.$1, style: bold),
                    cell(row.$2, align: pw.Alignment.centerRight),
                  ],
                ),
            ],
          ),
          pw.SizedBox(height: 22),
          pw.Text('Beceri tablosu', style: bold),
          pw.SizedBox(height: 8),
          if (report.skillScores.isEmpty)
            pw.Text('Beceri verisi yok.', style: base)
          else
            pw.Table(
              border: pw.TableBorder.all(color: PdfColors.blueGrey200, width: 0.6),
              columnWidths: {
                0: const pw.FlexColumnWidth(2.4),
                1: const pw.FlexColumnWidth(1),
                2: const pw.FlexColumnWidth(1),
                3: const pw.FlexColumnWidth(1),
                4: const pw.FlexColumnWidth(1),
              },
              children: [
                pw.TableRow(
                  decoration: const pw.BoxDecoration(color: PdfColors.blue50),
                  children: [
                    cell('Beceri', style: headerCell),
                    cell('Doğru', style: headerCell, align: pw.Alignment.center),
                    cell('Yanlış', style: headerCell, align: pw.Alignment.center),
                    cell('Deneme', style: headerCell, align: pw.Alignment.center),
                    cell('Başarı', style: headerCell, align: pw.Alignment.center),
                  ],
                ),
                for (final s in report.skillScores)
                  pw.TableRow(
                    children: [
                      cell(s.label),
                      cell('${s.correct}', align: pw.Alignment.center),
                      cell('${s.wrong}', align: pw.Alignment.center),
                      cell('${s.attempts}', align: pw.Alignment.center),
                      cell(_pct(s.successRate), align: pw.Alignment.center),
                    ],
                  ),
              ],
            ),
          if (report.teacherNotes.isNotEmpty) ...[
            pw.SizedBox(height: 18),
            pw.Text('Notlar', style: bold),
            pw.SizedBox(height: 4),
            pw.Text(report.teacherNotes, style: base),
          ],
        ],
      ),
    );
    return Uint8List.fromList(await doc.save());
  }
}
