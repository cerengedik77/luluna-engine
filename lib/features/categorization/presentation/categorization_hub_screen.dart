import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/navigation.dart';
import '../../../app/theme.dart';
import '../../../app/widgets/education_hub_ui.dart';
import '../../../app/widgets/luluna_success_celebrate.dart';
import '../../../app/widgets/luluna_try_again.dart';
import '../../../app/widgets/luluna_ui.dart';
import '../../../data/models/categorization_question.dart';
import '../../../data/models/skill_keys.dart';
import '../../../data/models/skill_level.dart';
import '../../../data/providers.dart';
import '../../education/domain/activity_models.dart';
import '../../education/presentation/activity_session_controller.dart';
import '../../placement/presentation/tier_gate.dart';
import '../data/categorization_catalog.dart';
import '../../../data/models/family_linking.dart';

class CategorizationHubScreen extends ConsumerWidget {
  const CategorizationHubScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final maxOpen = openTierFor(ref, SkillKeys.categorization).index;
    return EducationHubPage(
      title: 'Eşleştirme',
      onBack: () =>
          lulunaGoBack(context, fallbackLocation: '/student/learn'),
      children: [
        EducationHubIntro(
          pillLabel: '${SkillTier.values.length} Seviye',
          headline: 'Hangi seviyeyle başlayalım?',
          subtitle: 'Nesneleri al, doğru gruba bırak.',
        ),
        for (var i = 0; i < SkillTier.values.length; i++) ...[
          EducationCategoryRow(
            title: SkillTier.values[i].label,
            icon: i > maxOpen
                ? Icons.lock_outline_rounded
                : switch (SkillTier.values[i]) {
                    SkillTier.easy => Icons.looks_one_rounded,
                    SkillTier.medium => Icons.looks_two_rounded,
                    SkillTier.hard => Icons.looks_3_rounded,
                  },
            accent: EducationAccent.at(i),
            chipLabel: i > maxOpen ? 'Kilitli' : null,
            onTap: i > maxOpen
                ? () => showLockedTierMessage(context)
                : () => context
                    .push('/student/categorize/${SkillTier.values[i].name}'),
          ),
          if (i != SkillTier.values.length - 1) const SizedBox(height: 14),
        ],
      ],
    );
  }
}

class CategorizationPlayScreen extends ConsumerStatefulWidget {
  const CategorizationPlayScreen({super.key, required this.tier});

  final SkillTier tier;

  @override
  ConsumerState<CategorizationPlayScreen> createState() =>
      _CategorizationPlayScreenState();
}

