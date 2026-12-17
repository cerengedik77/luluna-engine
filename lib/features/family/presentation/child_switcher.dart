import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme.dart';
import '../../../data/providers.dart';
import '../data/child_registry.dart';

/// Velinin çocukları arasında geçiş ve yeni çocuk ekleme.
///
/// Her çocuğun profili, etkinlik geçmişi, ödevleri ve öğretmen davet kodu
/// ayrıdır. Seçili çocuk değişince veli paneli o çocuğu gösterir.
class ChildSwitcher extends ConsumerWidget {
  const ChildSwitcher({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final activeKey = ref.watch(activeChildProvider);
    final currentName = ref.watch(appStateProvider).profile?.name.trim() ?? '';
    final registry = ref.watch(childRegistryProvider);
    final children = registry.list(
      firstChildName: activeKey.isEmpty ? currentName : '',
    );
    final text = Theme.of(context).textTheme;

    String labelFor(ChildEntry e, int i) {
      if (e.key == activeKey && currentName.isNotEmpty) return currentName;
      if (e.name.trim().isNotEmpty) return e.name.trim();
      return '${i + 1}. çocuk';
    }

    Future<void> select(String key) async {
      if (key == activeKey) return;
      await ref.read(activeChildProvider.notifier).select(key);
      ref.invalidate(parentInviteCodeProvider);
    }

    Future<void> add() async {
      final name = await _askName(context);
      if (name == null || name.trim().isEmpty) return;
      final key = await registry.add(
        name.trim(),
        firstChildName: activeKey.isEmpty ? currentName : '',
      );
      await ref.read(activeChildProvider.notifier).select(key);
      ref.invalidate(parentInviteCodeProvider);
      if (!context.mounted) return;
      context.push('/onboarding/profile?name=${Uri.encodeComponent(name.trim())}');
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (var i = 0; i < children.length; i++)
              ChoiceChip(
                label: Text(labelFor(children[i], i)),
                selected: children[i].key == activeKey,
                onSelected: (_) => select(children[i].key),
                selectedColor: LulunaColors.primaryContainer.withValues(alpha: 0.18),
              ),
            ActionChip(
              avatar: const Icon(Icons.add, size: 18),
              label: const Text('Çocuk ekle'),
              onPressed: add,
            ),
          ],
        ),
        if (children.length > 1) ...[
          const SizedBox(height: 6),
          Text(
            'Seçili çocuğun ekranı, raporları ve öğretmen kodu gösterilir.',
            style: text.bodySmall?.copyWith(
              color: LulunaColors.onSurfaceVariant,
            ),
          ),
        ],
      ],
    );
  }

  static Future<String?> _askName(BuildContext context) {
    final ctrl = TextEditingController();
    return showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Yeni çocuk ekle'),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          textCapitalization: TextCapitalization.words,
          decoration: const InputDecoration(
            labelText: 'Çocuğun adı',
            helperText: 'Sonraki adımda profil bilgilerini dolduracaksınız.',
          ),
          onSubmitted: (v) => Navigator.pop(ctx, v),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Vazgeç'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, ctrl.text),
            child: const Text('Devam'),
          ),
        ],
      ),
    );
  }
}
