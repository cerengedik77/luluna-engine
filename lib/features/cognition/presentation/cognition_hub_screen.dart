import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/navigation.dart';
import '../../../app/theme.dart';
import '../../../app/widgets/education_hub_ui.dart';
import '../../../app/widgets/education_ui.dart';
import '../../../app/widgets/luluna_success_celebrate.dart';
import '../../../app/widgets/luluna_try_again.dart';
import '../../../app/widgets/luluna_ui.dart';
import '../../../core/turkish_text.dart';
import '../../../data/models/data_question.dart';
import '../../../data/models/pattern_question.dart';
import '../../../data/models/sequence_question.dart';
import '../../../data/models/skill_keys.dart';
import '../../../data/models/skill_level.dart';
import '../../../data/providers.dart';
import '../../education/domain/activity_models.dart';
import '../../education/presentation/activity_session_controller.dart';
import '../data/data_question_factory.dart';
import '../data/pattern_catalog.dart';
import 'cognition_token.dart';
import '../../placement/presentation/tier_gate.dart';
import '../../../data/models/family_linking.dart';

enum CognitionActivity {
  pattern('Örüntü Tamamla'),
  oddOne('Farklı Olanı Bul'),
  eventOrder('Olay Sıralama'),
  dataRead('Grafik / Tablo');

  const CognitionActivity(this.label);
  final String label;

  /// Öğrenci hub’ında görünen etkinlikler.
  static const hub = <CognitionActivity>[
    pattern,
    oddOne,
    eventOrder,
  ];
}

class CognitionHubScreen extends StatelessWidget {
  const CognitionHubScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return EducationHubPage(
      title: 'Mantık / Veri',
      onBack: () =>
          lulunaGoBack(context, fallbackLocation: '/student/learn'),
      children: [
        EducationHubIntro(
          pillLabel: '${CognitionActivity.hub.length} Etkinlik',
          headline: 'Hangisini deneyelim?',
          subtitle: 'Bak, düşün — doğru olanı sen bul.',
        ),
        for (var i = 0; i < CognitionActivity.hub.length; i++) ...[
          EducationCategoryRow(
            title: CognitionActivity.hub[i].label,
            icon: switch (CognitionActivity.hub[i]) {
              CognitionActivity.pattern => Icons.grid_view,
              CognitionActivity.oddOne => Icons.filter_none,
              CognitionActivity.eventOrder => Icons.view_timeline_outlined,
              CognitionActivity.dataRead => Icons.bar_chart,
            },
            accent: EducationAccent.at(i),
            onTap: () {
              final activity = CognitionActivity.hub[i];
              if (activity == CognitionActivity.eventOrder) {
                context.push('/student/cognition/eventOrder');
              } else {
                context.push('/student/cognition/${activity.name}');
              }
            },
          ),
          if (i != CognitionActivity.hub.length - 1)
            const SizedBox(height: 14),
        ],
      ],
    );
  }
}

/// Olay sıralama — 3 veya 4 adım seçimi (puzzle 4/6 gibi).
class EventOrderHubScreen extends StatelessWidget {
  const EventOrderHubScreen({super.key});

  static const options = <(int steps, String label)>[
    (3, '3 Adım'),
    (4, '4 Adım'),
  ];

  @override
  Widget build(BuildContext context) {
    return EducationHubPage(
      title: 'Olay Sıralama',
      onBack: () =>
          lulunaGoBack(context, fallbackLocation: '/student/cognition'),
      children: [
        EducationHubIntro(
          pillLabel: '${options.length} Kategori',
          headline: 'Adım Sayısı Seç',
          subtitle: 'Olay kartlarını doğru sıraya diz.',
        ),
        for (var i = 0; i < options.length; i++) ...[
          EducationCategoryRow(
            title: options[i].$2,
            icon: Icons.view_timeline_outlined,
            accent: EducationAccent.at(i),
            onTap: () => context.push(
              '/student/cognition/eventOrder/${options[i].$1}',
            ),
          ),
          if (i != options.length - 1) const SizedBox(height: 14),
        ],
      ],
    );
  }
}

class CognitionPlayScreen extends ConsumerStatefulWidget {
  const CognitionPlayScreen({
    super.key,
    required this.activity,
    this.eventSteps = 3,
  });

  final CognitionActivity activity;

  /// Olay sıralama: 3 veya 4 adım.
  final int eventSteps;

  @override
  ConsumerState<CognitionPlayScreen> createState() =>
      _CognitionPlayScreenState();
}

