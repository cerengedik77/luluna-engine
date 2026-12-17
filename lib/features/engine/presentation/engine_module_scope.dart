import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/models/skill_level.dart';
import '../../../data/providers.dart';
import '../../education/presentation/activity_session_controller.dart';
import 'calm_break_overlay.dart';
import 'engine_providers.dart';
import 'telemetry_capture.dart';
import '../../../data/models/family_linking.dart';

/// Soru oturumu dışındaki bir modül ekranını (yapboz, çizgi, hafıza, günlük
/// yaşam, iletişim…) LuLuna motoruna bağlar: ekran açılınca oturum başlar,
/// kapanınca biter; dokunma ve duraksama kaydedilir, gerekirse mola açılır.
class EngineModuleScope extends ConsumerStatefulWidget {
  const EngineModuleScope({
    super.key,
    required this.skill,
    required this.category,
    required this.child,
  });

  final SkillArea skill;
  final String category;
  final Widget child;

  @override
  ConsumerState<EngineModuleScope> createState() => _EngineModuleScopeState();
}

class _EngineModuleScopeState extends ConsumerState<EngineModuleScope> {
  late final LiveEngineNotifier _engine;
  String? _sessionId;

  @override
  void initState() {
    super.initState();
    _engine = ref.read(liveEngineProvider.notifier);
    // Sağlayıcılar çizim sırasında değiştirilmez; ilk kareden sonra başlat.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final authId = FamilyLinking.childIdFor(ref.read(authStateProvider)?.userId, fallback: '');
      final profileId =
          ref.read(currentStudentProfileProvider).asData?.value?.id;
      final studentId =
          (profileId != null && profileId.isNotEmpty) ? profileId : authId;
      if (studentId.isEmpty) return;
      _engine.startSession(
        studentId: studentId,
        category: widget.category,
        skill: widget.skill.name,
        difficulty: '',
        history:
            ref.read(activityAttemptRepositoryProvider).forStudent(studentId),
      );
      _sessionId = ref.read(liveEngineProvider).sessionId;
    });
  }

  @override
  void dispose() {
    final id = _sessionId;
    if (id != null) {
      final engine = _engine;
      // Ağaç kapanırken sağlayıcıyı değiştirmemek için bir sonraki tura bırak.
      scheduleMicrotask(
        () => engine.endSession(completed: true, sessionId: id),
      );
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final breakVisible =
        ref.watch(liveEngineProvider.select((s) => s.breakVisible));
    return TelemetryCapture(
      child: Stack(
        fit: StackFit.expand,
        children: [
          widget.child,
          if (breakVisible)
            CalmBreakOverlay(
              onReady: () => ref.read(liveEngineProvider.notifier).onBreakTaken(),
            ),
        ],
      ),
    );
  }
}
