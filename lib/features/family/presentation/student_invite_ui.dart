import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme.dart';
import '../../../app/widgets/luluna_ui.dart';
import '../../../core/auth_error_mapper.dart';
import '../../../data/models/student_profile.dart';
import '../../consent/pilot_consent.dart';
import '../../../data/providers.dart';

/// Veli panelinde öğretmenle paylaşılacak davet kodu.
class ParentInviteCodeCard extends ConsumerWidget {
  const ParentInviteCodeCard({
    super.key,
    this.reduce = false,
    this.onClose,
  });

  final bool reduce;
  final VoidCallback? onClose;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final codeAsync = ref.watch(parentInviteCodeProvider);
    final hasChild = ref.watch(
      appStateProvider.select((s) => s.profile?.name.trim().isNotEmpty == true),
    );
    final textTheme = Theme.of(context).textTheme;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: LulunaRadius.cardBorder,
        border: Border.all(
          color: LulunaColors.button.withValues(alpha: 0.20),
          width: 1.2,
        ),
        boxShadow: LulunaShadows.card,
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Öğretmen Davet Kodu',
                    style: textTheme.titleMedium?.copyWith(
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                      color: LulunaColors.onSurface,
                    ),
                  ),
                ),
                if (onClose != null)
                  IconButton(
                    icon: const Icon(Icons.close_rounded, size: 20),
                    visualDensity: VisualDensity.compact,
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
                    color: LulunaColors.onSurfaceVariant,
                    tooltip: 'Kapat',
                    onPressed: onClose,
                  ),
              ],
            ),
            if (!reduce) ...[
              const SizedBox(height: 4),
              Text(
                hasChild
                    ? 'Bu kodu öğretmene verin; sınıfına çocuğunuzu ekler.'
                    : 'Önce çocuk profilini kaydedin; kod burada oluşur.',
                style: textTheme.bodySmall?.copyWith(
                  color: LulunaColors.onSurfaceVariant,
                  height: 1.35,
                ),
              ),
            ],
            const SizedBox(height: 12),
            codeAsync.when(
              loading: () => const LinearProgressIndicator(minHeight: 2),
              error: (e, _) => Text(
                'Kod yüklenemedi. Profili kaydedip tekrar deneyin.',
                style: textTheme.bodySmall?.copyWith(color: LulunaColors.error),
              ),
              data: (code) {
                if (code == null || code.isEmpty) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        hasChild
                            ? 'Öğretmeninize vermek için henüz bir kod üretilmemiş.'
                            : 'Davet kodu oluşturmak için önce çocuk profilini kaydedin.',
                        style: textTheme.bodySmall?.copyWith(
                          color: LulunaColors.onSurfaceVariant,
                        ),
                      ),
                      if (hasChild) ...[
                        const SizedBox(height: 10),
                        ElevatedButton.icon(
                          onPressed: () async {
                            if (!teacherSharingAllowed(
                              ref.read(pilotConsentProvider),
                            )) {
                              showLulunaSnack(
                                context,
                                message: 'Öğretmenle paylaşım için önce '
                                    'Pilot Uygulama Rızası verin.',
                                icon: Icons.info_outline_rounded,
                              );
                              unawaited(
                                context.push('/onboarding/pilot-consent'),
                              );
                              return;
                            }
                            final profile = ref.read(appStateProvider).profile;
                            if (profile != null) {
                              try {
                                await ref
                                    .read(studentInviteRepositoryProvider)
                                    .ensureParentChildInvite(profile);
                                ref.invalidate(parentInviteCodeProvider);
                              } catch (_) {
                                if (context.mounted) {
                                  showLulunaSnack(
                                    context,
                                    message: AuthErrorMapper.inviteCreateFailed,
                                    icon: Icons.error_outline_rounded,
                                    isError: true,
                                  );
                                }
                              }
                            }
                          },
                          icon: const Icon(Icons.vpn_key_rounded, size: 18),
                          label: const Text('Öğretmen Davet Kodu Oluştur'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: LulunaColors.button,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        ),
                      ],
                    ],
                  );
                }
                return Row(
                  children: [
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFD8E2FF),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          code,
                          textAlign: TextAlign.center,
                          style: textTheme.headlineSmall?.copyWith(
                            fontWeight: FontWeight.w800,
                            letterSpacing: 3,
                            color: LulunaColors.button,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton.filled(
                      style: IconButton.styleFrom(
                        backgroundColor: LulunaColors.button,
                        foregroundColor: Colors.white,
                      ),
                      onPressed: () async {
                        await Clipboard.setData(ClipboardData(text: code));
                        if (!context.mounted) return;
                        showLulunaSnack(
                          context,
                          message: 'Kod kopyalandı',
                          icon: Icons.content_copy_rounded,
                        );
                      },
                      icon: const Icon(Icons.copy_rounded),
                      tooltip: 'Kopyala',
                    ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

/// Öğretmen: veli kodunu girip öğrenci bağlar.
Future<void> showTeacherRedeemInviteSheet({
  required BuildContext context,
  required WidgetRef ref,
}) async {
  final student = await showModalBottomSheet<StudentProfile>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => const _TeacherRedeemSheet(),
  );
  // Pencere tamamen kapandıktan sonra listeyi yenile; çağıran ekran
  // bu arada kapanmışsa hiçbir şey yapma.
  if (student == null || !context.mounted) return;
  ref.invalidate(teacherStudentsProvider);
  showLulunaSnack(
    context,
    message: '${student.name} sınıfınıza eklendi',
    icon: Icons.check_circle_rounded,
  );
}

/// Öğretmenin davet koduyla öğrenci bağladığı pencere.
///
/// Yazı kutusunun denetleyicisi pencereyle birlikte yaşar ve pencerenin
/// kapanış animasyonu bittikten sonra serbest bırakılır.
class _TeacherRedeemSheet extends ConsumerStatefulWidget {
  const _TeacherRedeemSheet();

  @override
  ConsumerState<_TeacherRedeemSheet> createState() =>
      _TeacherRedeemSheetState();
}

class _TeacherRedeemSheetState extends ConsumerState<_TeacherRedeemSheet> {
  final _controller = TextEditingController();
  var _busy = false;
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
            padding: EdgeInsets.only(
              bottom: MediaQuery.viewInsetsOf(context).bottom,
            ),
            child: DecoratedBox(
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
              ),
              child: SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Center(
                        child: Container(
                          width: 44,
                          height: 5,
                          decoration: BoxDecoration(
                            color: LulunaColors.outlineVariant
                                .withValues(alpha: 0.7),
                            borderRadius: BorderRadius.circular(999),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'Öğrenci bağla',
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Velinin verdiği 6 haneli kodu girin. '
                        'İstediğiniz kadar öğrenci ekleyebilirsiniz.',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              color: LulunaColors.onSurfaceVariant,
                            ),
                      ),
                      const SizedBox(height: 16),
                      TextField(
                        controller: _controller,
                        textCapitalization: TextCapitalization.characters,
                        decoration: const InputDecoration(
                          labelText: 'Davet kodu',
                          hintText: 'Örn. K7M2PQ',
                        ),
                        enabled: !_busy,
                      ),
                      if (_error != null) ...[
                        const SizedBox(height: 8),
                        Text(
                          _error!,
                          style: const TextStyle(
                            color: LulunaColors.error,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                      const SizedBox(height: 16),
                      FilledButton(
                        onPressed: _busy
                            ? null
                            : () async {
                                setState(() {
                                  _busy = true;
                                  _error = null;
                                });
                                try {
                                  final student = await ref
                                      .read(studentInviteRepositoryProvider)
                                      .redeemAsTeacher(_controller.text);
                                  if (!context.mounted) return;
                                  // Klavyeyi kapat, sonucu çağırana döndür.
                                  FocusScope.of(context).unfocus();
                                  Navigator.pop(context, student);
                                } catch (e) {
                                  if (!mounted) return;
                                  setState(() {
                                    _busy = false;
                                    _error = e is StateError || e is ArgumentError
                                        ? e.toString().replaceFirst(
                                              RegExp(r'^[^:]+:\s*'),
                                              '',
                                            )
                                        : 'Bağlama başarısız. Kodu kontrol edin.';
                                  });
                                }
                              },
                        style: FilledButton.styleFrom(
                          backgroundColor: LulunaColors.button,
                          minimumSize: const Size.fromHeight(48),
                        ),
                        child: _busy
                            ? const SizedBox(
                                width: 22,
                                height: 22,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Text('Bağla'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
  }
}

/// Velinin profil ekranından veya istediği an davet kodunu görüp oluşturabilmesi için bottom sheet.
Future<void> showParentInviteCodeSheet({
  required BuildContext context,
}) async {
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) {
      return Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(ctx).bottom,
        ),
        child: DecoratedBox(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
          ),
          child: SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: 36,
                      height: 4,
                      margin: const EdgeInsets.only(bottom: 16),
                      decoration: BoxDecoration(
                        color: Colors.black26,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const ParentInviteCodeCard(),
                ],
              ),
            ),
          ),
        ),
      );
    },
  );
}
