import 'dart:math';

import 'package:flutter/material.dart';

import '../../../app/theme.dart';
import '../../../app/widgets/education_ui.dart';
import '../../../app/widgets/luluna_success_celebrate.dart';
import '../../../app/widgets/luluna_try_again.dart';
import '../../../app/widgets/luluna_ui.dart';
import '../../../core/turkish_text.dart';
import '../../../core/speech/platform_speech_recognition.dart';
import '../domain/dialogue_models.dart';

/// Turn turn diyalog UI — konuşma / iletişim / duygu (Faz 15).
class DialogueRunnerWidget extends StatefulWidget {
  const DialogueRunnerWidget({
    super.key,
    required this.dialogue,
    this.speech,
    this.onComplete,
    this.onAttempt,
  });

  final Dialogue dialogue;
  final SpeechRecognitionService? speech;
  final VoidCallback? onComplete;

  /// Her tur değerlendirmesi (doğru/yanlış) — veli raporu için.
  final void Function(bool correct, String answer)? onAttempt;

  @override
  State<DialogueRunnerWidget> createState() => _DialogueRunnerWidgetState();
}

class _DialogueRunnerWidgetState extends State<DialogueRunnerWidget> {
  late DialogueRunnerEngine _engine;
  String? _feedback;
  var _feedbackOk = false;
  String? _lastTranscript;
  var _listening = false;
  var _completedNotified = false;
  var _demoStt = false;
  var _demoChecked = false;
  List<String> _shuffledChoices = const [];
  String? _shuffledForTurnId;
  final _rng = Random();

  @override
  void initState() {
    super.initState();
    _engine = DialogueRunnerEngine(widget.dialogue)..skipNone();
    _resyncShuffledChoices();
    WidgetsBinding.instance.addPostFrameCallback((_) => _detectDemoStt());
  }