class _CognitionPlayScreenState extends ConsumerState<CognitionPlayScreen> {
  late SkillTier _tier;
  PatternQuestion? _pattern;
  SequenceQuestion? _sequence;
  List<String>? _ordered;
  DataQuestion? _data;
  String? _feedback;
  String? _selectedChoice;
  late DateTime _startedAt;
  bool _recorded = false;
  var _questionIndex = 0;
  var _correctCount = 0;
  var _wrongAttempts = 0;
  var _showResult = false;

  @override
  void initState() {
    super.initState();
    _startedAt = DateTime.now();
    _tier = widget.activity == CognitionActivity.dataRead
        ? openTierRead(ref, SkillKeys.dataReading)
        : SkillTier.easy;
    _load();
  }

  int get _patternTotal => switch (widget.activity) {
        CognitionActivity.oddOne => PatternCatalog.oddOneCount,
        CognitionActivity.eventOrder =>
          PatternCatalog.eventCountFor(widget.eventSteps),
        _ => PatternCatalog.patternCountFor(_tier),
      };

  bool get _isChoiceQuiz =>
      widget.activity == CognitionActivity.pattern ||
      widget.activity == CognitionActivity.oddOne;

  bool get _tracksSession =>
      _isChoiceQuiz || widget.activity == CognitionActivity.eventOrder;

  bool get _passed =>
      _feedback != null && _feedback!.startsWith('Doğru');

  bool get _isLastPattern => _questionIndex >= _patternTotal - 1;

  void _resetSessionStats() {
    _correctCount = 0;
    _wrongAttempts = 0;
    _showResult = false;
    _questionIndex = 0;
  }

  void _finishSession() {
    setState(() => _showResult = true);
  }

  void _retrySession() {
    setState(() {
      _resetSessionStats();
      _load();
    });
  }

  void _load({bool next = false}) {
    if (next) {
      _questionIndex++;
    }
    _feedback = null;
    _selectedChoice = null;
    _recorded = false;
    _startedAt = DateTime.now();
    switch (widget.activity) {
      case CognitionActivity.pattern:
        _pattern = PatternCatalog.patternFor(_tier, index: _questionIndex);
        _sequence = null;
        _data = null;
      case CognitionActivity.oddOne:
        _pattern = PatternCatalog.oddOneOut(index: _questionIndex);
        _sequence = null;
        _data = null;
      case CognitionActivity.eventOrder:
        _pattern = null;
        _sequence = PatternCatalog.eventOrder(
          steps: widget.eventSteps,
          index: _questionIndex,
        );
        _ordered = List<String>.from(_sequence!.items);
        _data = null;
      case CognitionActivity.dataRead:
        _pattern = null;
        _sequence = null;
        final profile = ref.read(currentStudentProfileProvider).asData?.value;
        final studentId =
            profile?.id ?? FamilyLinking.childIdFor(ref.read(authStateProvider)?.userId, fallback: '');
        final attempts = ref
            .read(activityAttemptRepositoryProvider)
            .forStudent(studentId);
        _data = DataQuestionFactory.build(
          tier: _tier,
          attempts: attempts,
          index: _questionIndex,
        );
    }
  }

  void _nextPattern() {
    setState(() => _load(next: true));
  }

  /// Doğru cevaptan sonra kutlama görünsün, sonra kendiliğinden geç.
  /// Yanlışta beklenir; çocuk yeniden dener.
  void _autoAdvance() {
    final index = _questionIndex;
    Future<void>.delayed(const Duration(milliseconds: 1300), () {
      if (!mounted || !_passed || _questionIndex != index) return;
      _onPassedContinue();
    });
  }

  VoidCallback get _onPassedContinue {
    if (_isLastPattern) {
      return _tracksSession
          ? _finishSession
          : () => lulunaGoBack(
                context,
                fallbackLocation: widget.activity == CognitionActivity.eventOrder
                    ? '/student/cognition/eventOrder'
                    : '/student/cognition',
              );
    }
    return _nextPattern;
  }

  Future<void> _record({
    required String questionId,
    required String answer,
    required bool correct,
    required String category,
  }) async {
    // Doğru cevap bir kez; yanlışlar her denemede rapora düşer.
    if (correct) {
      if (_recorded) return;
      _recorded = true;
    }
    final profile = ref.read(currentStudentProfileProvider).asData?.value;
    final studentId =
        profile?.id ?? FamilyLinking.childIdFor(ref.read(authStateProvider)?.userId);
    final now = DateTime.now();
    await ref.read(activityAttemptRepositoryProvider).append(
          ActivityAttempt(
            id: 'cog_${now.millisecondsSinceEpoch}',
            studentId: studentId,
            skill: SkillArea.visualPerception.name,
            category: category,
            difficulty: _tier.name,
            questionId: questionId,
            givenAnswer: answer,
            correct: correct,
            attemptedAt: now,
            durationMs: now.difference(_startedAt).inMilliseconds,
          ),
        );
  }

