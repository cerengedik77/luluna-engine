import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'engine_providers.dart';

/// Oturum ekranını sarar: dokunmaları, uzun duraksamaları ve uygulamanın
/// arka plana geçişini motora iletir. Görünür bir şey çizmez.
///
/// Yalnızca dokunma zamanı kaydedilir; ekran görüntüsü, kamera ya da
/// mikrofon kullanılmaz.
class TelemetryCapture extends ConsumerStatefulWidget {
  const TelemetryCapture({
    super.key,
    required this.child,
    this.idleThreshold = const Duration(seconds: 20),
  });

  final Widget child;
  final Duration idleThreshold;

  @override
  ConsumerState<TelemetryCapture> createState() => _TelemetryCaptureState();
}

class _TelemetryCaptureState extends ConsumerState<TelemetryCapture>
    with WidgetsBindingObserver {
  Timer? _ticker;
  DateTime _lastInteraction = DateTime.now();
  bool _idleReported = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) => _checkIdle());
  }

  @override
  void dispose() {
    _ticker?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final engine = ref.read(liveEngineProvider.notifier);
    if (state == AppLifecycleState.paused) {
      engine.onAppPaused();
    } else if (state == AppLifecycleState.resumed) {
      _lastInteraction = DateTime.now();
      _idleReported = false;
      engine.onAppResumed();
    }
  }

  void _checkIdle() {
    if (!mounted || _idleReported) return;
    final live = ref.read(liveEngineProvider);
    if (!live.active || live.breakVisible) {
      _lastInteraction = DateTime.now();
      return;
    }
    final idle = DateTime.now().difference(_lastInteraction);
    if (idle >= widget.idleThreshold) {
      _idleReported = true;
      ref.read(liveEngineProvider.notifier).onIdle(idle);
    }
  }

  void _onPointerDown(PointerDownEvent _) {
    _lastInteraction = DateTime.now();
    _idleReported = false;
    ref.read(liveEngineProvider.notifier).onTap();
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: _onPointerDown,
      child: widget.child,
    );
  }
}
