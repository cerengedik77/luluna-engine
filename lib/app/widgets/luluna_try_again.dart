import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';

import 'lottie_prefetch.dart';
import 'luluna_ui.dart';

/// Yanlış cevap — failed animasyonu + “Tekrar dene”.
/// Boyut, Tebrikler bandı (~56) ile uyumlu.
class LulunaTryAgain extends StatefulWidget {
  const LulunaTryAgain({
    super.key,
    this.message = 'Tekrar dene.',
  });

  final String message;

  @override
  State<LulunaTryAgain> createState() => _LulunaTryAgainState();
}

class _LulunaTryAgainState extends State<LulunaTryAgain>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 220),
  )..forward();

  late final Animation<double> _scale = CurvedAnimation(
    parent: _c,
    curve: Curves.easeOutCubic,
  );

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ScaleTransition(
      scale: Tween<double>(begin: 0.96, end: 1).animate(_scale),
      child: FadeTransition(
        opacity: Tween<double>(begin: 0.55, end: 1).animate(_scale),
        child: LulunaCard(
          color: const Color(0xFFFFF1F2),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          child: SizedBox(
            height: 40,
            child: Row(
              children: [
                SizedBox(
                  width: 36,
                  height: 36,
                  child: Lottie.asset(
                    LulunaLottiePrefetch.failed,
                    fit: BoxFit.contain,
                    repeat: false,
                    frameRate: FrameRate.max,
                    frameBuilder: (context, child, composition) {
                      if (composition == null) {
                        return const Icon(
                          Icons.refresh_rounded,
                          size: 28,
                          color: Color(0xFFBE123C),
                        );
                      }
                      return child;
                    },
                    errorBuilder: (context, error, stackTrace) => const Icon(
                      Icons.refresh_rounded,
                      size: 28,
                      color: Color(0xFFBE123C),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    widget.message,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: const Color(0xFF9F1239),
                        ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
