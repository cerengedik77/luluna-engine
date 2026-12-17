import '../../engine/domain/trial.dart';

/// Formdaki "Ölçüt" sütunu: 3/4 (dört denemenin üçü) ya da %100.
enum MebCriterion {
  threeOfFour('3/4', 3),
  all('%100', 4);

  const MebCriterion(this.label, this.requiredOfFour);
  final String label;

  /// Son 4 denemede gereken bağımsız doğru sayısı.
  final int requiredOfFour;
}

/// Formdaki bir hedef / hedef davranış satırı.
class MebGoal {
  const MebGoal(this.code, this.text, this.criterion, {this.resmi = true});

  /// modül.bölüm.SN, ör. `5.3.3`.
  final String code;
  final String text;
  final MebCriterion criterion;

  /// true: formun kendi cümlesi; false: kısaltılmış ifade.
  final bool resmi;

  int get moduleNo => int.parse(code.split('.').first);
}

class MebSection {
  const MebSection(this.no, this.name, this.goals);
  final int no;
  final String name;
  final List<MebGoal> goals;
}

class MebModule {
  const MebModule(this.no, this.name, this.sections);
  final int no;
  final String name;
  final List<MebSection> sections;

  Iterable<MebGoal> get goals => sections.expand((s) => s.goals);
}

/// Formdaki SONUÇ sütunu.
enum MebMark {
  plus('+'),
  minus('−');

  const MebMark(this.symbol);
  final String symbol;
}

/// Sonucun nereden geldiği.
enum MebMarkSource {
  app('Uygulama verisi'),
  teacher('Öğretmen gözlemi'),
  family('Aile gözlemi');

  const MebMarkSource(this.label);
  final String label;
}

/// Bir hedefin değerlendirme sonucu.
class MebGoalResult {
  const MebGoalResult({
    required this.goal,
    required this.mark,
    required this.source,
    required this.evidence,
    this.date,
    this.promptCodes = const [],
  });

  final MebGoal goal;

  /// null: değerlendirilmedi / yetersiz veri.
  final MebMark? mark;
  final MebMarkSource? source;

  /// Kısa kanıt metni, ör. "Son 4 deneme: B B Sİ B (3/4)".
  final String evidence;
  final DateTime? date;

  /// Son denemelerin yardım kodları (en eskiden en yeniye).
  final List<String> promptCodes;

  bool get assessed => mark != null;
}

/// Uygulamadaki yardım düzeyinin MEB performans kaydındaki kodu.
///
/// B, Sİ, MO, FY: MEB destek eğitim programlarının performans kayıt
/// tablosundaki kısaltmalar. Jİ (jest ipucu) ve Gİ (görsel ipucu): 2026 OSB
/// programındaki ipucu türleri için uygulamanın kısaltması.
String mebPromptCode(PromptLevel p) => switch (p) {
      PromptLevel.independent => 'B',
      PromptLevel.gestural => 'Jİ',
      PromptLevel.verbal => 'Sİ',
      PromptLevel.visual => 'Gİ',
      PromptLevel.model => 'MO',
      PromptLevel.physical => 'FY',
    };

const mebPromptLegend =
    'B: bağımsız · Jİ: jest ipucu · Sİ: sözel ipucu · Gİ: görsel ipucu · '
    'MO: model olma · FY: fiziksel yardım';