  void _checkPattern() {
    if (_passed) return;
    final q = _pattern!;
    final choice = _selectedChoice;
    if (choice == null) return;
    final ok = q.isCorrect(choice);
    setState(() {
      _feedback = ok ? 'Doğru!' : 'Tekrar dene.';
      if (ok) {
        _correctCount++;
      } else {
        _wrongAttempts++;
      }
    });
    _record(
      questionId: q.id,
      answer: choice,
      correct: ok,
      category: widget.activity == CognitionActivity.oddOne
          ? 'oddOne'
          : 'patternComplete',
    );
    if (ok) _autoAdvance();
  }

  /// Şıkka dokunmak cevaptır; ayrıca "Kontrol Et" gerekmez.
  void _answerPattern(String choice) {
    if (_passed) return;
    setState(() {
      _selectedChoice = choice;
      _feedback = null;
    });
    _checkPattern();
  }

  void _checkSequence() {
    if (_passed) return;
    final seq = _sequence!;
    final ordered = _ordered!;
    final ok = seq.isCorrectSequence(ordered);
    setState(() {
      _feedback = ok
          ? 'Doğru sıra!'
          : 'Sıra yanlış. Tekrar dene.';
      if (ok) {
        _correctCount++;
      } else {
        _wrongAttempts++;
      }
    });
    _record(
      questionId: 'event-${seq.correctItems.join('-')}',
      answer: SequenceQuestion.encode(ordered),
      correct: ok,
      category: 'eventOrder',
    );
    if (ok) _autoAdvance();
  }

  void _answerData(String choice) {
    final q = _data!;
    final ok = q.isCorrect(choice);
    setState(() {
      _feedback = ok ? 'Doğru!' : 'Tekrar dene. Doğru: ${q.correctAnswer}';
      if (!ok) _wrongAttempts++;
      if (ok) _correctCount++;
    });
    _record(
      questionId: q.id,
      answer: choice,
      correct: ok,
      category: 'dataRead',
    );
  }

  @override
  Widget build(BuildContext context) {
    final hubFallback = widget.activity == CognitionActivity.eventOrder
        ? '/student/cognition/eventOrder'
        : '/student/cognition';

    if (_showResult) {
      final total = _patternTotal;
      final score = total == 0 ? 0.0 : (_correctCount / total) * 100;
      return EducationChromeScaffold(
        title: widget.activity == CognitionActivity.eventOrder
            ? '${widget.eventSteps} Adım'
            : widget.activity.label,
        leadingIcon: Icons.close,
        leadingTooltip: 'Çık',
        onBack: () => lulunaGoBack(context, fallbackLocation: hubFallback),
        body: EducationCelebrationPage(
          correctCount: _correctCount,
          total: total,
          wrongCount: _wrongAttempts,
          scorePercent: score,
          primaryLabel: 'Tekrar Çöz',
          onPrimary: _retrySession,
          secondaryLabel: 'Kategorilere Dön',
          onSecondary: () =>
              lulunaGoBack(context, fallbackLocation: hubFallback),
        ),
      );
    }

    return EducationChromeScaffold(
      title: widget.activity == CognitionActivity.eventOrder
          ? '${widget.eventSteps} Adım'
          : widget.activity.label,
      leadingIcon: Icons.close,
      leadingTooltip: 'Çık',
      onBack: () => lulunaGoBack(context, fallbackLocation: hubFallback),
      trailing: widget.activity == CognitionActivity.dataRead
          ? EducationRoundMenuButton<SkillTier>(
              tooltip: 'Zorluk',
              icon: Icons.tune,
              initialValue: _tier,
              onSelected: (t) => setState(() {
                _tier = t;
                _resetSessionStats();
                _load();
              }),
              itemBuilder: (_) => [
                for (final t in SkillTier.values)
                  PopupMenuItem(
                    value: t,
                    enabled: t.index <=
                        openTierRead(ref, SkillKeys.dataReading).index,
                    child: Text(t.index <=
                            openTierRead(ref, SkillKeys.dataReading).index
                        ? t.label
                        : '${t.label} (kilitli)'),
                  ),
              ],
            )
          : null,
      body: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(child: _body(context)),
              if (_isChoiceQuiz) ...[
                const SizedBox(height: 8),
                if (_feedback == null)
                  const SizedBox(height: 56)
                else if (_passed)
                  const LulunaSuccessCelebrate()
                else
                  LulunaTryAgain(message: _feedback!),
              ],
              if (widget.activity == CognitionActivity.dataRead &&
                  _feedback != null) ...[
                const SizedBox(height: 8),
                if (_feedback!.startsWith('Doğru'))
                  const LulunaSuccessCelebrate()
                else
                  LulunaTryAgain(message: _feedback!),
              ],

            ],
          ),
        ),
    );
  }

  Widget _body(BuildContext context) {
    return switch (widget.activity) {
      CognitionActivity.pattern || CognitionActivity.oddOne => _PatternView(
          question: _pattern!,
          selected: _selectedChoice,
          locked: _passed,
          onSelect: _answerPattern,
          progressLabel: 'Soru ${_questionIndex + 1} / $_patternTotal',
        ),
      CognitionActivity.eventOrder => _EventOrderView(
          ordered: _ordered!,
          progressLabel: 'Soru ${_questionIndex + 1} / $_patternTotal',
          feedback: _feedback,
          onReorder: (list) {
            if (_passed) return;
            setState(() {
              _ordered = list;
              _feedback = null;
            });
          },
          passed: _passed,
          isLast: _isLastPattern,
          onCheck: _checkSequence,
          onContinue: _passed ? _onPassedContinue : null,
        ),
      CognitionActivity.dataRead => _DataView(
          question: _data!,
          onAnswer: _answerData,
        ),
    };
  }
}

