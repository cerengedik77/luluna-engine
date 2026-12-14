import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme.dart';
import '../../../app/widgets/luluna_ui.dart';
import '../../../data/models/student_profile.dart';
import '../../../data/providers.dart';

Future<void> showEducationAccessibilitySheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: LulunaColors.surfaceContainerLowest,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (context) => const EducationAccessibilitySheet(),
  );
}

/// Öğrenci erişilebilirlik tercihleri — sesli yönerge mimarisine hazır.
class EducationAccessibilitySheet extends StatelessWidget {
  const EducationAccessibilitySheet({super.key});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: LulunaColors.outlineVariant,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Erişilebilirlik',
              style: textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Bu ayarlar yalnızca bu cihazda saklanır.',
              style: textTheme.bodyMedium?.copyWith(
                color: LulunaColors.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 20),
            const EducationAccessibilityControls(),
            const SizedBox(height: 24),
            LulunaPrimaryButton(
              label: 'Tamam',
              onPressed: () => Navigator.of(context).pop(),
            ),
          ],
        ),
      ),
    );
  }
}

/// Profil ve hızlı ayar sayfasında paylaşılan erişilebilirlik kontrolleri.
class EducationAccessibilityControls extends ConsumerWidget {
  const EducationAccessibilityControls({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(educationAccessibilityProvider);
    final textTheme = Theme.of(context).textTheme;
    final notifier = ref.read(educationAccessibilityProvider.notifier);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _AccessToggle(
          title: 'Sesli Yönergeler',
          subtitle: 'Soru metni sesli okunur',
          value: settings.voiceInstructions,
          onChanged: (v) =>
              notifier.update(settings.copyWith(voiceInstructions: v)),
        ),
        _AccessToggle(
          title: 'Yüksek Kontrast',
          value: settings.highContrast,
          onChanged: (v) =>
              notifier.update(settings.copyWith(highContrast: v)),
        ),
        _AccessToggle(
          title: 'Az Dikkat Dağıtma',
          subtitle: 'İkincil metinleri sadeleştirir',
          value: settings.reducedDistractionMode,
          onChanged: (v) =>
              notifier.update(settings.copyWith(reducedDistractionMode: v)),
        ),
        _AccessToggle(
          title: 'Ses Açık',
          subtitle: 'Kapalıyken TTS susturulur',
          value: settings.soundEnabled,
          onChanged: (v) =>
              notifier.update(settings.copyWith(soundEnabled: v)),
          showDivider: false,
        ),
        const SizedBox(height: 14),
        Text(
          'Yazı Boyutu',
          style: textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.w700,
            color: LulunaColors.onSurface,
          ),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            for (final option in const [
              (TextScale.small, 'Küçük'),
              (TextScale.medium, 'Orta'),
              (TextScale.large, 'Büyük'),
            ]) ...[
              if (option.$1 != TextScale.small) const SizedBox(width: 8),
              Expanded(
                child: _SizeChip(
                  label: option.$2,
                  selected: settings.textSize == option.$1,
                  onTap: () =>
                      notifier.update(settings.copyWith(textSize: option.$1)),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 18),
        Text(
          'İpucu Bekleme Süresi',
          style: textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.w700,
            color: LulunaColors.onSurface,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          'Bu sürede cevap gelmezse doğru şık işaretlenir',
          style: textTheme.bodySmall?.copyWith(
            color: LulunaColors.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            for (final seconds in AccessibilitySettings.hintDelayOptions) ...[
              if (seconds != AccessibilitySettings.hintDelayOptions.first)
                const SizedBox(width: 8),
              Expanded(
                child: _SizeChip(
                  label: seconds == 0 ? 'Kapalı' : '$seconds sn',
                  selected: settings.hintDelaySeconds == seconds,
                  onTap: () => notifier.update(
                    settings.copyWith(hintDelaySeconds: seconds),
                  ),
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }
}

class _AccessToggle extends StatelessWidget {
  const _AccessToggle({
    required this.title,
    required this.value,
    required this.onChanged,
    this.subtitle,
    this.showDivider = true,
  });

  final String title;
  final String? subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;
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
                        color: LulunaColors.onSurface,
                      ),
                    ),
                    if (subtitle != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        subtitle!,
                        style: textTheme.bodySmall?.copyWith(
                          color: LulunaColors.onSurfaceVariant,
                          height: 1.3,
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

class _SizeChip extends StatelessWidget {
  const _SizeChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? const Color(0xFFD8E2FF) : const Color(0xFFF0F3FF),
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          height: 40,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: selected
                  ? LulunaColors.button.withValues(alpha: 0.45)
                  : Colors.transparent,
            ),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 13,
              color: selected
                  ? LulunaColors.button
                  : LulunaColors.onSurfaceVariant,
            ),
          ),
        ),
      ),
    );
  }
}
