import 'package:flutter/material.dart';

import '../../app/theme.dart';
import 'kvkk_text.dart';

/// Aydınlatma + açık rıza metninin tamamı, küçük yazıyla (standart biçim).
class KvkkDocument extends StatelessWidget {
  const KvkkDocument({super.key, this.teacher = false});

  final bool teacher;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final consent =
        teacher ? KvkkText.teacherConsentSection : KvkkText.consentSection;
    final headingStyle = textTheme.labelMedium?.copyWith(
      fontWeight: FontWeight.w700,
      color: const Color(0xFF334155),
      fontSize: 11.5,
    );
    final bodyStyle = textTheme.bodySmall?.copyWith(
      color: const Color(0xFF64748B),
      height: 1.4,
      fontSize: 11,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Kişisel Verilerin Korunması Hakkında Aydınlatma Metni ve '
          'Açık Rıza Metni',
          style: textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.w700,
            color: LulunaColors.onSurface,
          ),
        ),
        const SizedBox(height: 10),
        for (final (title, body) in [...KvkkText.sections, consent]) ...[
          Text(title, style: headingStyle),
          const SizedBox(height: 2),
          Text(body, style: bodyStyle),
          const SizedBox(height: 8),
        ],
        Text('Metin sürümü: ${KvkkText.version}', style: bodyStyle),
      ],
    );
  }
}

/// Tek onay kutusu + "Kabul Et ve Devam Et".
class KvkkAcceptBar extends StatelessWidget {
  const KvkkAcceptBar({
    super.key,
    required this.accepted,
    required this.onChanged,
    required this.onSubmit,
    required this.label,
    this.busy = false,
    this.error,
  });

  final bool accepted;
  final ValueChanged<bool> onChanged;
  final VoidCallback onSubmit;
  final String label;
  final bool busy;
  final String? error;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 14),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            InkWell(
              onTap: () => onChanged(!accepted),
              child: Row(
                children: [
                  Checkbox(
                    value: accepted,
                    onChanged: (v) => onChanged(v ?? false),
                    activeColor: LulunaColors.button,
                    visualDensity: VisualDensity.compact,
                  ),
                  Expanded(
                    child: Text(
                      label,
                      style: const TextStyle(
                        fontSize: 12.5,
                        height: 1.35,
                        color: Color(0xFF334155),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            if (error != null) ...[
              const SizedBox(height: 4),
              Text(
                error!,
                style: const TextStyle(
                  color: LulunaColors.error,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
            const SizedBox(height: 8),
            FilledButton(
              onPressed: accepted && !busy ? onSubmit : null,
              style: FilledButton.styleFrom(
                backgroundColor: LulunaColors.button,
                minimumSize: const Size.fromHeight(52),
              ),
              child: busy
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.4,
                        color: Colors.white,
                      ),
                    )
                  : const Text('Kabul Et ve Devam Et'),
            ),
          ],
        ),
      ),
    );
  }
}
