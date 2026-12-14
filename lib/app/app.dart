import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/app_features.dart';
import '../data/models/user_role.dart';
import '../data/providers.dart';
import '../data/services/notification_dispatcher.dart';
import '../features/notifications/presentation/notification_providers.dart';
import 'router.dart';
import 'theme.dart';
import 'widgets/luluna_ui.dart';

class LulunaApp extends ConsumerWidget {
  const LulunaApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(notificationBootstrapProvider);
    final dispatcher = ref.read(notificationDispatcherProvider);
    if (dispatcher is LocalNotificationDispatcher) {
      dispatcher.onTap = (payload) {
        if (payload != 'homework') return;
        final role = ref.read(appStateProvider).role;
        final router = ref.read(routerProvider);
        switch (role) {
          case UserRole.parent:
            router.go('/parent');
          case UserRole.teacher:
          case UserRole.admin:
            router.go(
              AppFeatures.enableTeacher
                  ? '/teacher/assignments'
                  : '/parent',
            );
          default:
            router.go('/student');
        }
      };
    }
    return MaterialApp.router(
      title: 'LuLuna',
      debugShowCheckedModeBanner: false,
      theme: LulunaTheme.light(),
      routerConfig: ref.watch(routerProvider),
      builder: (context, child) {
        // Stitch Clinical Serenity: tüm rotalarda aynı atmosferik zemin.
        return LulunaAtmosphericBackground(
          child: child ?? const SizedBox.shrink(),
        );
      },
    );
  }
}
