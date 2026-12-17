import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/navigation.dart';
import '../../../app/theme.dart';
import '../../../app/widgets/education_hub_ui.dart';
import '../../../app/widgets/education_ui.dart';
import '../../../app/widgets/luluna_success_celebrate.dart';
import '../../../app/widgets/luluna_try_again.dart';
import '../../../data/models/skill_level.dart';
import '../../../data/providers.dart';
import '../../education/domain/activity_models.dart';
import '../../education/presentation/activity_session_controller.dart';
import '../data/scenario_catalog.dart';
import '../domain/scenario_engine.dart';
import '../domain/scenario_models.dart';
import '../../../data/models/family_linking.dart';

class ScenarioPlayScreen extends ConsumerStatefulWidget {
  const ScenarioPlayScreen({super.key, required this.scenarioId});

  final String scenarioId;

  @override
  ConsumerState<ScenarioPlayScreen> createState() => _ScenarioPlayScreenState();
}

class _ScenarioPlayScreenState extends ConsumerState<ScenarioPlayScreen> {
  ScenarioEngine? _engine;
  String? _feedback;
  var _busy = false;
  var _recorded = false;
  final _startedAt = DateTime.now();
  List<ScenarioChoice> _shuffledChoices = const [];
  String? _shuffledForStepId;
  final _rng = Random();

  @override
  void initState() {
    super.initState();
    final scenario = ScenarioCatalog.byId(widget.scenarioId) ??
        ScenarioCatalog.restaurant;
    _engine = ScenarioEngine(scenario);
    _resyncShuffledChoices();
    WidgetsBinding.instance.addPostFrameCallback((_) => _speakNpc());
  }

  void _resyncShuffledChoices() {
    final engine = _engine;
    if (engine == null) {
      _shuffledChoices = const [];
      _shuffledForStepId = null;
      return;
    }
    final step = engine.current;
    if (step.type != ScenarioStepType.studentChoice &&
        step.type != ScenarioStepType.paymentChoice) {
      _shuffledChoices = const [];
      _shuffledForStepId = step.id;
      return;
    }
    if (_shuffledForStepId == step.id && _shuffledChoices.isNotEmpty) return;
    final next = [...step.choices]..shuffle(_rng);
    _shuffledChoices = next;
    _shuffledForStepId = step.id;
  }

  Future<void> _speakNpc() async {
    final engine = _engine;
    if (engine == null || !mounted) return;
    if (!ref.read(educationAccessibilityProvider).soundEnabled) return;
    final step = engine.current;
    if (step.type == ScenarioStepType.npcSpeak ||
        step.type == ScenarioStepType.complete) {
      final text = step.text;
      if (text.isEmpty) return;
      try {
        await ref.read(speechServiceProvider).speak(text);
      } catch (_) {}
    }
  }

  Future<void> _onContinue() async {
    final engine = _engine;
    if (engine == null || _busy) return;
    setState(() {
      _busy = true;
      _feedback = null;
    });
    engine.continueNarration();
    _shuffledForStepId = null;
    _resyncShuffledChoices();
    setState(() => _busy = false);
    await _speakNpc();
    await _maybeRecordComplete();
    setState(() {});
  }

  Future<void> _onChoice(String id) async {
    final engine = _engine;
    if (engine == null || _busy) return;
    setState(() => _busy = true);
    final result = engine.submitChoice(id);
    setState(() {
      _feedback = result.message;
      _busy = false;
    });
    if (result.accepted) {
      _shuffledForStepId = null;
      _resyncShuffledChoices();
      await _speakNpc();
      await _maybeRecordComplete();
      setState(() {});
    }
  }

  Future<void> _maybeRecordComplete() async {
    final engine = _engine;
    if (engine == null || _recorded) return;
    if (!engine.isComplete && engine.current.type != ScenarioStepType.complete) {
      return;
    }
    _recorded = true;
    final profile = ref.read(currentStudentProfileProvider).asData?.value;
    final studentId =
        profile?.id ?? FamilyLinking.childIdFor(ref.read(authStateProvider)?.userId);
    final now = DateTime.now();
    await ref.read(activityAttemptRepositoryProvider).append(
          ActivityAttempt(
            id: 'scenario_${now.millisecondsSinceEpoch}',
            studentId: studentId,
            skill: SkillArea.dailyLife.name,
            category: 'scenario',
            difficulty: SkillTier.easy.name,
            questionId: widget.scenarioId,
            givenAnswer: 'complete',
            correct: engine.wrongTries == 0,
            attemptedAt: now,
            durationMs: now.difference(_startedAt).inMilliseconds,
          ),
        );
  }

