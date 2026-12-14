import 'package:flutter/foundation.dart';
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

/// E-posta linki / demo pending sonrası yeni şifre belirleme.
class ResetPasswordScreen extends ConsumerStatefulWidget {
  const ResetPasswordScreen({super.key});

  @override
  ConsumerState<ResetPasswordScreen> createState() =>
      _ResetPasswordScreenState();
}

class _ResetPasswordScreenState extends ConsumerState<ResetPasswordScreen> {
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  var _busy = false;
  var _obscure = true;
  var _preparing = true;
  var _sessionReady = false;
  String? _error;
  String? _linkError;

  @override
  void initState() {
    super.initState();
    _linkError = _readLinkError(Uri.base);
    WidgetsBinding.instance.addPostFrameCallback((_) => _prepare());
  }

  Future<void> _prepare() async {
    if (_linkError != null) {
      ref.read(passwordRecoveryProvider.notifier).clear();
      if (mounted) {
        setState(() {
          _preparing = false;
          _sessionReady = false;
        });
      }
      return;
    }

    // Demo: pending e-posta yeterli.
    if (Env.isDemoMode) {
      try {
        await ref
            .read(authStateProvider.notifier)
            .ensurePasswordRecoverySession();
        if (mounted) {
          setState(() {
            _preparing = false;
            _sessionReady = true;
          });
        }
      } on AuthException catch (e) {
        if (mounted) {
          setState(() {
            _preparing = false;
            _sessionReady = false;
            _linkError = AuthErrorMapper.fromAuthMessage(e.message);
          });
        }
      }
      return;
    }

    try {
      await ref.read(authStateProvider.notifier).ensurePasswordRecoverySession();
      // Query'yi temizle (code tek kullanımlık; yenilemede tekrar denenmesin).
      if (mounted && Uri.base.queryParameters.isNotEmpty) {
        context.go('/auth/reset-password');
      }
      if (mounted) {
        setState(() {
          _preparing = false;
          _sessionReady = true;
        });
      }
    } on AuthException catch (e) {
      if (mounted) {
        setState(() {
          _preparing = false;
          _sessionReady = false;
          _linkError = AuthErrorMapper.fromAuthMessage(e.message);
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _preparing = false;
          _sessionReady = false;
          _linkError = AuthErrorMapper.recoverySessionFailed;
        });
      }
    }
  }

  /// Supabase başarısız redirect: ?error=&error_code=&error_description=
  static String? _readLinkError(Uri uri) {
    final code = uri.queryParameters['error_code'] ??
        uri.queryParameters['error'] ??
        '';
    final desc = uri.queryParameters['error_description']?.replaceAll('+', ' ');
    if (code.isEmpty && (desc == null || desc.isEmpty)) return null;
    if (code.contains('otp_expired') ||
        (desc != null && desc.toLowerCase().contains('expired'))) {
      return 'Sıfırlama bağlantısının süresi dolmuş veya link daha önce '
          'kullanılmış (e-posta güvenlik tarayıcıları bazen linki önceden '
          'açar). Yeni bir sıfırlama isteyin ve maildeki linke bir kez, '
          'hemen tıklayın.';
    }
    if (code.contains('access_denied')) {
      return 'Bağlantı geçersiz veya erişim reddedildi. '
          'Yeni bir sıfırlama linki isteyin.';
    }
    // Ham SDK açıklamasını UI’a yansıtma.
    return 'Sıfırlama bağlantısı geçersiz. Yeni link isteyin.';
  }

