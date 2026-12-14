import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme.dart';
import 'notification_providers.dart';

/// Profildeki bildirim anahtarları.
class NotificationControls extends ConsumerWidget {
  const NotificationControls({super.key});

  Future<void> _pickTime(BuildContext context, WidgetRef ref) async {
    final prefs = ref.read(notificationPrefsProvider);
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(
        hour: prefs.reminderHour,
        minute: prefs.reminderMinute,
      ),
    );
    if (picked == null) return;
    await ref.read(notificationPrefsProvider.notifier).update(
          prefs.copyWith(
            reminderHour: picked.hour,
            reminderMinute: picked.minute,
          ),
        );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final prefs = ref.watch(notificationPrefsProvider);
    final textTheme = Theme.of(context).textTheme;
    final notifier = ref.read(notificationPrefsProvider.notifier);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Ödev gelince bu cihazda uyarı gider. Açık ödev varsa seçtiğin saatte hatırlatır.',
          style: textTheme.bodySmall?.copyWith(
            color: LulunaColors.onSurfaceVariant,
            height: 1.35,
          ),
        ),
        const SizedBox(height: 10),
        _NotifToggle(
          title: 'Bildirimler Açık',
          value: prefs.enabled,
          onChanged: (v) => notifier.update(prefs.copyWith(enabled: v)),
        ),
        _NotifToggle(
          title: 'Yeni Ödev',
          subtitle: 'Anlık uyarı',
          value: prefs.enabled && prefs.homeworkAlerts,
          onChanged: !prefs.enabled
              ? null
              : (v) => notifier.update(prefs.copyWith(homeworkAlerts: v)),
        ),
        _NotifToggle(
          title: 'Günlük Hatırlatma',
          subtitle: 'Yapılmadıysa aynı gün hatırlatır',
          value: prefs.enabled && prefs.dailyReminder,
          onChanged: !prefs.enabled
              ? null
              : (v) => notifier.update(prefs.copyWith(dailyReminder: v)),
          showDivider: prefs.enabled && prefs.dailyReminder,
        ),
        if (prefs.enabled && prefs.dailyReminder)
          InkWell(
            onTap: () => _pickTime(context, ref),
            borderRadius: BorderRadius.circular(12),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Hatırlatma Saati',
                      style: textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: LulunaColors.onSurface,
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFD8E2FF),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      prefs.reminderClock,
                      style: textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: LulunaColors.button,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _NotifToggle extends StatelessWidget {
  const _NotifToggle({
    required this.title,
    required this.value,
    required this.onChanged,
    this.subtitle,
    this.showDivider = true,
  });

  final String title;
  final String? subtitle;
  final bool value;
  final ValueChanged<bool>? onChanged;
  final bool showDivider;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: onChanged == null
                            ? LulunaColors.onSurfaceVariant
                            : LulunaColors.onSurface,
                      ),
                    ),
                    if (subtitle != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        subtitle!,
                        style: textTheme.bodySmall?.copyWith(
                          color: LulunaColors.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              Switch(
                value: value,
                onChanged: onChanged,
              ),
            ],
          ),
        ),
        if (showDivider)
          Divider(
            height: 1,
            color: LulunaColors.outlineVariant.withValues(alpha: 0.4),
          ),
      ],
    );
  }
}
