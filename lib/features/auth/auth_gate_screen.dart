import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';

import '../../app/theme.dart';
import '../../app/widgets/education_hub_ui.dart';
import '../../app/widgets/google_sign_in_button.dart';
import '../../app/widgets/luluna_ui.dart';
import '../../core/app_features.dart';
import '../../core/auth_error_mapper.dart';
import '../../core/env.dart';
import '../../core/test_accounts.dart';
import '../../data/models/auth_session.dart';
import '../../data/models/user_role.dart';
import '../../data/providers.dart';
import '../../data/repositories/auth_repository.dart';

/// Sayfa 0 — Giriş/Kayıt. KVKK ve cihaz izinleri burada sorulmaz;
/// ilk giriş sonrası ayrı ekranlarda alınır.
class AuthGateScreen extends ConsumerStatefulWidget {
  const AuthGateScreen({super.key});

  @override
  ConsumerState<AuthGateScreen> createState() => _AuthGateScreenState();
}

class _AuthGateScreenState extends ConsumerState<AuthGateScreen> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _name = TextEditingController();

  var _tabIndex = 0;
  var _busy = false;
  String? _error;
  var _obscure = true;
  var _rememberMe = true;

  @override
  void initState() {
    super.initState();
    final prefs = ref.read(sharedPreferencesProvider);
    _rememberMe = RememberMePrefs.isEnabled(prefs);
    // Yalnızca gerçek kullanıcı e-postası; demo / inceleme asla doldurulmaz.
    final remembered = RememberMePrefs.email(prefs)?.trim().toLowerCase();
    if (remembered != null &&
        remembered.isNotEmpty &&
        !LegacyAuthEmails.emailsToPurge.contains(remembered)) {
      _email.text = remembered;
    }

    // Store: giriş türü seçimi yok — doğrudan veli yolu (build sonrası).
    // Google OAuth dönüşünde oturum zaten açık olabilir → devam et.
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      if (!AppFeatures.enableTeacher && ref.read(loginPathProvider) == null) {
        ref.read(loginPathProvider.notifier).setPath(LoginPath.family);
      }
      final flash = ref.read(authFlashMessageProvider.notifier).take();
      if (flash != null && flash.isNotEmpty) {
        showLulunaSnack(
          context,
          message: flash,
          icon: Icons.lock_open_rounded,
        );
      }
      await _resumeIfAlreadySignedIn();
    });
  }

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    _name.dispose();
    super.dispose();
  }

  Future<void> _run(
    Future<void> Function() action, {
    required bool isRegister,
  }) async {
    var path = ref.read(loginPathProvider);
    if (path == null && !AppFeatures.enableTeacher) {
      ref.read(loginPathProvider.notifier).setPath(LoginPath.family);
      path = LoginPath.family;
    }
    if (path == null && !isRegister) {
      setState(() => _error = 'Önce giriş yolunu seçin.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await action();
      if (!mounted) return;
      final auth = ref.read(authStateProvider);
      if (auth != null) {
        // Kayıt veya giriş — oturum varsa KVKK / panele devam.
        await _continueAfterSignIn(auth);
        return;
      }
      if (isRegister) {
        // E-posta onayı zorunlu projelerde oturum gelmez.
        setState(() => _tabIndex = 0);
        showLulunaSnack(
          context,
          message:
              'Kayıt alındı. E-postadaki doğrulama linkinden sonra giriş yapın.',
          icon: Icons.mark_email_read_outlined,
        );
        return;
      }
      setState(() => _error = 'Giriş oturumu oluşmadı, tekrar deneyin.');
    } on AuthException catch (e) {
      setState(
        () => _error = AuthErrorMapper.fromAuthMessage(e.message),
      );
    } catch (_) {
      setState(() => _error = AuthErrorMapper.unexpected);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _signIn() => _run(() async {
        await ref.read(authStateProvider.notifier).signInEmail(
              email: _email.text,
              password: _password.text,
              rememberMe: _rememberMe,
            );
      }, isRegister: false);

  Future<void> _register() => _run(() async {
        final path = ref.read(loginPathProvider);
        await ref.read(authStateProvider.notifier).registerEmail(
              email: _email.text,
              password: _password.text,
              displayName: _name.text,
              appRole: path == LoginPath.teacher && AppFeatures.enableTeacher
                  ? UserRole.teacher.name
                  : UserRole.parent.name,
            );
      }, isRegister: true);

  /// Oturum zaten açıksa (Google OAuth dönüşü / Beni Hatırla) forma takılma.
  Future<void> _resumeIfAlreadySignedIn() async {
    // Kısa bekle: Supabase URL'deki OAuth token'ı işlesin.
    for (var i = 0; i < 25; i++) {
      if (!mounted) return;
      if (ref.read(passwordRecoveryProvider) || _uriHintsPasswordRecovery()) {
        if (_uriHintsPasswordRecovery()) {
          ref.read(passwordRecoveryProvider.notifier).activate();
        }
        context.go('/auth/reset-password');
        return;
      }
      final auth = ref.read(authStateProvider);
      if (auth != null) {
        await _continueAfterSignIn(auth);
        return;
      }
      await Future<void>.delayed(const Duration(milliseconds: 200));
    }
  }

  bool _uriHintsPasswordRecovery() {
    final uri = Uri.base;
    if (uri.path.contains('reset-password')) return true;
    if (uri.queryParameters['type'] == 'recovery') return true;
    if (uri.fragment.contains('type=recovery')) return true;
    return false;
  }

  Future<void> _continueAfterSignIn(AuthSession auth) async {
    if (ref.read(passwordRecoveryProvider)) {
      if (mounted) context.go('/auth/reset-password');
      return;
    }
    // Mobil deep link: SIGNED_IN bazen PASSWORD_RECOVERY’den önce gelir.
    if (_uriHintsPasswordRecovery()) {
      for (var i = 0; i < 12; i++) {
        if (!mounted) return;
        if (ref.read(passwordRecoveryProvider)) {
          context.go('/auth/reset-password');
          return;
        }
        await Future<void>.delayed(const Duration(milliseconds: 80));
      }
      // URI recovery ise yine de reset’e kilitle.
      ref.read(passwordRecoveryProvider.notifier).activate();
      if (mounted) context.go('/auth/reset-password');
      return;
    }
    var path = ref.read(loginPathProvider);
    if (path == null && !AppFeatures.enableTeacher) {
      ref.read(loginPathProvider.notifier).setPath(LoginPath.family);
      path = LoginPath.family;
    }
    if (path == null) return;
    final role = resolveRoleForLogin(email: auth.email, path: path);
    if (role == null) {
      await ref.read(authStateProvider.notifier).signOut();
      if (!mounted) return;
      setState(() => _error = 'Bu hesapla giriş yapılamıyor.');
      return;
    }
    try {
      await ref.read(authStateProvider.notifier).ensureKvkkSynced();
      // Kullanıcının seçtiği giriş yolu rolü belirler. Buluttaki profil
      // varsayılan olarak "veli" açılmış olabilir; öğretmen girişinde öğretmen
      // ekranı gelmeli, çocuk profili soruları değil.
      if (ref.read(appStateProvider).role != role) {
        await ref.read(appStateProvider.notifier).selectRole(role);
      }
      if (!mounted) return;
      // Güncel oturum (KVKK buluttan gelmiş olabilir).
      final latest = ref.read(authStateProvider) ?? auth;
      if (!latest.isReady) {
        context.go('/onboarding/consent');
        return;
      }
      if (!ref.read(permissionsServiceProvider).introSeen) {
        context.go('/onboarding/permissions');
        return;
      }
      // Router profil yoksa /onboarding/profile'a, varsa panele yönlendirir.
      final r = ref.read(appStateProvider).role ?? role;
      context.go(switch (r) {
        UserRole.parent => '/parent',
        UserRole.teacher || UserRole.admin => '/teacher',
        _ => '/student',
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _error = AuthErrorMapper.signInFailed);
    }
  }

  Future<void> _google() => _run(() async {
        await ref
            .read(authStateProvider.notifier)
            .signInWithGoogle(rememberMe: _rememberMe);
      }, isRegister: false);

  @override
  Widget build(BuildContext context) {
    final path = ref.watch(loginPathProvider);
    final isRegister = _tabIndex == 1;
    final textTheme = Theme.of(context).textTheme;

    if (path == null) {
      if (!AppFeatures.enableTeacher) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          if (ref.read(loginPathProvider) == null) {
            ref.read(loginPathProvider.notifier).setPath(LoginPath.family);
          }
        });
        return const Scaffold(
          body: Center(child: CircularProgressIndicator()),
        );
      }
      return const _LoginPathChooseScreen();
    }

    final pathTitle = !AppFeatures.enableTeacher
        ? 'Giriş Yap veya Kayıt Ol'
        : path == LoginPath.teacher
            ? 'Öğretmen Girişi'
            : 'Veli Girişi';

    return EducationChromeScaffold(
      title: pathTitle,
      wrapAccessibility: false,
      pinHeader: false,
      headerTopPadding: AppFeatures.enableTeacher ? 8 : 28,
      onBack: AppFeatures.enableTeacher
          ? () {
              ref.read(loginPathProvider.notifier).clear();
              setState(() => _error = null);
            }
          : null,
      body: Padding(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
                  const Center(child: _ChooseBrandLogo()),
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
                  if (AppFeatures.enableTeacher) ...[
                    const SizedBox(height: 16),
                    Text(
                      path == LoginPath.teacher
                          ? 'Yalnızca öğretmen hesapları'
                          : 'Veli ve öğrenci hesapları',
                      textAlign: TextAlign.center,
                      style: textTheme.bodyLarge?.copyWith(
                        color: LulunaColors.secondary,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                  const SizedBox(height: 24),
                  LulunaCard(
                    elevated: true,
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        LulunaSegmentedTabs(
                          labels: const ['Giriş', 'Kayıt'],
                          index: _tabIndex,
                          onChanged: (i) => setState(() {
                            _tabIndex = i;
                            _error = null;
                          }),
                        ),
                        const SizedBox(height: 24),
                        if (isRegister) ...[
                          Text(
                            'Ad Soyad',
                            style: textTheme.labelSmall?.copyWith(
                              color: LulunaColors.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(height: 4),
                          TextField(
                            controller: _name,
                            decoration: const InputDecoration(
                              hintText: 'Adınızı girin',
                              prefixIcon: Icon(Icons.person_outline),
                            ),
                            textCapitalization: TextCapitalization.words,
                          ),
                          const SizedBox(height: 16),
                        ],
                        _AuthFields(
                          email: _email,
                          password: _password,
                          obscure: _obscure,
                          onToggleObscure: () =>
                              setState(() => _obscure = !_obscure),
                        ),
                        if (!isRegister) ...[
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Transform.scale(
                                scale: 0.82,
                                alignment: Alignment.centerLeft,
                                child: Switch(
                                  materialTapTargetSize:
                                      MaterialTapTargetSize.shrinkWrap,
                                  value: _rememberMe,
                                  onChanged: _busy
                                      ? null
                                      : (v) =>
                                          setState(() => _rememberMe = v),
                                ),
                              ),
                              Expanded(
                                child: Text(
                                  'Beni Hatırla',
                                  style: textTheme.labelMedium?.copyWith(
                                    color: LulunaColors.onSurface,
                                  ),
                                ),
                              ),
                              TextButton(
                                onPressed: _busy
                                    ? null
                                    : () => context.push('/auth/forgot-password'),
                                child: Text(
                                  'Şifremi unuttum',
                                  style: textTheme.labelMedium?.copyWith(
                                    color: LulunaColors.primary,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                        if (_error != null) ...[
                          const SizedBox(height: 8),
                          Text(
                            _error!,
                            style: const TextStyle(color: LulunaColors.error),
                          ),
                        ],
                        const SizedBox(height: 20),
                        LulunaPrimaryButton(
                          label: isRegister ? 'Kayıt Ol' : 'Giriş Yap',
                          busy: _busy,
                          onPressed: () {
                            if (isRegister) {
                              _register();
                            } else {
                              _signIn();
                            }
                          },
                        ),
                        if (Env.hasGoogleSignIn) ...[
                          const SizedBox(height: 24),
                          Row(
                            children: [
                              const Expanded(child: Divider(color: Color(0xFFF1F5F9))),
                              Padding(
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 12),
                                child: Text(
                                  'veya',
                                  style: textTheme.labelMedium?.copyWith(
                                    color: LulunaColors.outline,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                              const Expanded(child: Divider(color: Color(0xFFF1F5F9))),
                            ],
                          ),
                          const SizedBox(height: 16),
                          GoogleSignInButton(
                            enabled: !_busy,
                            onPressed: _google,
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

/// Stitch `stitch/choose` — giriş yolu seçimi.
class _LoginPathChooseScreen extends ConsumerWidget {
  const _LoginPathChooseScreen();

  static const _bgTop = Color(0xFFF9FAFC);
  static const _bgBottom = Color(0xFFEEF2FB);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textTheme = Theme.of(context).textTheme;
    return Scaffold(
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [_bgTop, _bgBottom],
          ),
        ),
        child: SafeArea(
          child: CustomScrollView(
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 40, 20, 0),
                sliver: SliverToBoxAdapter(
                  child: Column(
                    children: [
                      const _ChooseBrandLogo(),
                      const SizedBox(height: 24),
                      Text(
                        'LuLuna',
                        textAlign: TextAlign.center,
                        style: textTheme.displaySmall?.copyWith(
                          fontWeight: FontWeight.w700,
                          fontSize: 36,
                          height: 1.1,
                          letterSpacing: -0.8,
                          color: LulunaColors.onSurface,
                        ),
                      ),
                      const SizedBox(height: 10),
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 280),
                        child: Text(
                          'Devam etmek için giriş türünüzü seçin',
                          textAlign: TextAlign.center,
                          style: textTheme.bodyLarge?.copyWith(
                            fontSize: 15,
                            height: 1.35,
                            fontWeight: FontWeight.w400,
                            color: LulunaColors.onSurfaceVariant,
                          ),
                        ),
                      ),
                      const SizedBox(height: 32),
                      _ChooseRoleCard(
                        semanticLabel: 'Veli olarak giriş yap',
                        icon: Icons.people,
                        iconForeground: const Color(0xFF4458AC),
                        iconGradient: const [
                          Color(0xFFE8ECFB),
                          Color(0xFFDBE3FA),
                        ],
                        title: 'Veli Girişi',
                        subtitle: 'İlerleme takibi ve öğrenme ekranı',
                        onTap: () => ref
                            .read(loginPathProvider.notifier)
                            .setPath(LoginPath.family),
                      ),
                      if (AppFeatures.enableTeacher) ...[
                        const SizedBox(height: 16),
                        _ChooseRoleCard(
                          semanticLabel: 'Öğretmen olarak giriş yap',
                          icon: Icons.work,
                          iconForeground: const Color(0xFF26408A),
                          iconGradient: const [
                            Color(0xFFEEF4FF),
                            Color(0xFFD8E2FF),
                          ],
                          title: 'Öğretmen Girişi',
                          subtitle: 'Sınıf ve ödev araçları',
                          onTap: () => ref
                              .read(loginPathProvider.notifier)
                              .setPath(LoginPath.teacher),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              const SliverFillRemaining(
                hasScrollBody: false,
                child: Padding(
                  padding: EdgeInsets.fromLTRB(20, 32, 20, 24),
                  child: Align(
                    alignment: Alignment.bottomCenter,
                    child: _ChooseTrustNote(),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ChooseBrandLogo extends StatelessWidget {
  const _ChooseBrandLogo();

  /// Stitch `choose/code.html` crescent: `M21 12.79A9 9 0 1 1 11.21 3…`
  static const _moonSvg =
      '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24">'
      '<path fill="#FFFFFF" d="M21 12.79A9 9 0 1 1 11.21 3 7 7 0 0 0 21 12.79z"/>'
      '</svg>';

  @override
  Widget build(BuildContext context) {
    return const _HoverGrow(
      child: _ChooseBrandLogoMark(),
    );
  }
}

class _ChooseBrandLogoMark extends StatelessWidget {
  const _ChooseBrandLogoMark();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 96,
      height: 96,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(30),
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF253974), Color(0xFF16234D)],
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x59233876),
            blurRadius: 28,
            offset: Offset(0, 12),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(30),
        child: Stack(
          alignment: Alignment.center,
          children: [
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.bottomLeft,
                  end: Alignment.topRight,
                  colors: [Color(0x1AFFFFFF), Color(0x00FFFFFF)],
                ),
              ),
              child: SizedBox.expand(),
            ),
            SvgPicture.string(
              _ChooseBrandLogo._moonSvg,
              width: 48,
              height: 48,
            ),
          ],
        ),
      ),
    );
  }
}

/// Stitch `hover:scale-105 duration-300` — farede hover, telefonda basılı tutunca.
class _HoverGrow extends StatefulWidget {
  const _HoverGrow({
    required this.child,
  });

  static const double scale = 1.05;
  static const Duration duration = Duration(milliseconds: 300);

  final Widget child;

  @override
  State<_HoverGrow> createState() => _HoverGrowState();
}

class _HoverGrowState extends State<_HoverGrow> {
  var _grown = false;

  void _setGrown(bool value) {
    if (_grown == value) return;
    setState(() => _grown = value);
  }

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => _setGrown(true),
      onExit: (_) => _setGrown(false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => _setGrown(true),
        onTapUp: (_) => _setGrown(false),
        onTapCancel: () => _setGrown(false),
        child: AnimatedScale(
          scale: _grown ? _HoverGrow.scale : 1,
          duration: _HoverGrow.duration,
          curve: const Cubic(0.16, 1, 0.3, 1),
          child: widget.child,
        ),
      ),
    );
  }
}


class _ChooseRoleCard extends StatefulWidget {
  const _ChooseRoleCard({
    required this.semanticLabel,
    required this.icon,
    required this.iconForeground,
    required this.iconGradient,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final String semanticLabel;
  final IconData icon;
  final Color iconForeground;
  final List<Color> iconGradient;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  State<_ChooseRoleCard> createState() => _ChooseRoleCardState();
}

class _ChooseRoleCardState extends State<_ChooseRoleCard> {
  var _hovered = false;
  var _pressed = false;

  bool get _iconGrown => _hovered || _pressed;

  void _setHovered(bool value) {
    if (_hovered == value) return;
    setState(() => _hovered = value);
  }

  void _setPressed(bool value) {
    if (_pressed == value) return;
    setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final accent = widget.iconForeground;
    return Semantics(
      button: true,
      label: widget.semanticLabel,
      child: MouseRegion(
        onEnter: (_) => _setHovered(true),
        onExit: (_) => _setHovered(false),
        child: AnimatedScale(
          scale: _pressed ? 0.982 : 1,
          duration: const Duration(milliseconds: 180),
          curve: const Cubic(0.16, 1, 0.3, 1),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: LulunaRadius.cardLargeBorder,
              border: Border.all(
                color: accent.withValues(alpha: 0.20),
                width: 1.2,
              ),
              boxShadow: LulunaShadows.card,
            ),
            child: Material(
              color: Colors.transparent,
              borderRadius: LulunaRadius.cardLargeBorder,
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: widget.onTap,
                onHighlightChanged: _setPressed,
                borderRadius: LulunaRadius.cardLargeBorder,
                child: Container(
                  constraints: const BoxConstraints(minHeight: 136),
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
                  child: Row(
                    children: [
                      AnimatedScale(
                        scale: _iconGrown ? 1.05 : 1,
                        duration: const Duration(milliseconds: 300),
                        curve: const Cubic(0.16, 1, 0.3, 1),
                        child: Container(
                          width: 64,
                          height: 64,
                          decoration: BoxDecoration(
                            borderRadius: LulunaRadius.buttonBorder,
                            gradient: LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: widget.iconGradient,
                            ),
                            boxShadow: LulunaShadows.subtle,
                          ),
                          child: Icon(
                            widget.icon,
                            size: 32,
                            color: widget.iconForeground,
                          ),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              widget.title,
                              style: textTheme.headlineSmall?.copyWith(
                                fontWeight: FontWeight.w700,
                                fontSize: 19,
                                height: 1.25,
                                color: LulunaColors.onSurface,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              widget.subtitle,
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w500,
                                color: Color(0xFF64748B),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: const Color(0xFFF8FAFC),
                          shape: BoxShape.circle,
                          border: Border.all(color: const Color(0xFFF1F5F9)),
                          boxShadow: LulunaShadows.subtle,
                        ),
                        child: const Icon(
                          Icons.chevron_right_rounded,
                          size: 22,
                          color: Color(0xFF94A3B8),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ChooseTrustNote extends StatelessWidget {
  const _ChooseTrustNote();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.40),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: const Color(0x80E2E8F0)),
      ),
      child: const Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.verified_user_outlined,
            size: 16,
            color: Color(0xFF059669),
          ),
          SizedBox(width: 8),
          Text(
            'Özel eğitim ve bireysel gelişim için tasarlandı',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: Color(0xFF475569),
            ),
          ),
        ],
      ),
    );
  }
}

class _AuthFields extends StatelessWidget {
  const _AuthFields({
    required this.email,
    required this.password,
    required this.obscure,
    required this.onToggleObscure,
  });

  final TextEditingController email;
  final TextEditingController password;
  final bool obscure;
  final VoidCallback onToggleObscure;

  @override
  Widget build(BuildContext context) {
    final labelStyle = Theme.of(context).textTheme.labelSmall?.copyWith(
          color: LulunaColors.onSurfaceVariant,
        );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('E-posta', style: labelStyle),
        const SizedBox(height: 4),
        TextField(
          controller: email,
          keyboardType: TextInputType.emailAddress,
          autofillHints: const [AutofillHints.email],
          decoration: const InputDecoration(
            hintText: 'ornek@mail.com',
            prefixIcon: Icon(Icons.email_outlined),
          ),
        ),
        const SizedBox(height: 16),
        Text('Şifre', style: labelStyle),
        const SizedBox(height: 4),
        TextField(
          controller: password,
          obscureText: obscure,
          autofillHints: const [AutofillHints.password],
          decoration: InputDecoration(
            hintText: '••••••••',
            prefixIcon: const Icon(Icons.lock_outline),
            suffixIcon: IconButton(
              icon: Icon(obscure ? Icons.visibility : Icons.visibility_off),
              onPressed: onToggleObscure,
            ),
          ),
        ),
      ],
    );
  }
}
