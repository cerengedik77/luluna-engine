import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/app_features.dart';
import '../core/canvas/canvas_engine.dart';
import '../data/models/skill_level.dart';
import '../data/models/user_role.dart';
import '../data/providers.dart';
import '../data/repositories/family_session_repository.dart';
import '../features/account/presentation/account_privacy_screen.dart';
import '../features/account/presentation/profile_screen.dart';
import '../features/analytics/presentation/teacher_reports_screen.dart';
import '../features/assignments/presentation/teacher_assignments_screen.dart';
import '../features/auth/auth_gate_screen.dart';
import '../features/auth/forgot_password_screen.dart';
import '../features/auth/reset_password_screen.dart';
import '../features/categorization/presentation/categorization_hub_screen.dart';
import '../features/cognition/presentation/cognition_hub_screen.dart';
import '../features/coloring/presentation/coloring_hub_screen.dart';
import '../features/coloring/presentation/coloring_screen.dart';
import '../features/concept_engine/presentation/student_concept_activities_screen.dart';
import '../features/concept_engine/presentation/teacher_concept_screen.dart';
import '../features/daily_life/presentation/aac_board_screen.dart';
import '../features/daily_life/presentation/daily_life_hub_screen.dart';
import '../features/daily_life/presentation/scenario_play_screen.dart';
import '../features/education/presentation/activity_session_screen.dart';
import '../features/family/presentation/family_session_providers.dart';
import '../features/info/presentation/known_limitations_screen.dart';
import '../features/language/data/language_categories.dart';
import '../features/language/presentation/language_hub_screen.dart';
import '../features/mathematics/data/math_categories.dart';
import '../features/mathematics/presentation/math_hub_screen.dart';
import '../features/memory/presentation/memory_hub_screen.dart';
import '../features/onboarding/child_profile_screen.dart';
import '../features/consent/pilot_consent.dart';
import '../features/consent/pilot_consent_screen.dart';
import '../features/assignments/presentation/custom_homework_screen.dart';
import '../features/placement/presentation/placement_screen.dart';
import '../features/engine/presentation/engine_module_scope.dart';
import '../features/onboarding/kvkk_consent_screen.dart';
import '../features/onboarding/permissions_intro_screen.dart';
import '../features/onboarding/role_selection_screen.dart';
import '../features/onboarding/welcome_intro_screen.dart';
import '../features/parent/presentation/parent_home_screen.dart';
import '../features/puzzle/presentation/puzzle_hub_screen.dart';
import '../features/social_speech/data/social_dialogue_catalog.dart';
import '../features/social_speech/presentation/social_speech_hub_screen.dart';
import '../features/student/presentation/student_home_screen.dart';
import '../features/student/presentation/student_homework_screen.dart';
import '../features/student/presentation/student_learn_screen.dart';
import '../features/teacher/presentation/teacher_dashboard_screen.dart';
import '../features/teacher/presentation/teacher_routine_editor_screen.dart';
import '../features/teacher/presentation/teacher_student_detail_screen.dart';
import '../features/teacher/presentation/teacher_students_list_screen.dart';
import '../features/tracing/domain/tracing_analyzer.dart';
import '../features/tracing/presentation/tracing_hub_screen.dart';
import '../core/feature_flags.dart';
import 'widgets/paid_feature_screen.dart';