  @override
  Widget build(BuildContext context) {
    final engine = _engine;
    if (engine == null) {
      return const WithEducationAccessibility(
        child: Scaffold(body: Center(child: CircularProgressIndicator())),
      );
    }
    final scenario = engine.scenario;
    final step = engine.current;
    final accessibility = ref.watch(educationAccessibilityProvider);

    return EducationAccessibilityScope(
      textScale: accessibility.textScaleFactor,
      highContrast: accessibility.highContrast,
      child: EducationChromeScaffold(
        wrapAccessibility: false,
        title: scenario.title,
        leadingIcon: Icons.close,
        leadingTooltip: 'Çık',
        onBack: () {
          ref.read(speechServiceProvider).stop();
          lulunaGoBack(
            context,
            fallbackLocation: '/student/daily-life',
          );
        },
        body: Padding(
          padding: const EdgeInsets.all(16),
          child: engine.isComplete || step.type == ScenarioStepType.complete
              ? _CompleteView(
                  text: step.type == ScenarioStepType.complete
                      ? step.text
                      : 'Senaryo tamam!',
                  wrongTries: engine.wrongTries,
                  onHome: () {
                    ref.read(speechServiceProvider).stop();
                    lulunaGoBack(
                      context,
                      fallbackLocation: '/student/daily-life',
                    );
                  },
                  onRetry: () {
                    setState(() {
                      _engine = ScenarioEngine(scenario);
                      _feedback = null;
                      _recorded = false;
                    });
                    _speakNpc();
                  },
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    LinearProgressIndicator(
                      value: (engine.index + 1) / engine.total,
                      minHeight: 8,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    const SizedBox(height: 16),
                    _NpcBubble(
                      step: step,
                      npcRole: scenario.npcRole,
                      progressLabel:
                          'Adım ${engine.index + 1} / ${engine.total}',
                    ),
                    if (_feedback != null) ...[
                      const SizedBox(height: 10),
                      if (_feedback == 'Doğru!')
                        const LulunaSuccessCelebrate()
                      else
                        LulunaTryAgain(message: _feedback!),
                    ],
                    const SizedBox(height: 12),
                    if (step.type == ScenarioStepType.npcSpeak)
                      EducationBigTile(
                        title: 'Devam',
                        leading: const EducationModuleIcon(
                          icon: Icons.arrow_forward,
                        ),
                        onTap: _busy ? () {} : _onContinue,
                      )
                    else
                      Expanded(
                        child: ListView.separated(
                          padding: EdgeInsets.zero,
                          itemCount: _shuffledChoices.length,
                          separatorBuilder: (_, __) =>
                              const SizedBox(height: 10),
                          itemBuilder: (context, i) {
                            final c = _shuffledChoices[i];
                            if (step.type == ScenarioStepType.paymentChoice) {
                              return _PaymentChoiceTile(
                                choice: c,
                                onTap:
                                    _busy ? () {} : () => _onChoice(c.id),
                              );
                            }
                            return EducationBigTile(
                              title: c.label,
                              trailing: const Icon(
                                Icons.chat_bubble_outline,
                                size: 28,
                              ),
                              onTap: _busy ? () {} : () => _onChoice(c.id),
                            );
                          },
                        ),
                      ),
                  ],
                ),
        ),
      ),
    );
  }
}

class _PaymentChoiceTile extends StatelessWidget {
  const _PaymentChoiceTile({
    required this.choice,
    required this.onTap,
  });

  final ScenarioChoice choice;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final imageUrl = choice.imageUrl;
    return Semantics(
      button: true,
      label: choice.label,
      child: Material(
        color: LulunaColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Container(
            height: 128,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: LulunaColors.outlineVariant.withValues(alpha: 0.3),
              ),
            ),
            child: imageUrl == null
                ? Center(
                    child: Text(
                      choice.label,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                  )
                : ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Image.asset(
                      imageUrl,
                      fit: BoxFit.contain,
                      width: double.infinity,
                      height: double.infinity,
                      errorBuilder: (context, error, stackTrace) => Center(
                        child: Text(
                          choice.label,
                          style: Theme.of(context)
                              .textTheme
                              .titleMedium
                              ?.copyWith(fontWeight: FontWeight.w700),
                        ),
                      ),
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}

class _NpcBubble extends StatelessWidget {
  const _NpcBubble({
    required this.step,
    required this.npcRole,
    required this.progressLabel,
  });

  final ScenarioStep step;
  final String npcRole;
  final String progressLabel;

  @override
  Widget build(BuildContext context) {
    final isNpc = step.type == ScenarioStepType.npcSpeak ||
        step.type == ScenarioStepType.complete;
    final speaker = step.speaker ?? (isNpc ? npcRole : 'Sen');
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: isNpc
            ? LulunaColors.secondaryContainer
            : LulunaColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: LulunaColors.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            speaker,
            style: Theme.of(context).textTheme.labelLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: LulunaColors.onSurface,
                ),
          ),
          const SizedBox(height: 8),
          EducationPromptHeader(
            title: step.text,
            progressLabel: progressLabel,
            titleStyle: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                  height: 1.35,
                ),
            maxLines: 4,
          ),
        ],
      ),
    );
  }
}

class _CompleteView extends StatelessWidget {
  const _CompleteView({
    required this.text,
    required this.wrongTries,
    required this.onHome,
    required this.onRetry,
  });

  final String text;
  final int wrongTries;
  final VoidCallback onHome;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return EducationCelebrationPage(
      subtitle: text,
      correctCount: 1,
      total: 1,
      wrongCount: wrongTries,
      scorePercent: wrongTries == 0 ? 100 : (wrongTries <= 2 ? 60 : 30),
      primaryLabel: 'Tekrar Oyna',
      onPrimary: onRetry,
      secondaryLabel: 'Senaryolara Dön',
      onSecondary: onHome,
    );
  }
}