class _PatternView extends StatelessWidget {
  const _PatternView({
    required this.question,
    required this.selected,
    required this.locked,
    required this.onSelect,
    required this.progressLabel,
  });

  final PatternQuestion question;
  final String? selected;
  final bool locked;
  final ValueChanged<String> onSelect;
  final String progressLabel;

  @override
  Widget build(BuildContext context) {
    final header = EducationPromptHeader(
      title: question.instruction,
      progressLabel: progressLabel,
    );
    if (question.kind == PatternKind.oddOneOut) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          header,
          Expanded(
            child: Center(
              child: _choiceGrid(shrinkWrap: true),
            ),
          ),
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        header,
        const SizedBox(height: 16),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final token in question.displayPattern)
              CognitionTokenChip(token: token),
          ],
        ),
        const SizedBox(height: 20),
        Text(
          'Şıklar',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
        ),
        const SizedBox(height: 12),
        Expanded(child: _choiceGrid()),
      ],
    );
  }

  Widget _choiceGrid({bool shrinkWrap = false}) {
    final visual = question.choices.every(
      (c) =>
          CognitionVisuals.colorOf(c) != null ||
          CognitionVisuals.isShape(c) ||
          CognitionVisuals.imageOf(c) != null,
    );
    return GridView.count(
      shrinkWrap: shrinkWrap,
      physics: shrinkWrap
          ? const NeverScrollableScrollPhysics()
          : const AlwaysScrollableScrollPhysics(),
      crossAxisCount: 2,
      mainAxisSpacing: 12,
      crossAxisSpacing: 12,
      childAspectRatio: visual ? 1 : 1.6,
      children: [
        for (var i = 0; i < question.choices.length; i++)
          _PatternChoiceTile(
            letter: String.fromCharCode(65 + i),
            token: question.choices[i],
            selected: selected != null &&
                selected!.toLowerCase() ==
                    question.choices[i].toLowerCase(),
            onTap: locked
                ? null
                : () => onSelect(TurkishText.capitalize(question.choices[i])),
          ),
      ],
    );
  }
}

class _PatternChoiceTile extends StatelessWidget {
  const _PatternChoiceTile({
    required this.letter,
    required this.token,
    required this.selected,
    required this.onTap,
  });

  final String letter;
  final String token;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final isColor = CognitionVisuals.colorOf(token) != null;
    final isShape = CognitionVisuals.isShape(token);
    final isImage = CognitionVisuals.imageOf(token) != null;

