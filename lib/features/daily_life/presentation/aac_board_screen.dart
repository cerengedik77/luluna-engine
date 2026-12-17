import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/navigation.dart';
import '../../../app/theme.dart';
import '../../../app/widgets/education_hub_ui.dart';
import '../../../app/widgets/education_ui.dart';
import '../../../core/communication/communication_board.dart';
import '../../../data/models/skill_level.dart';
import '../../../data/providers.dart';
import '../../education/domain/activity_models.dart';
import '../../education/presentation/activity_session_controller.dart';
import '../../../data/models/family_linking.dart';

class AacBoardScreen extends ConsumerStatefulWidget {
  const AacBoardScreen({super.key});

  @override
  ConsumerState<AacBoardScreen> createState() => _AacBoardScreenState();
}

class _AacBoardScreenState extends ConsumerState<AacBoardScreen> {
  static const _prefsKey = 'aac_usage_v1';
  late CommunicationBoard _board;
  String? _lastSpoken;
  var _ready = false;

  @override
  void initState() {
    super.initState();
    _board = CommunicationBoard(cards: CommunicationBoard.defaultCards());
    _loadUsage();
  }

  Future<void> _loadUsage() async {
    final prefs = ref.read(sharedPreferencesProvider);
    final raw = prefs.getString(_prefsKey);
    if (raw != null && raw.isNotEmpty) {
      try {
        final map = Map<String, dynamic>.from(jsonDecode(raw) as Map);
        _board.setUsageCounts({
          for (final e in map.entries)
            e.key: e.value is int
                ? e.value as int
                : int.tryParse('${e.value}') ?? 0,
        });
      } catch (_) {}
    }
    if (mounted) setState(() => _ready = true);
  }

  Future<void> _saveUsage() async {
    final prefs = ref.read(sharedPreferencesProvider);
    await prefs.setString(_prefsKey, jsonEncode(_board.usageSnapshot()));
  }

  Future<void> _onTap(CommCard card) async {
    final tapped = _board.tap(card.id);
    if (tapped == null) return;
    setState(() => _lastSpoken = tapped.label);
    await _saveUsage();
    final soundOn = ref.read(educationAccessibilityProvider).soundEnabled;
    if (soundOn) {
      try {
        final tone = ref.read(appStateProvider).profile?.voiceTone;
        final speech = ref.read(speechServiceProvider);
        if (tone != null) await speech.configureTone(tone);
        await speech.speak(tapped.label);
      } catch (_) {}
    }
    final profile = ref.read(currentStudentProfileProvider).asData?.value;
    final studentId =
        profile?.id ?? FamilyLinking.childIdFor(ref.read(authStateProvider)?.userId);
    final now = DateTime.now();
    await ref.read(activityAttemptRepositoryProvider).append(
          ActivityAttempt(
            id: 'aac_${now.millisecondsSinceEpoch}',
            studentId: studentId,
            skill: SkillArea.communication.name,
            category: 'aac',
            difficulty: SkillTier.easy.name,
            questionId: tapped.id,
            givenAnswer: tapped.label,
            correct: true,
            attemptedAt: now,
          ),
        );
  }

  IconData _icon(String name) => switch (name) {
        'water_drop' => Icons.water_drop_outlined,
        'restaurant' => Icons.restaurant_outlined,
        'handshake' => Icons.handshake_outlined,
        'wc' => Icons.wc_outlined,
        'pause_circle' => Icons.pause_circle_outline,
        'thumb_up' => Icons.thumb_up_outlined,
        'thumb_down' => Icons.thumb_down_outlined,
        'add_circle' => Icons.add_circle_outline,
        _ => Icons.chat_bubble_outline,
      };

  @override
  Widget build(BuildContext context) {
    if (!_ready) {
      return const WithEducationAccessibility(
        child: Scaffold(body: Center(child: CircularProgressIndicator())),
      );
    }
    final cards = _board.cards;
    final reduce =
        ref.watch(educationAccessibilityProvider).reducedDistractionMode;
    return EducationChromeScaffold(
      title: 'AAC Panosu',
      onBack: () {
        ref.read(speechServiceProvider).stop();
        lulunaGoBack(context, fallbackLocation: '/student/daily-life');
      },
      body: Padding(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
        child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Dokununca sesli söylenir. Kartlar yerinde kalır.',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: LulunaColors.onSurfaceVariant,
                      ),
                ),
                if (_lastSpoken != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    'Söylenen: “$_lastSpoken”',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                ],
                const SizedBox(height: 12),
                Expanded(
                  child: GridView.builder(
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      mainAxisSpacing: 14,
                      crossAxisSpacing: 12,
                      childAspectRatio: 1.05,
                    ),
                    itemCount: cards.length,
                    itemBuilder: (context, i) {
                      final c = cards[i];
                      return Material(
                        color: LulunaColors.secondaryContainer,
                        borderRadius: BorderRadius.circular(16),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(16),
                          onTap: () => _onTap(c),
                          child: Padding(
                            padding: const EdgeInsets.all(12),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(_icon(c.iconName), size: 52),
                                const SizedBox(height: 8),
                                Text(
                                  c.label,
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 20,
                                  ),
                                ),
                                if (!reduce)
                                  Text(
                                    '×${c.usageCount}',
                                    style: Theme.of(context)
                                        .textTheme
                                        .labelSmall
                                        ?.copyWith(
                                          color: LulunaColors.onSurfaceVariant,
                                        ),
                                  ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
    );
  }
}
