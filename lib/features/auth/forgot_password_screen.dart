import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/theme.dart';
import '../../app/widgets/education_hub_ui.dart';
import '../../app/widgets/luluna_ui.dart';
import '../../core/auth_error_mapper.dart';
import '../../core/env.dart';
import '../../data/providers.dart';
import '../../data/repositories/auth_repository.dart';

/// E-posta ile şifre sıfırlama isteği.
class ForgotPasswordScreen extends ConsumerStatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  ConsumerState<ForgotPasswordScreen> createState() =>
      _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends ConsumerState<ForgotPasswordScreen> {
  final _email = TextEditingController();
  var _busy = false;
  String? _error;
  var _sent = false;

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref
          .read(authStateProvider.notifier)
          .requestPasswordReset(_email.text);
      if (!mounted) return;
      setState(() => _sent = true);

      // Demo: gerçek mail yok — her zaman aynı yol (hesap var/yok sızıntısı yok).
      if (Env.isDemoMode) {
        ref.read(passwordRecoveryProvider.notifier).activate();
        await Future<void>.delayed(const Duration(milliseconds: 600));
        if (mounted) context.go('/auth/reset-password');
      }
    } on AuthException catch (e) {
      if (mounted) {
        setState(
          () => _error = AuthErrorMapper.fromAuthMessage(e.message),
        );
      }
    } catch (_) {
      if (mounted) {
        setState(() => _error = AuthErrorMapper.resetRequestFailed);
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final labelStyle = textTheme.labelSmall?.copyWith(
      color: LulunaColors.onSurfaceVariant,
    );

    return EducationChromeScaffold(
      title: 'Şifremi Unuttum',
      wrapAccessibility: false,
      pinHeader: false,
      onBack: () => context.go('/auth'),
      body: Padding(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Center(child: LulunaMoonMark()),
            const SizedBox(height: 16),
            Text(
              'LuLuna',
              textAlign: TextAlign.center,
              style: textTheme.displaySmall?.copyWith(
                fontWeight: FontWeight.w700,
                fontSize: 32,
                height: 1.1,
                letterSpacing: -0.6,
                color: LulunaColors.onSurface,
              ),
            ),
            const SizedBox(height: 24),
            LulunaCard(
              elevated: true,
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    _sent ? 'E-posta gönderildi' : 'Şifrenizi yenileyin',
                    style: textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: LulunaColors.onSurface,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _sent
                        ? (Env.isDemoMode
                            ? 'Demo modunda e-posta gönderilmez. Yeni şifre '
                                'ekranına yönlendirilirsiniz.'
                            : 'Bu e-posta kayıtlıysa sıfırlama bağlantısı gönderildi. '
                                'Gelen kutusu ve spam klasörünü kontrol edin.')
                        : 'Kayıtlı e-posta adresinize bir sıfırlama bağlantısı göndeririz. '
                            'Google ile giriyorsanız şifre gerekmez.',
                    style: textTheme.bodyMedium?.copyWith(
                      color: LulunaColors.onSurfaceVariant,
                      height: 1.4,
                    ),
                  ),
                  if (!_sent) ...[
                    const SizedBox(height: 24),
                    Text('E-posta', style: labelStyle),
                    const SizedBox(height: 4),
                    TextField(
                      controller: _email,
                      keyboardType: TextInputType.emailAddress,
                      autofillHints: const [AutofillHints.email],
                      textInputAction: TextInputAction.done,
                      onSubmitted: (_) => _busy ? null : _submit(),
                      decoration: const InputDecoration(
                        hintText: 'ornek@mail.com',
                        prefixIcon: Icon(Icons.email_outlined),
                      ),
                    ),
                  ],
                  if (_error != null) ...[
                    const SizedBox(height: 12),
                    Text(
                      _error!,
                      style: const TextStyle(color: LulunaColors.error),
                    ),
                  ],
                  const SizedBox(height: 20),
                  LulunaPrimaryButton(
                    label: _sent ? 'Girişe Dön' : 'Sıfırlama Linki Gönder',
                    busy: _busy && !_sent,
                    onPressed: _sent
                        ? () => context.go('/auth')
                        : (_busy ? null : _submit),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