  @override
  void dispose() {
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_sessionReady) return;
    final p = _password.text;
    final c = _confirm.text;
    if (p.length < 6) {
      setState(() => _error = 'Şifre en az 6 karakter olmalı.');
      return;
    }
    if (p != c) {
      setState(() => _error = 'Şifreler eşleşmiyor.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref.read(authStateProvider.notifier).updatePassword(p);
      await ref.read(authStateProvider.notifier).signOut();
      if (!mounted) return;
      ref.read(authFlashMessageProvider.notifier).setMessage(
            'Şifreniz güncellendi. Yeni şifrenizle giriş yapabilirsiniz.',
          );
      context.go('/auth');
    } on AuthException catch (e) {
      if (mounted) {
        setState(
          () => _error = AuthErrorMapper.fromAuthMessage(e.message),
        );
      }
    } catch (_) {
      if (mounted) {
        setState(() => _error = AuthErrorMapper.passwordUpdateFailed);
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
    final linkBroken = _linkError != null && !_sessionReady;

    final headline = linkBroken
        ? 'Bağlantı geçersiz'
        : _preparing
            ? 'Oturum hazırlanıyor'
            : 'Yeni şifrenizi belirleyin';
    final subtitle = linkBroken
        ? 'Maildeki link bir kez geçerlidir ve kısa süre sonra dolar.'
        : _preparing
            ? 'E-posta bağlantısı doğrulanıyor…'
            : 'En az 6 karakter. Kaydettikten sonra giriş yaparsınız.';

    return EducationChromeScaffold(
      title: 'Yeni Şifre',
      wrapAccessibility: false,
      pinHeader: false,
      onBack: () async {
        ref.read(passwordRecoveryProvider.notifier).clear();
        await ref.read(authStateProvider.notifier).signOut();
        if (context.mounted) context.go('/auth');
      },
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
                    headline,
                    style: textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: LulunaColors.onSurface,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    subtitle,
                    style: textTheme.bodyMedium?.copyWith(
                      color: LulunaColors.onSurfaceVariant,
                      height: 1.4,
                    ),
                  ),
                  if (_preparing) ...[
                    const SizedBox(height: 28),
                    const Center(child: CircularProgressIndicator()),
                    const SizedBox(height: 8),
                  ] else if (linkBroken) ...[
                    const SizedBox(height: 16),
                    Text(
                      _linkError!,
                      style: textTheme.bodyMedium?.copyWith(
                        color: LulunaColors.error,
                        height: 1.4,
                      ),
                    ),
                    if (kIsWeb) ...[
                      const SizedBox(height: 12),
                      Text(
                        'Web ipucu: Sıfırlamayı istediğiniz tarayıcıda kalın; '
                        'flutter run -d chrome --web-port=5000 ile sabit port kullanın '
                        've Redirect URL’ye http://localhost:5000/auth/reset-password ekleyin.',
                        style: textTheme.bodySmall?.copyWith(
                          color: LulunaColors.onSurfaceVariant,
                          height: 1.35,
                        ),
                      ),
                    ],
                    const SizedBox(height: 20),
                    LulunaPrimaryButton(
                      label: 'Yeni Link İste',
                      onPressed: () => context.go('/auth/forgot-password'),
                    ),
                  ] else ...[
                    const SizedBox(height: 24),
                    Text('Yeni şifre', style: labelStyle),
                    const SizedBox(height: 4),
                    TextField(
                      controller: _password,
                      obscureText: _obscure,
                      autofillHints: const [AutofillHints.newPassword],
                      decoration: InputDecoration(
                        hintText: '••••••••',
                        prefixIcon: const Icon(Icons.lock_outline),
                        suffixIcon: IconButton(
                          icon: Icon(
                            _obscure
                                ? Icons.visibility
                                : Icons.visibility_off,
                          ),
                          onPressed: () =>
                              setState(() => _obscure = !_obscure),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text('Şifre tekrar', style: labelStyle),
                    const SizedBox(height: 4),
                    TextField(
                      controller: _confirm,
                      obscureText: _obscure,
                      autofillHints: const [AutofillHints.newPassword],
                      textInputAction: TextInputAction.done,
                      onSubmitted: (_) => _busy ? null : _submit(),
                      decoration: const InputDecoration(
                        hintText: '••••••••',
                        prefixIcon: Icon(Icons.lock_outline),
                      ),
                    ),
                    if (_error != null) ...[
                      const SizedBox(height: 12),
                      Text(
                        _error!,
                        style: const TextStyle(color: LulunaColors.error),
                      ),
                    ],
                    const SizedBox(height: 20),
                    LulunaPrimaryButton(
                      label: 'Şifreyi Kaydet',
                      busy: _busy,
                      onPressed: (_busy || !_sessionReady) ? null : _submit,
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