  @override
  void didUpdateWidget(covariant DialogueRunnerWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.dialogue.id != widget.dialogue.id) {
      _engine = DialogueRunnerEngine(widget.dialogue)..skipNone();
      _feedback = null;
      _lastTranscript = null;
      _feedbackOk = false;
      _completedNotified = false;
      _demoChecked = false;
      _shuffledForTurnId = null;
      _resyncShuffledChoices();
      WidgetsBinding.instance.addPostFrameCallback((_) => _detectDemoStt());
    }
  }

  void _resyncShuffledChoices() {
    if (_engine.isComplete) {
      _shuffledChoices = const [];
      _shuffledForTurnId = null;
      return;
    }
    final turn = _engine.current;
    if (turn.responseType != DialogueResponseType.choice) {
      _shuffledChoices = const [];
      _shuffledForTurnId = turn.id;
      return;
    }
    if (_shuffledForTurnId == turn.id && _shuffledChoices.isNotEmpty) return;
    final next = [...turn.choices]..shuffle(_rng);
    _shuffledChoices = next;
    _shuffledForTurnId = turn.id;
  }

  Future<void> _detectDemoStt() async {
    final speech = widget.speech;
    var demo = speech == null || speech is MockSpeechRecognitionService;
    if (speech is PlatformSpeechRecognitionService) {
      demo = await speech.willUseDemoFallback;
    }
    if (!mounted) return;
    setState(() {
      _demoStt = demo;
      _demoChecked = true;
    });
  }

  void _maybeComplete() {
    if (_engine.isComplete && !_completedNotified) {
      _completedNotified = true;
      widget.onComplete?.call();
    }
  }

  Future<void> _onSpeech() async {
    if (_feedbackOk) return;
    final keywords = _engine.current.expectedKeywords;
    final speech = widget.speech ??
        MockSpeechRecognitionService(
          scripted: keywords.isNotEmpty ? keywords : const ['elma'],
        );
    setState(() => _listening = true);
    var text = await speech.listenOnce();
    if (!mounted) return;
    final usedDemo = speech is MockSpeechRecognitionService ||
        (speech is PlatformSpeechRecognitionService &&
            speech.lastListenUsedDemoFallback);
    // Demo/emülatör: sabit script yerine o turdaki kelimeyi kullan.
    if (usedDemo && keywords.isNotEmpty) {
      text = keywords.first;
    }
    final eval = _engine.submitSpeech(text);
    setState(() {
      _listening = false;
      _lastTranscript = text;
      _feedback = eval.feedback;
      _feedbackOk = eval.advance;
      if (usedDemo) _demoStt = true;
    });
    widget.onAttempt?.call(eval.correct, text);
    if (eval.advance) _autoContinue();
  }

  void _onChoice(String choice) {
    if (_feedbackOk) return;
    final eval = _engine.submitChoice(choice);
    setState(() {
      _feedback = eval.feedback;
      _feedbackOk = eval.advance;
    });
    widget.onAttempt?.call(eval.correct, choice);
    if (eval.advance) _autoContinue();
  }

  /// Doğru cevapta kutlamadan sonra kendiliğinden devam et.
  void _autoContinue() {
    final turn = _engine.index;
    Future<void>.delayed(const Duration(milliseconds: 1300), () {
      if (!mounted || !_feedbackOk || _engine.index != turn) return;
      _onContinue();
    });
  }

  void _onContinue() {
    setState(() {
      _engine.goNext();
      _feedback = null;
      _feedbackOk = false;
      _lastTranscript = null;
      _shuffledForTurnId = null;
      _resyncShuffledChoices();
    });
    _maybeComplete();
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    if (_engine.isComplete) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _maybeComplete());
      return Center(child: EducationDoneCard(topic: widget.dialogue.topic));
    }
    final turn = _engine.current;
    final locked = _feedbackOk;
    _resyncShuffledChoices();
    return LayoutBuilder(
      builder: (context, constraints) {
        return SingleChildScrollView(
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (turn.imageUrl != null) ...[
                  _turnImage(turn.imageUrl!, textTheme),
                  const SizedBox(height: 20),
                ],
                Text(
                  turn.text,
                  textAlign: TextAlign.center,
                  style: textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 20),
                if (!locked &&
                    turn.responseType == DialogueResponseType.freeSpeech) ...[
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 14,
                    ),
                    decoration: BoxDecoration(
                      color: _listening
                          ? const Color(0xFFE8F5E9)
                          : const Color(0xFFEEF2FF),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: _listening
                            ? const Color(0xFFA5D6A7)
                            : const Color(0xFFD8E2FF),
                      ),
                    ),
                    child: Column(
                      children: [
                        Icon(
                          _listening ? Icons.hearing_rounded : Icons.record_voice_over_rounded,
                          color: _listening
                              ? const Color(0xFF2E7D32)
                              : LulunaColors.primary,
                          size: 28,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          _listening
                              ? 'Şu an seni dinliyoruz — konuş, tekrar et.'
                              : 'Mikrofonu aç ve kelimeyi yüksek sesle tekrar et.',
                          textAlign: TextAlign.center,
                          style: textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: LulunaColors.onSurface,
                            height: 1.35,
                          ),
                        ),
                        if (!_listening &&
                            turn.expectedKeywords.isNotEmpty) ...[
                          const SizedBox(height: 6),
                          Text(
                            'Örnek: “${turn.expectedKeywords.first}”',
                            textAlign: TextAlign.center,
                            style: textTheme.bodyMedium?.copyWith(
                              color: LulunaColors.onSurfaceVariant,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  LulunaPrimaryButton(
                    label: _listening ? 'Dinleniyor…' : 'Mikrofonla Söyle',
                    busy: _listening,
                    icon: Icons.mic,
                    onPressed: _listening ? null : _onSpeech,
                  ),
                  if (_lastTranscript != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      _lastTranscript!.trim().isEmpty
                          ? 'Ses algılanamadı. Tekrar dene.'
                          : 'Algılanan: “$_lastTranscript”',
                      textAlign: TextAlign.center,
                      style: textTheme.bodyMedium?.copyWith(
                        color: LulunaColors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ],
                if (!locked &&
                    turn.responseType == DialogueResponseType.choice)
                  for (final c in _shuffledChoices) ...[
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: LulunaSecondaryButton(
                        label: TurkishText.capitalize(c),
                        onPressed: () => _onChoice(TurkishText.capitalize(c)),
                      ),
                    ),
                  ],
                if (_feedback != null) ...[
                  const SizedBox(height: 12),
                  if (_feedbackOk)
                    const LulunaSuccessCelebrate()
                  else
                    LulunaTryAgain(message: _feedback!),
                ],

              ],
            ),
          ),
        );
      },
    );
  }

  Widget _turnImage(String url, TextTheme textTheme) {
    final isAsset = url.startsWith('assets/');
    if (!isAsset) {
      return Container(
        height: 200,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: LulunaColors.surfaceContainerLowest,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: LulunaColors.outlineVariant, width: 1.5),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              url.contains('sad') || url.contains('emotion')
                  ? Icons.sentiment_dissatisfied_outlined
                  : Icons.image_outlined,
              size: 48,
              color: LulunaColors.primary,
            ),
            const SizedBox(height: 8),
            Text(
              url.contains('sad') ? 'Üzgün Yüz' : 'Sahne Görseli',
              style: textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      );
    }

    const size = 224.0;
    return Align(
      alignment: Alignment.center,
      child: Material(
        elevation: 1,
        shadowColor: Colors.black12,
        color: LulunaColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: LulunaColors.outlineVariant, width: 1.5),
          ),
          clipBehavior: Clip.antiAlias,
          child: Image.asset(
            url,
            fit: BoxFit.cover,
            alignment: Alignment.center,
            errorBuilder: (context, error, stackTrace) => Icon(
              Icons.broken_image_outlined,
              size: 48,
              color: LulunaColors.primary,
            ),
          ),
        ),
      ),
    );
  }
}

class EducationDoneCard extends StatelessWidget {
  const EducationDoneCard({super.key, required this.topic});

  final String topic;

  @override
  Widget build(BuildContext context) {
    return EducationCelebrationPage(
      subtitle: '“$topic” diyaloğu bitti.',
      correctCount: 1,
      total: 1,
      wrongCount: 0,
      scorePercent: 100,
    );
  }
}
