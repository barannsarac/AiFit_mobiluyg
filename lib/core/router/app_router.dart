import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/ai_coach/presentation/ai_coach_screen.dart';
import '../../features/auth/presentation/login_screen.dart';
import '../../features/auth/presentation/register_screen.dart';
import '../../features/home/presentation/home_screen.dart';
import '../../features/nutrition/presentation/nutrition_screen.dart';
import '../../features/onboarding/presentation/onboarding_screen.dart';
import '../../features/profile/presentation/app_settings_screen.dart';
import '../../features/profile/presentation/goals_screen.dart';
import '../../features/profile/presentation/help_screen.dart';
import '../../features/profile/presentation/notification_settings_screen.dart';
import '../../features/profile/presentation/personal_info_screen.dart';
import '../../features/profile/presentation/profile_screen.dart';
import '../../features/progress/presentation/progress_screen.dart';
import '../../features/splash/presentation/splash_screen.dart';
import '../../features/workouts/presentation/exercise_picker_screen.dart';
import '../../features/workouts/presentation/program_detail_screen.dart';
import '../../features/workouts/presentation/program_editor_screen.dart';
import '../../features/workouts/presentation/workout_session_screen.dart';
import '../../features/workouts/presentation/workout_summary_screen.dart';
import '../../features/workouts/presentation/workouts_screen.dart';
import '../supabase/supabase_config.dart';
import 'app_routes.dart';
import 'app_shell.dart';

final _rootNavigatorKey = GlobalKey<NavigatorState>(debugLabel: 'root');

/// Supabase oturum olaylarında router'ı yeniden değerlendirir.
class _AuthRefreshNotifier extends ChangeNotifier {
  _AuthRefreshNotifier() {
    if (SupabaseConfig.isInitialized) {
      _sub = SupabaseConfig.client.auth.onAuthStateChange.listen((_) {
        notifyListeners();
      });
    }
  }

  StreamSubscription<Object?>? _sub;

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }
}

bool get _isSignedIn =>
    SupabaseConfig.isInitialized &&
    SupabaseConfig.client.auth.currentSession != null;

final appRouterProvider = Provider<GoRouter>((ref) {
  final refresh = _AuthRefreshNotifier();

  final router = GoRouter(
    navigatorKey: _rootNavigatorKey,
    initialLocation: AppRoutes.splash,
    refreshListenable: refresh,
    redirect: (context, state) {
      final location = state.matchedLocation;
      final signedIn = _isSignedIn;

      // Oturum yoksa korumalı sayfalardan Giriş'e.
      if (!signedIn && !AppRoutes.public.contains(location)) {
        return AppRoutes.login;
      }
      // Giriş/kayıt yapıldıysa profil durumuna göre karar veren gate'e.
      if (signedIn && AppRoutes.authOnly.contains(location)) {
        return AppRoutes.gate;
      }
      return null;
    },
    routes: [
      GoRoute(
        path: AppRoutes.splash,
        builder: (context, state) => const SplashScreen(),
      ),
      GoRoute(
        path: AppRoutes.gate,
        pageBuilder: (context, state) => const NoTransitionPage(
          child: SplashScreen(minimumDuration: Duration(milliseconds: 300)),
        ),
      ),
      GoRoute(
        path: AppRoutes.login,
        pageBuilder: (context, state) =>
            const NoTransitionPage(child: LoginScreen()),
      ),
      GoRoute(
        path: AppRoutes.register,
        pageBuilder: (context, state) =>
            const NoTransitionPage(child: RegisterScreen()),
      ),
      GoRoute(
        path: AppRoutes.onboarding,
        builder: (context, state) => const OnboardingScreen(),
      ),
      GoRoute(
        path: AppRoutes.aiCoach,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const AiCoachScreen(),
      ),
      GoRoute(
        path: AppRoutes.programEditorPath,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) =>
            ProgramEditorScreen(programId: state.uri.queryParameters['id']),
      ),
      GoRoute(
        path: AppRoutes.exercisePicker,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => ExercisePickerScreen(
          excludedIds: (state.extra as Set<String>?) ?? const {},
        ),
      ),
      GoRoute(
        path: '/session/:id',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) =>
            WorkoutSessionScreen(workoutLogId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/workout-summary/:id',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) =>
            WorkoutSummaryScreen(workoutLogId: state.pathParameters['id']!),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) => AppShell(
          navigationShell: navigationShell,
          location: state.uri.path,
        ),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.home,
                builder: (context, state) => const HomeScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.workouts,
                builder: (context, state) => const WorkoutsScreen(),
                routes: [
                  GoRoute(
                    path: 'program/:id',
                    builder: (context, state) => ProgramDetailScreen(
                      programId: state.pathParameters['id']!,
                    ),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.nutrition,
                builder: (context, state) => const NutritionScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.progress,
                builder: (context, state) => const ProgressScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.profile,
                builder: (context, state) => const ProfileScreen(),
                routes: [
                  GoRoute(
                    path: 'personal',
                    builder: (context, state) => const PersonalInfoScreen(),
                  ),
                  GoRoute(
                    path: 'goals',
                    builder: (context, state) => const GoalsScreen(),
                  ),
                  GoRoute(
                    path: 'notifications',
                    builder: (context, state) =>
                        const NotificationSettingsScreen(),
                  ),
                  GoRoute(
                    path: 'settings',
                    builder: (context, state) => const AppSettingsScreen(),
                  ),
                  GoRoute(
                    path: 'help',
                    builder: (context, state) => const HelpScreen(),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    ],
  );

  ref.onDispose(() {
    router.dispose();
    refresh.dispose();
  });
  return router;
});
