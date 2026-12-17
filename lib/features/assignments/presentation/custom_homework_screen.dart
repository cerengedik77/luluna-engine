import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/navigation.dart';
import '../../../app/theme.dart';
import '../../education/domain/activity_models.dart';
import '../../education/presentation/activity_session_controller.dart';
import '../../placement/presentation/placement_screen.dart';
import '../domain/assignment_models.dart';
import 'assignment_providers.dart';
import '../../notifications/presentation/notification_providers.dart';

/// Öğretmenin kendi yazdığı sorulardan oluşan ödev.
///
/// Her cevap bir deneme olarak kaydedilir (öğretmen raporlarında görünür).
/// Yanlış cevapta doğru şık gösterilir ve çocuk tekrar dener.
class CustomHomeworkScreen extends ConsumerStatefulWidget {
  const CustomHomeworkScreen({super.key, required this.assignmentId});
  final String assignmentId;

  @override
  ConsumerState<CustomHomeworkScreen> createState() =>
      _CustomHomeworkScreenState();
}

class _CustomHomeworkScreenState extends ConsumerState<CustomHomeworkScreen> {
  var _index = 0;
  String? _wrong;
  var _done = false;
  DateTime _shownAt = DateTime.now();
  final _shuffled = <int, List<String>>{};

  HomeworkAssignment? get _assignment {
    for (final a in ref.read(assignmentRepositoryProvider).loadAll()) {
      if (a.id == widget.assignmentId) return a;
    }
    return null;
  }

  List<String> _choices(CustomQuestion q) =>
      _shuffled.putIfAbsent(_index, () => [...q.choices]..shuffle());

  Future<void> _answer(HomeworkAssignment a, CustomQuestion q, String c) async {
    final studentId = ref.read(placementStudentIdProvider);
    final ok = c == q.answer;
    final now = DateTime.now();
    await ref.read(activityAttemptRepositoryProvider).append(ActivityAttempt(
          id: 'ch_${a.id}_${_index}_${now.millisecondsSinceEpoch}',
          studentId: studentId,
          skill: a.skill.name,
          category: customHomeworkCategory,
          difficulty: a.difficulty.name,
          questionId: 'custom:${a.id}:$_index',
          givenAnswer: c,
          correct: ok,
          attemptedAt: now,
          durationMs: now.difference(_shownAt).inMilliseconds,
        ));
    if (!mounted) return;
    if (!ok) {
      setState(() => _wrong = c);
      return;
    }
    if (_index + 1 >= a.customQuestions.length) {
      await ref.read(assignmentRepositoryProvider).markCompletedById(
            a.id,
            studentId,
            aliases: childIdentityIds(ref.read),
          );
      ref.read(assignmentRefreshProvider.notifier).bump();
      unawaited(pushHomeworkCompletion(ref.read, [a.id]));
      unawaited(notifyHomeworkCompleted(read: ref.read, ids: [a.id]));
      unawaited(refreshHomeworkReminders(read: ref.read));
      if (mounted) setState(() => _done = true);
      return;
    }
    setState(() {
      _index++;
      _wrong = null;
      _shownAt = DateTime.now();
    });
  }

  @override
  Widget build(BuildContext context) {
    final a = _assignment;
    final text = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(
        title: Text(a?.title ?? 'Ödev'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () =>
              lulunaGoBack(context, fallbackLocation: '/student/homework'),
        ),
      ),
      body: SafeArea(
        child: a == null || a.customQuestions.isEmpty
            ? const Center(child: Text('Ödev bulunamadı.'))
            : _done
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.celebration_outlined, size: 72),
                          const SizedBox(height: 16),
                          Text('Ödevi bitirdin!',
                              style: text.headlineSmall
                                  ?.copyWith(fontWeight: FontWeight.w700)),
                          const SizedBox(height: 24),
                          FilledButton(
                            onPressed: () => lulunaGoBack(context,
                                fallbackLocation: '/student/homework'),
                            child: const Text('Ödevlere dön'),
                          ),
                        ],
                      ),
                    ),
                  )
                : ListView(
                    padding: const EdgeInsets.all(20),
                    children: [
                      Text(
                        'Soru ${_index + 1} / ${a.customQuestions.length}',
                        style: text.labelLarge
                            ?.copyWith(color: LulunaColors.onSurfaceVariant),
                      ),
                      const SizedBox(height: 4),
                      LinearProgressIndicator(
                        value: (_index + 1) / a.customQuestions.length,
                      ),
                      const SizedBox(height: 24),
                      Text(
                        a.customQuestions[_index].text,
                        style: text.headlineSmall
                            ?.copyWith(fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 24),
                      for (final c in _choices(a.customQuestions[_index])) ...[
                        SizedBox(
                          height: 68,
                          child: OutlinedButton(
                            style: OutlinedButton.styleFrom(
                              textStyle: text.titleLarge,
                              side: BorderSide(
                                width: 2,
                                color: _wrong != null &&
                                        c == a.customQuestions[_index].answer
                                    ? const Color(0xFF16A34A)
                                    : c == _wrong
                                        ? const Color(0xFFDC2626)
                                        : LulunaColors.outlineVariant,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(18),
                              ),
                            ),
                            onPressed: () =>
                                _answer(a, a.customQuestions[_index], c),
                            child: Text(c),
                          ),
                        ),
                        const SizedBox(height: 12),
                      ],
                      if (_wrong != null)
                        Text(
                          'Yeşil olan doğru cevap. Ona dokun.',
                          textAlign: TextAlign.center,
                          style: text.titleMedium,
                        ),
                    ],
                  ),
      ),
    );
  }
}
