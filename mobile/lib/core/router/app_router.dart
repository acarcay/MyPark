import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../features/auth/presentation/auth_controller.dart';
import '../../features/auth/presentation/login_screen.dart';
import '../../features/auth/presentation/register_screen.dart';
import '../../features/avatar_jersey/presentation/avatar_editor_screen.dart';
import '../../features/avatar_jersey/presentation/avatar_jersey_screen.dart';
import '../../features/avatar_jersey/presentation/team_and_jersey_designer_screen.dart';
import '../../features/matches/presentation/matches_screen.dart';
import '../../features/teams/presentation/teams_screen.dart';
import 'app_shell.dart';

final appRouterProvider = Provider<GoRouter>((ref) {
  final authState = ref.watch(authControllerProvider);

  return GoRouter(
    initialLocation: '/login',
    redirect: (BuildContext context, GoRouterState state) {
      if (!authState.isInitialized) {
        return null;
      }

      final isAuthRoute =
          state.matchedLocation == '/login' || state.matchedLocation == '/register';

      if (!authState.isAuthenticated && !isAuthRoute) {
        return '/login';
      }

      if (authState.isAuthenticated && isAuthRoute) {
        return '/home';
      }

      return null;
    },
    routes: [
      GoRoute(
        path: '/login',
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: '/register',
        builder: (context, state) => const RegisterScreen(),
      ),
      GoRoute(
        path: '/home',
        builder: (context, state) => const AppShell(),
      ),
      GoRoute(
        path: '/teams',
        builder: (context, state) => const TeamsScreen(),
      ),
      GoRoute(
        path: '/matches',
        builder: (context, state) => const MatchesScreen(),
      ),
      GoRoute(
        path: '/avatar-jersey',
        builder: (context, state) => const AvatarJerseyScreen(),
      ),
      GoRoute(
        path: '/avatar-editor',
        builder: (context, state) => const AvatarEditorScreen(),
      ),
      GoRoute(
        path: '/team-designer',
        builder: (context, state) => const TeamAndJerseyDesignerScreen(),
      ),
    ],
  );
});
