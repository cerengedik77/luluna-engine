import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme.dart';
import '../../../app/widgets/education_ui.dart';
import '../../../app/widgets/luluna_ui.dart';
import '../../../data/providers.dart';
import '../../../data/repositories/family_session_repository.dart';
import '../../parent/presentation/parent_home_screen.dart';
import 'family_session_providers.dart';

enum FamilyPinMode { create, unlock, change }

Future<bool> showFamilyPinSheet(
  BuildContext context, {
  required FamilyPinMode mode,
}) async {
  final result = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => FamilyPinSheet(mode: mode),
  );
  return result == true;
}

class FamilyPinSheet extends ConsumerStatefulWidget {
  const FamilyPinSheet({super.key, required this.mode});

  final FamilyPinMode mode;

  @override
  ConsumerState<FamilyPinSheet> createState() => _FamilyPinSheetState();
}

class _FamilyPinSheetState extends ConsumerState<FamilyPinSheet> {
  var _buffer = '';
  var _firstPin = '';
  var _step = 0;
  String? _error;
  var _busy = false;

  String get _title => switch (widget.mode) {
        FamilyPinMode.create =>
          _step == 0 ? 'Veli Kodu Belirle' : 'Kodu Tekrar Yaz',
        FamilyPinMode.unlock => 'Veli Kodu',
        FamilyPinMode.change => _step == 0
            ? 'Mevcut Kod'
            : _step == 1
                ? 'Yeni Kod'
                : 'Yeni Kodu Tekrar Yaz',
      };

  String get _subtitle => switch (widget.mode) {
        FamilyPinMode.create =>
          '4 haneli kod. Çocuk ekranından veli paneline dönmek için gerekir.',
        FamilyPinMode.unlock =>
          'Veli paneli, ayarlar ve çıkış bu kodla açılır.',
        FamilyPinMode.change => 'Yalnızca veli bilir.',
      };

  void _tapDigit(String d) {
    if (_busy || _buffer.length >= FamilySessionRepository.pinLength) return;
    HapticFeedback.selectionClick();
    setState(() {
      _buffer += d;
      _error = null;
    });
    if (_buffer.length == FamilySessionRepository.pinLength) {
      _submit();
    }
  }

  void _backspace() {
    if (_busy || _buffer.isEmpty) return;
    HapticFeedback.lightImpact();
    setState(() {
      _buffer = _buffer.substring(0, _buffer.length - 1);
      _error = null;
    });
  }

