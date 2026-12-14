import 'package:flutter/material.dart';

import '../../../app/theme.dart';

/// Yüklenme sinyali yükselince gösterilen sade mola ekranı.
///
/// Animasyon, ses ve parlak renk içermez; tek büyük düğme vardır.
class CalmBreakOverlay extends StatelessWidget {
  const CalmBreakOverlay({super.key, required this.onReady});

  final VoidCallback onReady;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Positioned.fill(
      child: Semantics(
        label: 'Mola ekranı',
        child: ColoredBox(
          color: LulunaColors.surfaceContainerLowest,
          child: SafeArea(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 120,
                      height: 120,
                      decoration: const BoxDecoration(
                        color: LulunaColors.surfaceContainer,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.spa_outlined,
                        size: 56,
                        color: LulunaColors.primary,
                      ),
                    ),
                    const SizedBox(height: 28),
                    Text(
                      'Biraz dinlenelim',
                      textAlign: TextAlign.center,
                      style: text.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: LulunaColors.onSurface,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Hazır olduğunda devam edebilirsin.',
                      textAlign: TextAlign.center,
                      style: text.titleMedium?.copyWith(
                        color: LulunaColors.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 36),
                    SizedBox(
                      width: 240,
                      height: 64,
                      child: FilledButton(
                        onPressed: onReady,
                        child: Text(
                          'Hazırım',
                          style: text.titleLarge?.copyWith(
                            color: LulunaColors.onPrimary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