final routerProvider = Provider<GoRouter>((ref) {
  final refresh = ValueNotifier<int>(0);
  ref.listen(appStateProvider, (_, _) => refresh.value++);
  ref.listen(authStateProvider, (_, _) => refresh.value++);
  ref.listen(welcomeGateProvider, (_, _) => refresh.value++);
  ref.listen(familySurfaceProvider, (_, _) => refresh.value++);
  ref.listen(passwordRecoveryProvider, (_, _) => refresh.value++);
  ref.listen(pilotConsentProvider, (_, _) => refresh.value++);
  ref.onDispose(refresh.dispose);

  return GoRouter(
    initialLocation: '/auth',
    refreshListenable: refresh,
    // Auth → KVKK → izinler → (rol auth’ta atanır) → student | parent | teacher
    // /onboarding/role artık serbest seçim değil; boş role → auth.
    redirect: (context, state) {
      final auth = ref.read(authStateProvider);
      final app = ref.read(appStateProvider);
      final loc = state.matchedLocation;

      final onAuth = loc == '/auth';
      final onForgotPassword = loc == '/auth/forgot-password';
      final onResetPassword = loc == '/auth/reset-password';
      final onConsent = loc == '/onboarding/consent';
      final onPilotConsent = loc == '/onboarding/pilot-consent';
      final onRole = loc == '/onboarding/role';
      final onChildProfile = loc == '/onboarding/profile';
      final onPermissions = loc == '/onboarding/permissions';
      final onInfo = loc.startsWith('/info');
      final onUserProfile = loc == '/profile' || loc == '/account';
      final onStudent = loc.startsWith('/student');
      final onParent = loc.startsWith('/parent');
      final onTeacher = loc.startsWith('/teacher');
      final onWelcome = loc == '/welcome';
      final welcomePassed = ref.read(welcomeGateProvider);
      final passwordRecovery = ref.read(passwordRecoveryProvider);
      final uri = state.uri;
      // Mail callback: ?code= / ?error= — welcome/onboarding'e kaçırma.
      final resetCallback = onResetPassword &&
          (uri.queryParameters.containsKey('code') ||
              uri.queryParameters.containsKey('error') ||
              uri.queryParameters.containsKey('error_code') ||
              uri.queryParameters['type'] == 'recovery');

      // Şifre sıfırlama her zaman welcome'dan önce (aksi halde OTP tüketilip
      // kullanıcı onboarding'e düşüyor; ikinci tıklamada link bitmiş oluyor).
      if (passwordRecovery || resetCallback) {
        if (onResetPassword || onInfo) return null;
        return '/auth/reset-password';
      }

      if (!welcomePassed) {
        if (onWelcome || onInfo) return null;
        // Reset/forgot ekranları welcome gerektirmez.
        if (onForgotPassword || onResetPassword) return null;
        return '/welcome';
      }

      if (auth == null) {
        if (onWelcome) return '/auth';
        if (onAuth || onForgotPassword || onResetPassword || onInfo) {
          return null;
        }
        return '/auth';
      }

      if (!auth.isReady) {
        // Oturum açıkken /auth'ta kalma (Google OAuth dönüş döngüsü).
        if (onConsent || onInfo) return null;
        return '/onboarding/consent';
      }

      final permsSeen = ref.read(permissionsServiceProvider).introSeen;
      if (!permsSeen) {
        if (onPermissions || onInfo) return null;
        // Store: rol yoksa parent ata yolu role ekranından geçer.
        if (app.role == null && !AppFeatures.enableTeacher && !onRole) {
          return '/onboarding/role';
        }
        return '/onboarding/permissions';
      }

      if (app.role == null) {
        if (onRole || onInfo) return null;
        return '/onboarding/role';
      }

      if (app.role == UserRole.parent) {
        if (app.profile == null && !onChildProfile && !onRole && !onInfo) {
          return '/onboarding/profile';
        }
        // Pilot: veli güncel rıza metnine karar vermeden devam edilmez.
        if (app.profile != null &&
            pilotConsentPending(ref.read(pilotConsentProvider))) {
          if (onPilotConsent || onInfo) return null;
          return '/onboarding/pilot-consent';
        }
        if (onPilotConsent) return null;
        final childSurface =
            ref.read(familySurfaceProvider) == FamilySurface.child;
        if (childSurface) {
          if (onStudent || onInfo) return null;
          if (onAuth ||
              onForgotPassword ||
              onResetPassword ||
              onConsent ||
              onPermissions ||
              onRole) {
            return '/student';
          }
          // Profil / veli paneli PIN arkasında; çocuk yüzeyinde kapalı.
          return '/student';
        }
        if (onAuth ||
            onForgotPassword ||
            onResetPassword ||
            onConsent ||
            onPermissions ||
            onRole) {
          return '/parent';
        }
        if (onChildProfile || onInfo || onUserProfile) return null;
        if (onParent) return null;
        if (onStudent || onTeacher) return '/parent';
        return '/parent';
      }

      if (app.role == UserRole.student) {
        if (onAuth ||
            onForgotPassword ||
            onResetPassword ||
            onConsent ||
            onPermissions ||
            onRole ||
            onChildProfile) {
          return '/student';
        }
        if (onStudent || onInfo || onUserProfile) return null;
        if (onTeacher || onParent) return '/student';
        return '/student';
      }

      if (app.role == UserRole.teacher || app.role == UserRole.admin) {
        // Store build: öğretmen yüzeyi kapalı — oturumu yenilemek için role → auth.
        if (!AppFeatures.enableTeacher) {
          if (onRole || onAuth || onInfo) return null;
          return '/onboarding/role';
        }
        if (onAuth ||
            onForgotPassword ||
            onResetPassword ||
            onConsent ||
            onPermissions ||
            onRole ||
            onChildProfile) {
          return '/teacher';
        }
        if (onTeacher || onInfo || onUserProfile) return null;
        if (onStudent || onParent) return '/teacher';
        return '/teacher';
      }

      if (!AppFeatures.enableTeacher) {
        if (onTeacher ||
            loc.startsWith('/student/concepts') ||
            loc.startsWith('/student/homework')) {
          if (app.role == UserRole.parent) return '/parent';
          return '/student';
        }
      }

      return '/student';
    },
    routes: [
      GoRoute(
        path: '/welcome',
        builder: (context, state) => const WelcomeIntroScreen(),
      ),
      GoRoute(
        path: '/auth',
        builder: (context, state) => const AuthGateScreen(),
      ),
      GoRoute(
        path: '/auth/forgot-password',
        builder: (context, state) => const ForgotPasswordScreen(),
      ),
      GoRoute(
        path: '/auth/reset-password',
        builder: (context, state) => const ResetPasswordScreen(),
      ),
      GoRoute(
        path: '/profile',
        builder: (context, state) => const ProfileScreen(),
      ),
      GoRoute(
        path: '/account',
        builder: (context, state) => const AccountPrivacyScreen(),
      ),
      GoRoute(
        path: '/info/limitations',
        builder: (context, state) => const KnownLimitationsScreen(),
      ),
      GoRoute(
        path: '/onboarding/consent',
        builder: (context, state) => const KvkkConsentScreen(),
      ),
      GoRoute(
        path: '/onboarding/role',
        builder: (context, state) => const RoleSelectionScreen(),
      ),
      GoRoute(
        path: '/onboarding/profile',
        builder: (context, state) => ChildProfileScreen(
          initialName: state.uri.queryParameters['name'],
        ),
      ),
      GoRoute(
        path: '/onboarding/pilot-consent',
        builder: (context, state) => const PilotConsentScreen(),
      ),
      GoRoute(
        path: '/onboarding/permissions',
        builder: (context, state) => const PermissionsIntroScreen(),
      ),
      GoRoute(
        path: '/parent',
        builder: (context, state) => const ParentHomeScreen(),
      ),
      GoRoute(
        path: '/parent/reports',
        builder: (context, state) =>
            const TeacherReportsScreen(forParent: true),
      ),
      GoRoute(
        path: '/parent/child/:id',
        builder: (context, state) => TeacherStudentDetailScreen(
          studentId: state.pathParameters['id'] ?? '',
          forParent: true,
        ),
      ),
      GoRoute(
        path: '/student',
        builder: (context, state) => const StudentHomeScreen(),
      ),
      GoRoute(
        path: '/student/placement',
        builder: (context, state) => const PlacementScreen(),
      ),
      GoRoute(
        path: '/student/learn',
        builder: (context, state) => const StudentLearnScreen(),
      ),
      GoRoute(
        path: '/student/homework',
        builder: (context, state) => const StudentHomeworkScreen(),
      ),
      GoRoute(
        path: '/student/homework/custom/:id',
        builder: (context, state) => CustomHomeworkScreen(
          assignmentId: state.pathParameters['id'] ?? '',
        ),
      ),
      GoRoute(
        path: '/student/concepts',
        builder: (context, state) => FeatureFlags.paidFeatures
            ? const StudentConceptActivitiesScreen()
            : const PaidFeatureScreen(
                title: 'Kavram Etkinlikleri',
                description: 'Bu bölüm ücretli sürümde açılacak.',
                fallbackLocation: '/student',
              ),
      ),
      GoRoute(
        path: '/student/math',
        builder: (context, state) => const MathHubScreen(),
      ),
      GoRoute(
        path: '/student/math/:category',
        builder: (context, state) {
          final category = state.pathParameters['category'] ?? 'addition';
          return MathDifficultyScreen(categoryId: category);
        },
      ),
      GoRoute(
        path: '/student/math/:category/:tier',
        builder: (context, state) {
          final category = state.pathParameters['category'] ?? 'addition';
          final tierName = state.pathParameters['tier'] ?? 'easy';
          final tier =
              SkillTier.values.asNameMap()[tierName] ?? SkillTier.easy;
          final title =
              MathCategories.byId(category)?.title ?? 'Matematik';
          final count =
              int.tryParse(state.uri.queryParameters['count'] ?? '') ?? 5;
          final assignmentId = state.uri.queryParameters['assignmentId'];
          return ActivitySessionScreen(
            skill: SkillArea.mathematics,
            category: category,
            difficulty: tier,
            title: title,
            exitRoute: '/student/math/$category',
            count: count.clamp(1, 30),
            assignmentId: assignmentId,
          );
        },
      ),
      GoRoute(
        path: '/student/language',
        builder: (context, state) => const LanguageHubScreen(),
      ),
      GoRoute(
        path: '/student/language/:category',
        builder: (context, state) {
          final category = state.pathParameters['category'] ?? 'antonyms';
          return LanguageDifficultyScreen(categoryId: category);
        },
      ),
      GoRoute(
        path: '/student/language/:category/:tier',
        builder: (context, state) {
          final category = state.pathParameters['category'] ?? 'antonyms';
          final title =
              LanguageCategories.byId(category)?.title ?? 'Türkçe';
          final assignmentId = state.uri.queryParameters['assignmentId'];
          // 5N1K: seviye yok — tüm benzersiz sorular.
          if (LanguageCategories.isFlatSession(category)) {
            final count = int.tryParse(state.uri.queryParameters['count'] ?? '') ??
                LanguageCategories.flatQuestionCount(category);
            return ActivitySessionScreen(
              skill: SkillArea.language,
              category: category,
              difficulty: SkillTier.easy,
              title: title,
              exitRoute: '/student/language',
              count: count.clamp(1, 30),
              assignmentId: assignmentId,
            );
          }
          final tierName = state.pathParameters['tier'] ?? 'easy';
          final tier =
              SkillTier.values.asNameMap()[tierName] ?? SkillTier.easy;
          final count =
              int.tryParse(state.uri.queryParameters['count'] ?? '') ?? 5;
          return ActivitySessionScreen(
            skill: SkillArea.language,
            category: category,
            difficulty: tier,
            title: title,
            exitRoute: '/student/language/$category',
            count: count.clamp(1, 30),
            assignmentId: assignmentId,
          );
        },
      ),
      GoRoute(
        path: '/student/daily-life',
        builder: (context, state) => const DailyLifeHubScreen(),
      ),
      GoRoute(
        path: '/student/daily-life/aac',
        builder: (context, state) => const EngineModuleScope(
          skill: SkillArea.communication,
          category: 'aac',
          child: AacBoardScreen(),
        ),
      ),
      GoRoute(
        path: '/student/daily-life/:id',
        builder: (context, state) {
          final id = state.pathParameters['id'] ?? 'restaurant';
          return EngineModuleScope(
            skill: SkillArea.dailyLife,
            category: 'scenario',
            child: ScenarioPlayScreen(scenarioId: id),
          );
        },
      ),
      GoRoute(
        path: '/student/puzzle',
        builder: (context, state) => const PuzzleHubScreen(),
      ),
      GoRoute(
        path: '/student/puzzle/:pieces',
        builder: (context, state) {
          final n = int.tryParse(state.pathParameters['pieces'] ?? '') ?? 4;
          final pieces = n == 6 ? 6 : 4;
          return EngineModuleScope(
            skill: SkillArea.puzzle,
            category: 'puzzle',
            child: PuzzlePlayScreen(pieceCount: pieces),
          );
        },
      ),
      GoRoute(
        path: '/student/tracing',
        builder: (context, state) => const TracingHubScreen(),
      ),
      GoRoute(
        path: '/student/tracing/:kind',
        builder: (context, state) {
          final name = state.pathParameters['kind'] ?? 'letter';
          final kind = TracingActivityKind.fromRoute(name);
          return EngineModuleScope(
            skill: SkillArea.tracing,
            category: 'tracing',
            child: TracingPlayScreen(kind: kind),
          );
        },
      ),
      GoRoute(
        path: '/student/coloring',
        builder: (context, state) => const ColoringHubScreen(),
      ),
      GoRoute(
        path: '/student/coloring/:figure',
        builder: (context, state) {
          final id = state.pathParameters['figure'] ?? 'daire';
          return EngineModuleScope(
            skill: SkillArea.coloring,
            category: 'coloring',
            child: ColoringScreen(
              figureIndex: CanvasPalette.indexForId(id),
            ),
          );
        },
      ),
      GoRoute(
        path: '/student/categorize',
        builder: (context, state) => const CategorizationHubScreen(),
      ),
      GoRoute(
        path: '/student/categorize/:tier',
        builder: (context, state) {
          final tierName = state.pathParameters['tier'] ?? 'easy';
          final tier =
              SkillTier.values.asNameMap()[tierName] ?? SkillTier.easy;
          return EngineModuleScope(
            skill: SkillArea.visualPerception,
            category: 'categorization',
            child: CategorizationPlayScreen(tier: tier),
          );
        },
      ),
      GoRoute(
        path: '/student/cognition',
        builder: (context, state) => const CognitionHubScreen(),
      ),
      GoRoute(
        path: '/student/cognition/eventOrder',
        builder: (context, state) => const EventOrderHubScreen(),
      ),
      GoRoute(
        path: '/student/cognition/eventOrder/:steps',
        builder: (context, state) {
          final steps =
              int.tryParse(state.pathParameters['steps'] ?? '') ?? 3;
          return EngineModuleScope(
            skill: SkillArea.visualPerception,
            category: 'eventOrder',
            child: CognitionPlayScreen(
              activity: CognitionActivity.eventOrder,
              eventSteps: steps == 4 ? 4 : 3,
            ),
          );
        },
      ),
      GoRoute(
        path: '/student/cognition/:activity',
        builder: (context, state) {
          final name = state.pathParameters['activity'] ?? 'pattern';
          if (name == 'eventOrder') {
            return const EventOrderHubScreen();
          }
          final activity = CognitionActivity.values.asNameMap()[name] ??
              CognitionActivity.pattern;
          return EngineModuleScope(
            skill: SkillArea.visualPerception,
            category: 'cognition',
            child: CognitionPlayScreen(activity: activity),
          );
        },
      ),
      GoRoute(
        path: '/student/memory',
        builder: (context, state) => const MemoryHubScreen(),
      ),
      GoRoute(
        path: '/student/memory/:mode',
        builder: (context, state) {
          final name = state.pathParameters['mode'] ?? 'match';
          final mode =
              MemoryMode.values.asNameMap()[name] ?? MemoryMode.match;
          return EngineModuleScope(
            skill: SkillArea.visualPerception,
            category: 'memory',
            child: MemoryPlayScreen(mode: mode),
          );
        },
      ),
      GoRoute(
        path: '/student/speech',
        builder: (context, state) => const SocialSpeechHubScreen(),
      ),
      GoRoute(
        path: '/student/speech/:module',
        builder: (context, state) {
          final name = state.pathParameters['module'] ?? 'pronunciation';
          final module = SocialSpeechModule.values.asNameMap()[name] ??
              SocialSpeechModule.pronunciation;
          return EngineModuleScope(
            skill: SkillArea.communication,
            category: 'speech',
            child: SocialSpeechPlayScreen(module: module),
          );
        },
      ),
      GoRoute(
        path: '/teacher',
        builder: (context, state) => const TeacherDashboardScreen(),
      ),
      GoRoute(
        path: '/teacher/students',
        builder: (context, state) => const TeacherStudentsListScreen(),
      ),
      GoRoute(
        path: '/teacher/student/:id',
        builder: (context, state) => TeacherStudentDetailScreen(
          studentId: state.pathParameters['id'] ?? '',
        ),
      ),
      GoRoute(
        path: '/teacher/assignments',
        builder: (context, state) => const TeacherAssignmentsScreen(),
      ),
      GoRoute(
        path: '/teacher/concepts',
        builder: (context, state) => FeatureFlags.paidFeatures
            ? const TeacherConceptScreen()
            : const PaidFeatureScreen(
                title: 'Kavram Motoru',
                description: 'Yazdığınız kavramdan yapay zekâyla görsel ve '
                    'etkinlik üretir. Pilot sürümünde kapalıdır; ödevleri '
                    'hazır içerikten ya da kendi sorularınızla atayabilirsiniz.',
                fallbackLocation: '/teacher',
              ),
      ),
      GoRoute(
        path: '/teacher/reports',
        builder: (context, state) => const TeacherReportsScreen(),
      ),
      GoRoute(
        path: '/teacher/routines',
        builder: (context, state) => const TeacherRoutineEditorScreen(),
      ),
    ],
  );
});