  Future<void> _submit() async {
    final pin = _buffer;
    final repo = ref.read(familySessionRepositoryProvider);
    setState(() => _busy = true);
    try {
      switch (widget.mode) {
        case FamilyPinMode.create:
          if (_step == 0) {
            _firstPin = pin;
            _buffer = '';
            _step = 1;
            return;
          }
          if (pin != _firstPin) {
            _buffer = '';
            _step = 0;
            _firstPin = '';
            _error = 'Kodlar eşleşmedi. Yeniden dene.';
            return;
          }
          await repo.savePin(pin);
          if (mounted) Navigator.of(context).pop(true);
        case FamilyPinMode.unlock:
          if (!repo.verifyPin(pin)) {
            _buffer = '';
            _error = 'Kod yanlış.';
            return;
          }
          if (mounted) Navigator.of(context).pop(true);
        case FamilyPinMode.change:
          if (_step == 0) {
            if (!repo.verifyPin(pin)) {
              _buffer = '';
              _error = 'Mevcut kod yanlış.';
              return;
            }
            _buffer = '';
            _step = 1;
            return;
          }
          if (_step == 1) {
            _firstPin = pin;
            _buffer = '';
            _step = 2;
            return;
          }
          if (pin != _firstPin) {
            _buffer = '';
            _step = 1;
            _firstPin = '';
            _error = 'Kodlar eşleşmedi. Yeniden dene.';
            return;
          }
          await repo.savePin(pin);
          if (mounted) Navigator.of(context).pop(true);
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _forgot() async {
    final ok = await showLulunaConfirmDialog(
      context,
      title: 'Kodu Unuttun mu?',
      body:
          'Veli kodu silinir ve oturum kapanır. '
          'Mail ile tekrar giriş yapman gerekir.',
      confirmLabel: 'Çıkış Yap',
      cancelLabel: 'Vazgeç',
      stacked: true,
      icon: Icons.logout,
      destructive: true,
    );
    if (!ok || !mounted) return;
    try {
      await ref.read(familySessionRepositoryProvider).clearPin();
      await ref.read(authStateProvider.notifier).signOut();
      await ref.read(appStateProvider.notifier).reset();
      ref.read(loginPathProvider.notifier).clear();
    } catch (_) {}
    if (!mounted) return;
    Navigator.of(context).pop(false);
    if (context.mounted) context.go('/auth');
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final bottom = MediaQuery.viewInsetsOf(context).bottom;
    final hasError = _error != null;

    return Padding(
      padding: EdgeInsets.only(bottom: bottom),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: LulunaRadius.sheetBorder,
          boxShadow: LulunaShadows.sheet,
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 10, 24, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 44,
                  height: 5,
                  decoration: BoxDecoration(
                    color: LulunaColors.outlineVariant.withValues(alpha: 0.7),
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
                const SizedBox(height: 20),
                const EducationModuleIcon(
                  icon: Icons.lock_outline_rounded,
                  size: 56,
                  background: Color(0xFFD8E2FF),
                  foreground: LulunaColors.primaryContainer,
                  radius: 16,
                ),
                const SizedBox(height: 16),
                Text(
                  _title,
                  textAlign: TextAlign.center,
                  style: textTheme.titleLarge?.copyWith(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: LulunaColors.onSurface,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  _subtitle,
                  textAlign: TextAlign.center,
                  style: textTheme.bodyMedium?.copyWith(
                    fontSize: 15,
                    height: 1.4,
                    color: LulunaColors.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 28),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    for (var i = 0;
                        i < FamilySessionRepository.pinLength;
                        i++) ...[
                      if (i > 0) const SizedBox(width: 14),
                      _PinDot(
                        filled: i < _buffer.length,
                        error: hasError,
                      ),
                    ],
                  ],
                ),
                AnimatedSize(
                  duration: const Duration(milliseconds: 180),
                  child: hasError
                      ? Padding(
                          padding: const EdgeInsets.only(top: 14),
                          child: Text(
                            _error!,
                            textAlign: TextAlign.center,
                            style: textTheme.bodyMedium?.copyWith(
                              color: LulunaColors.error,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        )
                      : const SizedBox(height: 14),
                ),
                const SizedBox(height: 8),
                for (final row in const [
                  ['1', '2', '3'],
                  ['4', '5', '6'],
                  ['7', '8', '9'],
                ]) ...[
                  Row(
                    children: [
                      for (var i = 0; i < row.length; i++) ...[
                        if (i > 0) const SizedBox(width: 12),
                        Expanded(
                          child: _PinKey(
                            digit: row[i],
                            onTap: _tapDigit,
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 12),
                ],
                Row(
                  children: [
                    Expanded(
                      child: widget.mode == FamilyPinMode.unlock
                          ? SizedBox(
                              height: 60,
                              child: TextButton(
                                onPressed: _busy ? null : _forgot,
                                style: TextButton.styleFrom(
                                  foregroundColor: LulunaColors.primaryContainer,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 4,
                                  ),
                                  textStyle: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 15,
                                    height: 1.2,
                                  ),
                                ),
                                child: const Text(
                                  'Kodu\nUnuttum',
                                  textAlign: TextAlign.center,
                                  maxLines: 2,
                                ),
                              ),
                            )
                          : const SizedBox(height: 60),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _PinKey(digit: '0', onTap: _tapDigit),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _PinKey(
                        digit: '',
                        icon: Icons.backspace_outlined,
                        onTap: (_) => _backspace(),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PinDot extends StatelessWidget {
  const _PinDot({required this.filled, this.error = false});

  final bool filled;
  final bool error;

  @override
  Widget build(BuildContext context) {
    final border = error
        ? LulunaColors.error
        : filled
            ? LulunaColors.primaryContainer
            : LulunaColors.outlineVariant;
    final fill = error && filled
        ? LulunaColors.error
        : filled
            ? LulunaColors.primaryContainer
            : Colors.transparent;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 140),
      curve: Curves.easeOut,
      width: 18,
      height: 18,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: fill,
        border: Border.all(color: border, width: 2),
        boxShadow: filled && !error
            ? [
                BoxShadow(
                  color: LulunaColors.primaryContainer.withValues(alpha: 0.28),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ]
            : null,
      ),
    );
  }
}

class _PinKey extends StatelessWidget {
  const _PinKey({
    required this.digit,
    required this.onTap,
    this.icon,
  });

  final String digit;
  final IconData? icon;
  final void Function(String digit) onTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 60,
      child: Material(
        color: const Color(0xFFF0F3FF),
        elevation: 0,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          splashColor: LulunaColors.primaryContainer.withValues(alpha: 0.12),
          highlightColor: LulunaColors.primaryContainer.withValues(alpha: 0.06),
          onTap: () => onTap(digit),
          child: Center(
            child: icon != null
                ? Icon(
                    icon,
                    size: 26,
                    color: LulunaColors.primaryContainer,
                  )
                : Text(
                    digit,
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                          fontSize: 26,
                          fontWeight: FontWeight.w700,
                          color: LulunaColors.onSurface,
                        ),
                  ),
          ),
        ),
      ),
    );
  }
}

Future<void> enterChildMode(WidgetRef ref, BuildContext context) async {
  final repo = ref.read(familySessionRepositoryProvider);
  if (!repo.hasPin) {
    final created = await showFamilyPinSheet(
      context,
      mode: FamilyPinMode.create,
    );
    if (!created || !context.mounted) return;
  }
  await ref.read(familySurfaceProvider.notifier).setSurface(FamilySurface.child);
  if (context.mounted) context.go('/student');
}

Future<void> requestParentMode(WidgetRef ref, BuildContext context) async {
  final repo = ref.read(familySessionRepositoryProvider);
  Future<void> markReturnFromChild() => ref
      .read(sharedPreferencesProvider)
      .setBool(ParentHomeScreen.pendingAutoFeedbackAfterChildKey, true);

  if (!repo.hasPin) {
    await ref.read(familySurfaceProvider.notifier).setSurface(FamilySurface.parent);
    await markReturnFromChild();
    if (context.mounted) context.go('/parent');
    return;
  }
  final unlocked = await showFamilyPinSheet(
    context,
    mode: FamilyPinMode.unlock,
  );
  if (!unlocked || !context.mounted) return;
  await ref.read(familySurfaceProvider.notifier).setSurface(FamilySurface.parent);
  await markReturnFromChild();
  if (context.mounted) context.go('/parent');
}
