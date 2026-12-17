import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/navigation.dart';
import '../../../app/widgets/education_hub_ui.dart';
import '../../../core/speech/platform_speech_recognition.dart';
import '../../../data/models/skill_level.dart';
import '../../../data/providers.dart';
import '../../dialogue/domain/dialogue_models.dart';
import '../../dialogue/presentation/dialogue_runner_widget.dart';
import '../../education/domain/activity_models.dart';
import '../../education/presentation/activity_session_controller.dart';
import '../data/social_dialogue_catalog.dart';
import '../../../data/models/family_linking.dart';

final speechRecognitionProvider = Provider<SpeechRecognitionService>((ref) {
  return PlatformSpeechRecognitionService(
    fallback: MockSpeechRecognitionService(scripted: const ['elma', 'su', 'üzgün']),
  );
});

class SocialSpeechHubScreen extends StatelessWidget {
  const SocialSpeechHubScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return EducationHubPage(
      title: 'Konuşma / Sosyal',
      onBack: () =>
          lulunaGoBack(context, fallbackLocation: '/student/learn'),
      children: [
        EducationHubIntro(
          pillLabel: '${SocialSpeechModule.values.length} Diyalog',
          headline: 'Hangisini konuşalım?',
          subtitle: 'Bak, dinle, kendi sesinle dene.',
        ),
        for (var i = 0; i < SocialSpeechModule.values.length; i++) ...[
          EducationCategoryRow(
            title: SocialSpeechModule.values[i].label,
            icon: switch (SocialSpeechModule.values[i]) {
              SocialSpeechModule.pronunciation => Icons.record_voice_over,
              SocialSpeechModule.communication => Icons.chat_bubble_outline,
              SocialSpeechModule.emotion => Icons.sentiment_satisfied_alt,
            },
            accent: EducationAccent.at(i),
            onTap: () => context.push(
              '/student/speech/${SocialSpeechModule.values[i].name}',
            ),
          ),
          if (i != SocialSpeechModule.values.length - 1)
            const SizedBox(height: 14),
        ],
      ],
    );
  }
}

class SocialSpeechPlayScreen extends ConsumerStatefulWidget {
  const SocialSpeechPlayScreen({super.key, required this.module});

  final SocialSpeechModule module;

  @override
  ConsumerState<SocialSpeechPlayScreen> createState() =>
      _SocialSpeechPlayScreenState();
}

class _SocialSpeechPlayScreenState
    extends ConsumerState<SocialSpeechPlayScreen> {
  late Dialogue _dialogue;
  late final DateTime _startedAt;
  var _recorded = false;

  @override
  void initState() {
    super.initState();
    _startedAt = DateTime.now();
    _dialogue = widget.module.dialogue();
  }

  Future<void> _appendAttempt({
    required bool correct,
    required String answer,
    required String questionId,
  }) async {
    final profile = ref.read(currentStudentProfileProvider).asData?.value;
    final studentId =
        profile?.id ?? FamilyLinking.childIdFor(ref.read(authStateProvider)?.userId);
    final now = DateTime.now();
    await ref.read(activityAttemptRepositoryProvider).append(
          ActivityAttempt(
            id: 'speech_${now.millisecondsSinceEpoch}',
            studentId: studentId,
            skill: SkillArea.communication.name,
            category: widget.module.name,
            difficulty: _dialogue.level,
            questionId: questionId,
            givenAnswer: answer,
            correct: correct,
            attemptedAt: now,
            durationMs: now.difference(_startedAt).inMilliseconds,
          ),
        );
  }

  Future<void> _onComplete() async {
    if (_recorded) return;
    _recorded = true;
    await _appendAttempt(
      correct: true,
      answer: 'dialogue_complete',
      questionId: _dialogue.id,
    );
  }

  Future<void> _onAttempt(bool correct, String answer) async {
    if (correct) return; // tur tamamı onComplete ile
    await _appendAttempt(
      correct: false,
      answer: answer.isEmpty ? '(duyulmadı)' : answer,
      questionId: _dialogue.id,
    );
  }

  @override
  Widget build(BuildContext context) {
    final stt = ref.watch(speechRecognitionProvider);
    return EducationChromeScaffold(
      title: widget.module.label,
      leadingIcon: Icons.close,
      leadingTooltip: 'Çık',
      onBack: () =>
          lulunaGoBack(context, fallbackLocation: '/student/speech'),
      body: Padding(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
        child: DialogueRunnerWidget(
          dialogue: _dialogue,
          speech: stt,
          onComplete: _onComplete,
          onAttempt: _onAttempt,
        ),
      ),
    );
  }
}