class _CategorizationPlayScreenState
    extends ConsumerState<CategorizationPlayScreen> {
  late CategorizationQuestion _question;
  List<CategorizationItem> _items = const [];
  late List<int> _questionOrder;
  final Map<String, String> _placed = {};
  String? _feedback;
  DateTime _startedAt = DateTime.now();
  bool _recorded = false;
  var _questionIndex = 0;

  @override
  void initState() {
    super.initState();
    _startedAt = DateTime.now();
    final n = CategorizationCatalog.countFor(widget.tier);
    _questionOrder = List<int>.generate(n, (i) => i)..shuffle();
    _loadQuestion();
  }

  void _loadQuestion() {
    final catalogIndex = _questionOrder.isEmpty
        ? _questionIndex
        : _questionOrder[_questionIndex % _questionOrder.length];
    _question = CategorizationCatalog.forTier(
      widget.tier,
      index: catalogIndex,
    );
    _items = List<CategorizationItem>.from(_question.items)..shuffle();
  }

  List<CategorizationItem> get _tray => [
        for (final i in _items)
          if (!_placed.containsKey(i.id)) i,
      ];

  bool get _passed =>
      _feedback != null && _question.isCorrect(_placed);

  bool get _isLast =>
      _questionIndex >= CategorizationCatalog.countFor(widget.tier) - 1;

  void _nextQuestion() {
    setState(() {
      _questionIndex++;
      _placed.clear();
      _feedback = null;
      _recorded = false;
      _startedAt = DateTime.now();
      _loadQuestion();
    });
  }

  /// Doğruysa kutlamadan sonra kendiliğinden sonrakine geç.
  void _autoAdvance() {
    final index = _questionIndex;
    Future<void>.delayed(const Duration(milliseconds: 1300), () {
      if (!mounted || !_passed || _questionIndex != index) return;
      if (_isLast) {
        lulunaGoBack(context, fallbackLocation: '/student/categorize');
      } else {
        _nextQuestion();
      }
    });
  }

  Future<void> _check() async {
    final ok = _question.isCorrect(_placed);
    setState(() {
      _feedback = ok ? 'Doğru!' : 'Bazıları yanlış. Tekrar dene.';
    });
    if (ok) _autoAdvance();
    if (ok && _recorded) return;
    if (ok) _recorded = true;
    final profile = ref.read(currentStudentProfileProvider).asData?.value;
    final studentId =
        profile?.id ?? FamilyLinking.childIdFor(ref.read(authStateProvider)?.userId);
    final now = DateTime.now();
    await ref.read(activityAttemptRepositoryProvider).append(
          ActivityAttempt(
            id: 'cat_${now.millisecondsSinceEpoch}',
            studentId: studentId,
            skill: SkillArea.visualPerception.name,
            category: 'categorization',
            difficulty: widget.tier.name,
            questionId: _question.id,
            givenAnswer: _placed.entries
                .map((e) => '${e.key}:${e.value}')
                .join('|'),
            correct: ok,
            attemptedAt: now,
            durationMs: now.difference(_startedAt).inMilliseconds,
          ),
        );
  }

  IconData _icon(String name) => switch (name) {
        'apple' => Icons.apple,
        'favorite' => Icons.favorite,
        'cloud' => Icons.cloud_outlined,
        'water' => Icons.water_drop_outlined,
        'circle' => Icons.circle_outlined,
        'wb_sunny' => Icons.wb_sunny_outlined,
        'crop_square' => Icons.crop_square,
        'menu_book' => Icons.menu_book_outlined,
        'pets' => Icons.pets,
        'bug_report' => Icons.bug_report_outlined,
        'park' => Icons.park_outlined,
        'flutter_dash' => Icons.flutter_dash,
        'school' => Icons.school_outlined,
        'bakery_dining' => Icons.bakery_dining_outlined,
        'landscape' => Icons.landscape_outlined,
        'soup_kitchen' => Icons.soup_kitchen_outlined,
        'dinner_dining' => Icons.dinner_dining_outlined,
        'directions_car' => Icons.directions_car_outlined,
        'directions_bus' => Icons.directions_bus_outlined,
        'table_restaurant' => Icons.table_restaurant_outlined,
        'ac_unit' => Icons.ac_unit_outlined,
        'local_florist' => Icons.local_florist_outlined,
        'alarm' => Icons.alarm_outlined,
        'nightlight' => Icons.nightlight_round_outlined,
        'free_breakfast' => Icons.free_breakfast_outlined,
        'emoji_nature' => Icons.emoji_nature_outlined,
        'eco' => Icons.eco_outlined,
        'checkroom' => Icons.checkroom_outlined,
        'icecream' => Icons.icecream_outlined,
        'vpn_key' => Icons.vpn_key_outlined,
        'star' => Icons.star_outlined,
        'local_cafe' => Icons.local_cafe_outlined,
        'smartphone' => Icons.smartphone_outlined,
        _ => Icons.category_outlined,
      };

  static const _chipSize = 148.0;

  Widget _itemChip(CategorizationItem item, {bool dragging = false}) {
    final tint = item.tintArgb != null ? Color(item.tintArgb!) : null;
    const zoom = 1.22;
    return Semantics(
      label: item.label,
      child: Material(
        elevation: dragging ? 4 : 0,
        color: LulunaColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          width: _chipSize,
          height: _chipSize,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: tint ?? LulunaColors.outlineVariant,
              width: tint != null ? 2 : 1,
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: item.imageAsset != null
              ? OverflowBox(
                  alignment: Alignment.center,
                  minWidth: _chipSize * zoom,
                  minHeight: _chipSize * zoom,
                  maxWidth: _chipSize * zoom,
                  maxHeight: _chipSize * zoom,
                  child: Image.asset(
                    item.imageAsset!,
                    width: _chipSize * zoom,
                    height: _chipSize * zoom,
                    fit: BoxFit.cover,
                    alignment: Alignment.center,
                    errorBuilder: (context, error, stackTrace) =>
                        _iconFallback(item, tint),
                  ),
                )
              : _iconFallback(item, tint),
        ),
      ),
    );
  }

  Widget _iconFallback(CategorizationItem item, Color? tint) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(
          _icon(item.iconName),
          size: 56,
          color: tint ?? LulunaColors.primary,
        ),
        const SizedBox(height: 6),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6),
          child: Text(
            item.label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return EducationChromeScaffold(
      title: widget.tier.label,
      leadingIcon: Icons.close,
      leadingTooltip: 'Çık',
      onBack: () =>
          lulunaGoBack(context, fallbackLocation: '/student/categorize'),
      body: Padding(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
        child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              EducationPromptHeader(
                title: _question.instruction,
                progressLabel:
                    'Soru ${_questionIndex + 1} / ${CategorizationCatalog.countFor(widget.tier)}',
              ),
              const SizedBox(height: 12),
              Wrap(
                alignment: WrapAlignment.center,
                runAlignment: WrapAlignment.center,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 12,
                runSpacing: 12,
                children: [
                  for (final item in _tray)
                    Draggable<String>(
                      data: item.id,
                      feedback: _itemChip(item, dragging: true),
                      childWhenDragging: Opacity(
                        opacity: 0.3,
                        child: _itemChip(item),
                      ),
                      child: _itemChip(item),
                    ),
                ],
              ),
              const SizedBox(height: 20),
              Expanded(
                child: Row(
                  children: [
                    for (final cat in _question.categories) ...[
                      Expanded(
                        child: _CategoryBucket(
                          title: cat,
                          children: [
                            for (final item in _question.items)
                              if (_placed[item.id] == cat)
                                Padding(
                                  padding: const EdgeInsets.only(bottom: 8),
                                  child: Draggable<String>(
                                    data: item.id,
                                    feedback:
                                        _itemChip(item, dragging: true),
                                    childWhenDragging: const SizedBox.shrink(),
                                    child: _itemChip(item),
                                    onDragCompleted: () {},
                                  ),
                                ),
                          ],
                          onAccept: (id) {
                            setState(() {
                              _placed[id] = cat;
                              _feedback = null;
                              _recorded = false;
                            });
                            // Hepsi yerleşince kendiliğinden kontrol edilir.
                            if (_placed.length == _question.items.length) {
                              _check();
                            }
                          },
                        ),
                      ),
                      if (cat != _question.categories.last)
                        const SizedBox(width: 12),
                    ],
                  ],
                ),
              ),
              if (_feedback != null) ...[
                const SizedBox(height: 8),
                if (_question.isCorrect(_placed))
                  const LulunaSuccessCelebrate()
                else
                  LulunaTryAgain(message: _feedback!),
              ],
              const SizedBox(height: 12),
            ],
          ),
        ),
    );
  }
}

class _CategoryBucket extends StatelessWidget {
  const _CategoryBucket({
    required this.title,
    required this.children,
    required this.onAccept,
  });

  final String title;
  final List<Widget> children;
  final ValueChanged<String> onAccept;

  @override
  Widget build(BuildContext context) {
    return DragTarget<String>(
      onWillAcceptWithDetails: (_) => true,
      onAcceptWithDetails: (d) => onAccept(d.data),
      builder: (context, candidate, rejected) {
        final highlight = candidate.isNotEmpty;
        return Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: highlight
                ? LulunaColors.secondaryContainer
                : LulunaColors.surfaceContainerLowest,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: highlight
                  ? LulunaColors.primary
                  : LulunaColors.outlineVariant,
              width: highlight ? 2 : 1,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                title,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: LulunaColors.onSurface,
                    ),
              ),
              const SizedBox(height: 8),
              Expanded(
                child: SingleChildScrollView(
                  child: Column(
                    children: children.isEmpty
                        ? [
                            Text(
                              'Buraya Bırak',
                              style: Theme.of(context)
                                  .textTheme
                                  .bodyMedium
                                  ?.copyWith(
                                    color: LulunaColors.onSurfaceVariant,
                                  ),
                            ),
                          ]
                        : children,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