    if (isColor || isShape) {
      return Semantics(
        button: true,
        selected: selected,
        label: '$letter, $token',
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onTap,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 150),
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: selected
                      ? LulunaColors.primary
                      : Colors.transparent,
                  width: 3,
                ),
              ),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  CognitionTokenChip(token: token, size: null),
                  Positioned(
                    top: 4,
                    left: 4,
                    child: Container(
                      width: 22,
                      height: 22,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.92),
                        shape: BoxShape.circle,
                        border: Border.all(color: LulunaColors.outlineVariant),
                      ),
                      child: Text(
                        letter,
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 12,
                          color: selected
                              ? LulunaColors.primary
                              : LulunaColors.onSurface,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    return Semantics(
      button: true,
      selected: selected,
      label: '$letter, $token',
      child: Material(
        color: LulunaColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: selected
                    ? LulunaColors.primary
                    : LulunaColors.outlineVariant,
                width: selected ? 3 : 1.5,
              ),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  letter,
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 14,
                    color: selected
                        ? LulunaColors.primary
                        : LulunaColors.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 8),
                Expanded(
                  child: Center(
                    child: isImage
                        ? CognitionTokenChip(token: token, size: null)
                        : Text(
                            token,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _EventOrderView extends StatelessWidget {
  const _EventOrderView({
    required this.ordered,
    required this.progressLabel,
    required this.onReorder,
    required this.onCheck,
    required this.passed,
    required this.isLast,
    this.feedback,
    this.onContinue,
  });

  final List<String> ordered;
  final String progressLabel;
  final ValueChanged<List<String>> onReorder;
  final VoidCallback onCheck;
  final bool passed;
  final bool isLast;
  final String? feedback;
  final VoidCallback? onContinue;

  @override
  Widget build(BuildContext context) {
    final isFour = ordered.length >= 4;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        EducationPromptHeader(
          title: 'Olayları Doğru Sıraya Koy',
          progressLabel: progressLabel,
          titleStyle: (isFour
                  ? Theme.of(context).textTheme.titleMedium
                  : Theme.of(context).textTheme.titleLarge)
              ?.copyWith(
                fontWeight: FontWeight.w700,
                color: LulunaColors.onSurface,
              ),
        ),
        SizedBox(height: isFour ? 6 : 12),
        Expanded(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final n = ordered.length;
              final gap = isFour ? 6.0 : 10.0;
              final rowBudget = (constraints.maxHeight - gap * (n - 1))
                  .clamp(0.0, double.infinity);
              // Sayfayı dolduracak kadar büyük; dörtlüde de üst sınırı yüksek tut.
              final rowH = (rowBudget / n).clamp(
                isFour ? 96.0 : 110.0,
                isFour ? 160.0 : 200.0,
              );
              final vPad = isFour ? 6.0 : 10.0;
              final imgMax = (rowH - vPad * 2).clamp(
                72.0,
                isFour ? 140.0 : 168.0,
              );
              final avatarR = isFour ? 16.0 : 18.0;
              final contentH = rowH * n + gap * (n - 1);
              final fits = contentH <= constraints.maxHeight + 0.5;

              return Stack(
                children: [
                  ReorderableListView.builder(
                    buildDefaultDragHandles: false,
                    proxyDecorator: _eventOrderProxyDecorator,
                    physics: fits
                        ? const NeverScrollableScrollPhysics()
                        : const ClampingScrollPhysics(),
                    itemCount: ordered.length,
                    padding: EdgeInsets.only(bottom: feedback != null ? 56 : 0),
                    onReorder: (oldIndex, newIndex) {
                      final next = List<String>.from(ordered);
                      if (oldIndex < newIndex) newIndex -= 1;
                      final item = next.removeAt(oldIndex);
                      next.insert(newIndex, item);
                      onReorder(next);
                    },
                    itemBuilder: (context, index) {
                      final item = ordered[index];
                      return ReorderableDragStartListener(
                        key: ValueKey(item),
                        index: index,
                        child: Padding(
                          padding: EdgeInsets.only(
                            bottom: index == n - 1 ? 0 : gap,
                          ),
                          child: SizedBox(
                            height: rowH,
                            child: Material(
                              color: LulunaColors.surfaceContainerLowest,
                              elevation: 0,
                              shadowColor: Colors.transparent,
                              surfaceTintColor: Colors.transparent,
                              shape: RoundedRectangleBorder(
                                borderRadius:
                                    BorderRadius.circular(isFour ? 16 : 20),
                                side: const BorderSide(
                                  color: LulunaColors.outlineVariant,
                                ),
                              ),
                              clipBehavior: Clip.antiAlias,
                              child: Padding(
                                padding: EdgeInsets.fromLTRB(
                                  isFour ? 10 : 12,
                                  vPad,
                                  8,
                                  vPad,
                                ),
                                child: Row(
                                  children: [
                                    CircleAvatar(
                                      radius: avatarR,
                                      child: Text(
                                        '${index + 1}',
                                        style: TextStyle(
                                          fontSize: isFour ? 14 : 14,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                    SizedBox(width: isFour ? 10 : 12),
                                    Expanded(
                                      child: Center(
                                        child: ConstrainedBox(
                                          constraints: BoxConstraints(
                                            maxWidth: imgMax,
                                            maxHeight: imgMax,
                                          ),
                                          child: AspectRatio(
                                            aspectRatio: 1,
                                            child: CognitionTokenChip(
                                              token: item,
                                              size: null,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                    const Icon(Icons.drag_handle),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                  if (feedback != null)
                    Positioned(
                      left: 0,
                      right: 0,
                      bottom: 0,
                      child: feedback!.startsWith('Doğru')
                          ? const LulunaSuccessCelebrate()
                          : LulunaTryAgain(message: feedback!),
                    ),
                ],
              );
            },
          ),
        ),
        const SizedBox(height: 8),
        // Doğruysa kendiliğinden geçer; düğme yalnızca sırayı kontrol eder.
        if (!passed)
          LulunaPrimaryButton(
            label: 'Kontrol Et',
            onPressed: onCheck,
          )
        else
          const SizedBox(height: 56),
      ],
    );
  }
}

Widget _eventOrderProxyDecorator(
  Widget child,
  int index,
  Animation<double> animation,
) {
  return AnimatedBuilder(
    animation: animation,
    builder: (context, child) {
      final t = Curves.easeOut.transform(animation.value);
      return Transform.scale(
        scale: 1 + 0.02 * t,
        child: child,
      );
    },
    child: child,
  );
}

class _DataView extends StatelessWidget {
  const _DataView({required this.question, required this.onAnswer});

  final DataQuestion question;
  final ValueChanged<String> onAnswer;

  @override
  Widget build(BuildContext context) {
    return ListView(
      children: [
        Text(
          question.instruction,
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w700,
                color: LulunaColors.onSurface,
              ),
        ),
        if (question.fromAttempts) ...[
          const SizedBox(height: 4),
          Text(
            'Senin etkinlik özetinden',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: LulunaColors.onSurfaceVariant,
                ),
          ),
        ],
        const SizedBox(height: 12),
        LulunaCard(child: _DataViz(question: question)),
        const SizedBox(height: 16),
        Text(
          question.questionText,
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
        ),
        const SizedBox(height: 12),
        for (final c in question.choices) ...[
          EducationBigTile(
            title: TurkishText.capitalize(c),
            onTap: () => onAnswer(TurkishText.capitalize(c)),
          ),
          const SizedBox(height: 10),
        ],
      ],
    );
  }
}

class _DataViz extends StatelessWidget {
  const _DataViz({required this.question});

  final DataQuestion question;

  @override
  Widget build(BuildContext context) {
    return switch (question.displayAs) {
      DataDisplayAs.tally || DataDisplayAs.table => DataTable(
          columns: const [
            DataColumn(label: Text('Ad')),
            DataColumn(label: Text('Adet')),
          ],
          rows: [
            for (final e in question.dataset.entries)
              DataRow(
                cells: [
                  DataCell(Text(e.key)),
                  DataCell(Text('${e.value}')),
                ],
              ),
          ],
        ),
      DataDisplayAs.barChart => _BarChart(dataset: question.dataset),
    };
  }
}

class _BarChart extends StatelessWidget {
  const _BarChart({required this.dataset});

  final Map<String, int> dataset;

  @override
  Widget build(BuildContext context) {
    final maxV = dataset.values.fold<int>(1, (a, b) => a > b ? a : b);
    return Column(
      children: [
        for (final e in dataset.entries) ...[
          Row(
            children: [
              SizedBox(
                width: 72,
                child: Text(
                  e.key,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
              ),
              Expanded(
                child: LayoutBuilder(
                  builder: (context, c) {
                    final w = c.maxWidth * (e.value / maxV).clamp(0.08, 1.0);
                    return Align(
                      alignment: Alignment.centerLeft,
                      child: Container(
                        width: w,
                        height: 28,
                        decoration: BoxDecoration(
                          color: LulunaColors.primary,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        alignment: Alignment.centerRight,
                        padding: const EdgeInsets.only(right: 8),
                        child: Text(
                          '${e.value}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
        ],
      ],
    );
  }
}
