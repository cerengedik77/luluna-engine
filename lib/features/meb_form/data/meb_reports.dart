import 'dart:typed_data';

import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../engine/domain/trial.dart';
import '../domain/meb_form_engine.dart';
import '../domain/meb_form_models.dart';
import '../domain/meb_osb_form.dart';
import 'meb_mark_store.dart';

const _months = [
  'Oca', 'Şub', 'Mar', 'Nis', 'May', 'Haz',
  'Tem', 'Ağu', 'Eyl', 'Eki', 'Kas', 'Ara',
];

String mebDate(DateTime d) =>
    '${d.day.toString().padLeft(2, '0')}.${d.month.toString().padLeft(2, '0')}.${d.year}';

class _Styles {
  _Styles(this.regular, this.bold);
  final pw.Font regular;
  final pw.Font bold;

  pw.TextStyle get body => pw.TextStyle(font: regular, fontSize: 9.5);
  pw.TextStyle get small =>
      pw.TextStyle(font: regular, fontSize: 8, color: PdfColors.grey700);
  pw.TextStyle get head => pw.TextStyle(font: bold, fontSize: 9.5);
  pw.TextStyle get h2 => pw.TextStyle(font: bold, fontSize: 12);
  pw.TextStyle get title => pw.TextStyle(font: bold, fontSize: 16);
}

Future<_Styles> _styles() async {
  final r = await rootBundle.load('assets/fonts/Manrope-Regular.ttf');
  final b = await rootBundle.load('assets/fonts/Manrope-Bold.ttf');
  return _Styles(pw.Font.ttf(r), pw.Font.ttf(b));
}

pw.Widget _cell(String t, pw.TextStyle s, {bool center = false}) => pw.Padding(
      padding: const pw.EdgeInsets.symmetric(horizontal: 4, vertical: 3),
      child: pw.Text(
        t,
        style: s,
        textAlign: center ? pw.TextAlign.center : pw.TextAlign.left,
      ),
    );

pw.Widget _goalTable(_Styles st, List<MebGoalResult> rows) {
  return pw.Table(
    border: pw.TableBorder.all(color: PdfColors.grey400, width: 0.5),
    columnWidths: const {
      0: pw.FixedColumnWidth(34),
      1: pw.FlexColumnWidth(5),
      2: pw.FixedColumnWidth(34),
      3: pw.FixedColumnWidth(28),
      4: pw.FlexColumnWidth(4),
    },
    children: [
      pw.TableRow(
        decoration: const pw.BoxDecoration(color: PdfColors.grey200),
        children: [
          _cell('SN', st.head),
          _cell('Hedef / Hedef Davranış', st.head),
          _cell('Ölçüt', st.head, center: true),
          _cell('Sonuç', st.head, center: true),
          _cell('Kaynak ve kanıt', st.head),
        ],
      ),
      for (final r in rows)
        pw.TableRow(children: [
          _cell(r.goal.code, st.body),
          _cell(r.goal.resmi ? r.goal.text : '${r.goal.text} *', st.body),
          _cell(r.goal.criterion.label, st.body, center: true),
          _cell(r.mark?.symbol ?? '', st.head, center: true),
          _cell('${r.source?.label ?? ''}. ${r.evidence}', st.small),
        ]),
    ],
  );
}

List<pw.Widget> _byModule(
  _Styles st,
  List<MebGoalResult> rows,
) {
  final out = <pw.Widget>[];
  for (final m in mebOsbForm) {
    final mine = rows.where((r) => r.goal.moduleNo == m.no).toList();
    if (mine.isEmpty) continue;
    out
      ..add(pw.SizedBox(height: 6))
      ..add(pw.Text('${m.no}. MODÜL: ${m.name.toUpperCase()}', style: st.head))
      ..add(pw.SizedBox(height: 3))
      ..add(_goalTable(st, mine));
  }
  return out;
}

pw.Widget _footer(_Styles st) => pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.SizedBox(height: 10),
        pw.Text('Yardım kodları: $mebPromptLegend', style: st.small),
        pw.Text(
          '* Kısaltılmış ifade; resmî cümle için MEB OSB Destek Eğitim Programı '
          'Eğitsel Değerlendirme Formu\'na bakınız.',
          style: st.small,
        ),
        pw.Text(
          'Uygulama verisi kuralı: ilgili etkinliklerdeki son 4 ilk denemeden '
          'ölçüt kadarı (3/4 ya da 4/4) bağımsız doğruysa "+". İpucuyla gelen '
          'doğru "+" sayılmaz.',
          style: st.small,
        ),
        pw.Text(
          'Bu belge tanı koymaz; eğitsel gözlem ve uygulama içi ölçüt bağımlı '
          'kayıtlara dayanır. RAM Özel Eğitim Değerlendirme Kurulu\'na ve BEP '
          'ekibine destek bilgi olarak sunulur.',
          style: st.small,
        ),
      ],
    );

/// RAM'a götürülecek eğitsel performans özeti (formun yapısında).
Future<Uint8List> buildRamReportPdf({
  required String studentName,
  required List<MebGoalResult> results,
  required List<MebRound> rounds,
}) async {
  final st = await _styles();
  final now = DateTime.now();
  final plus = results.where((r) => r.mark == MebMark.plus).toList();
  final minus = results.where((r) => r.mark == MebMark.minus).toList();
  final modules = MebFormEngine.suggestedModules(results);
  final doc = pw.Document();
  doc.addPage(pw.MultiPage(
    pageFormat: PdfPageFormat.a4,
    margin: const pw.EdgeInsets.all(28),
    build: (_) => [
      pw.Text('Eğitsel Performans Özeti', style: st.title),
      pw.Text(
        'MEB Otizm Spektrum Bozukluğu Olan Bireyler İçin Destek Eğitim '
        'Programı Eğitsel Değerlendirme Formu yapısında',
        style: st.small,
      ),
      pw.SizedBox(height: 8),
      pw.Text('Öğrenci: $studentName', style: st.body),
      pw.Text('Düzenleme tarihi: ${mebDate(now)}', style: st.body),
      pw.Text(
        'Değerlendirilen hedef: ${plus.length + minus.length} / '
        '$mebOsbFormGoalCount  ·  Yapıyor (+): ${plus.length}  ·  '
        'Henüz yapmıyor (−): ${minus.length}',
        style: st.body,
      ),
      pw.SizedBox(height: 10),
      pw.Text('1. Eğitim performansı: yapabildikleri (+)', style: st.h2),
      if (plus.isEmpty)
        pw.Text('Henüz "+" alan hedef yok.', style: st.body),
      ..._byModule(st, plus),
      pw.SizedBox(height: 12),
      pw.Text(
        '2. Henüz kazanılmamış hedefler (−): yıllık amaç önerileri',
        style: st.h2,
      ),
      if (minus.isEmpty) pw.Text('"−" alan hedef yok.', style: st.body),
      ..._byModule(st, minus),
      pw.SizedBox(height: 12),
      pw.Text('3. Modül önerileri', style: st.h2),
      pw.Text(
        modules.isEmpty
            ? 'Değerlendirilen hedeflere göre destek eğitim ihtiyacı '
                'gözlenmedi.'
            : modules.map((m) => '${m.no}. ${m.name}').join(' · '),
        style: st.body,
      ),
      if (rounds.isNotEmpty) ...[
        pw.SizedBox(height: 12),
        pw.Text('4. Değerlendirme turları', style: st.h2),
        pw.SizedBox(height: 4),
        pw.Table(
          border: pw.TableBorder.all(color: PdfColors.grey400, width: 0.5),
          children: [
            pw.TableRow(
              decoration: const pw.BoxDecoration(color: PdfColors.grey200),
              children: [
                _cell('Tur', st.head),
                _cell('Tarih', st.head),
                _cell('+', st.head, center: true),
                _cell('−', st.head, center: true),
                _cell('Önerilen modüller', st.head),
              ],
            ),
            for (var i = 0; i < rounds.length; i++)
              pw.TableRow(children: [
                _cell('${i + 1}. Değerlendirme', st.body),
                _cell(mebDate(rounds[i].date), st.body),
                _cell(
                  '${rounds[i].marks.values.where((m) => m == MebMark.plus).length}',
                  st.body,
                  center: true,
                ),
                _cell(
                  '${rounds[i].marks.values.where((m) => m == MebMark.minus).length}',
                  st.body,
                  center: true,
                ),
                _cell(rounds[i].suggestedModules.join(', '), st.body),
              ]),
          ],
        ),
      ],
      _footer(st),
    ],
  ));
  return doc.save();
}

/// Dönem sonu bireysel performans (gelişim) raporu: hedef × ay "+/−".
Future<Uint8List> buildDevelopmentReportPdf({
  required String studentName,
  required List<Trial> trials,
  required List<MebGoalResult> results,
  int months = 6,
}) async {
  final st = await _styles();
  final now = DateTime.now();
  final starts = [
    for (var i = months - 1; i >= 0; i--) DateTime(now.year, now.month - i),
  ];
  final grid = MebFormEngine.monthlyGrid(trials, starts);
  final since = now.subtract(const Duration(days: 30));
  final codes = <String, int>{};
  final sessions = <String>{};
  for (final t in trials) {
    if (t.at.isBefore(since)) continue;
    sessions.add(t.sessionKey);
    if (!t.isFirstTry || !t.correct) continue;
    final c = mebPromptCode(t.prompt);
    codes[c] = (codes[c] ?? 0) + 1;
  }
  final firstTries =
      trials.where((t) => !t.at.isBefore(since) && t.isFirstTry).length;
  final gained = results
      .where((r) =>
          r.mark == MebMark.plus &&
          r.date != null &&
          !r.date!.isBefore(starts.first))
      .toList();
  final doc = pw.Document();
  doc.addPage(pw.MultiPage(
    pageFormat: PdfPageFormat.a4,
    margin: const pw.EdgeInsets.all(28),
    build: (_) => [
      pw.Text('Dönem Sonu Bireysel Performans Raporu', style: st.title),
      pw.Text(
        'MEB destek eğitim programı hedefleri · uygulama içi kayıtlar',
        style: st.small,
      ),
      pw.SizedBox(height: 8),
      pw.Text('Öğrenci: $studentName', style: st.body),
      pw.Text(
        'Dönem: ${mebDate(starts.first)} – ${mebDate(now)}',
        style: st.body,
      ),
      pw.SizedBox(height: 10),
      pw.Text('1. Hedeflerin aylara göre durumu', style: st.h2),
      pw.SizedBox(height: 4),
      if (grid.isEmpty)
        pw.Text('Bu dönemde değerlendirilebilir uygulama verisi yok.',
            style: st.body)
      else
        pw.Table(
          border: pw.TableBorder.all(color: PdfColors.grey400, width: 0.5),
          columnWidths: {
            0: const pw.FixedColumnWidth(34),
            1: const pw.FlexColumnWidth(6),
            for (var i = 0; i < starts.length; i++)
              i + 2: const pw.FixedColumnWidth(30),
          },
          children: [
            pw.TableRow(
              decoration: const pw.BoxDecoration(color: PdfColors.grey200),
              children: [
                _cell('SN', st.head),
                _cell('Hedef', st.head),
                for (final m in starts)
                  _cell(_months[m.month - 1], st.head, center: true),
              ],
            ),
            for (final e in grid.entries)
              pw.TableRow(children: [
                _cell(e.key, st.body),
                _cell(mebGoalByCode[e.key]!.text, st.body),
                for (final v in e.value)
                  _cell(v?.symbol ?? '', st.head, center: true),
              ]),
          ],
        ),
      pw.SizedBox(height: 12),
      pw.Text('2. Bu dönem kazanılan hedefler', style: st.h2),
      pw.Text(
        gained.isEmpty
            ? 'Bu dönemde "+" alan hedef yok.'
            : gained
                .map((r) => '${r.goal.code} ${r.goal.text}')
                .join('\n'),
        style: st.body,
      ),
      pw.SizedBox(height: 12),
      pw.Text('3. Son 30 gün: çalışma ve yardım düzeyi', style: st.h2),
      pw.Text(
        'Oturum: ${sessions.length} · İlk deneme: $firstTries · '
        'Doğruların yardım kodları: '
        '${codes.isEmpty ? 'yok' : codes.entries.map((e) => '${e.key} ${e.value}').join(', ')}',
        style: st.body,
      ),
      _footer(st),
    ],
  ));
  return doc.save();
}
