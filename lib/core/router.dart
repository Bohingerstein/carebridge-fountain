import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../data/repositories.dart';
import '../features/add_info/add_info_screen.dart';
import '../features/auth/login_screen.dart';
import '../features/handoff/handoff_screen.dart';
import '../features/task/task_detail_screen.dart';
import '../features/auth/start_screen.dart';
import '../features/calendar/calendar_screen.dart';
import '../features/caregiver/simple_mode_screen.dart';
import '../features/circle/circle_screen.dart';
import '../features/circle/no_circle_screen.dart';
import '../features/medications/medications_screen.dart';
import '../features/panel/panel_screen.dart';
import '../features/shell/home_shell.dart';

abstract final class Routes {
  static const login = '/login';
  static const start = '/start';
  static const noCircle = '/no-circle';
  static const simpleMode = '/bakici';
  static const panel = '/panel';
  static const calendar = '/takvim';
  static const medications = '/ilaclar';
  static const circle = '/aile';
  static const addInfo = '/bilgi-ekle';
  static const addInfoVoice = '/bilgi-ekle?sesli=1';
  static String task(String id) => '/gorev/$id';
  static String handoff(String id) => '/devir/$id';
}

/// Rebuilds router redirects when the Supabase session changes.
class _AuthRefresh extends ChangeNotifier {
  _AuthRefresh(Stream<Object?> stream) {
    _sub = stream.listen((_) => notifyListeners());
  }

  late final StreamSubscription<Object?> _sub;

  @override
  void dispose() {
    _sub.cancel();
    super.dispose();
  }
}

final routerProvider = Provider<GoRouter>((ref) {
  final auth = ref.watch(authRepositoryProvider);
  final refresh = _AuthRefresh(auth.changes);
  ref.onDispose(refresh.dispose);

  return GoRouter(
    initialLocation: Routes.start,
    refreshListenable: refresh,
    redirect: (context, state) {
      final signedIn = auth.session != null;
      final atLogin = state.matchedLocation == Routes.login;
      if (!signedIn) return atLogin ? null : Routes.login;
      if (atLogin) return Routes.start;
      return null;
    },
    routes: [
      GoRoute(path: Routes.login, builder: (_, _) => const LoginScreen()),
      GoRoute(path: Routes.start, builder: (_, _) => const StartScreen()),
      GoRoute(path: Routes.noCircle, builder: (_, _) => const NoCircleScreen()),
      GoRoute(path: Routes.simpleMode, builder: (_, _) => const SimpleModeScreen()),
      GoRoute(
        path: Routes.addInfo,
        builder: (_, state) => AddInfoScreen(startVoice: state.uri.queryParameters['sesli'] == '1'),
      ),
      GoRoute(path: '/devir/:id', builder: (_, state) => HandoffScreen(handoffId: state.pathParameters['id']!)),
      GoRoute(path: '/gorev/:id', builder: (_, state) => TaskDetailScreen(taskId: state.pathParameters['id']!)),
      StatefulShellRoute.indexedStack(
        builder: (_, _, shell) => HomeShell(shell: shell),
        branches: [
          StatefulShellBranch(routes: [
            GoRoute(path: Routes.panel, builder: (_, _) => const PanelScreen()),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(path: Routes.calendar, builder: (_, _) => const CalendarScreen()),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(path: Routes.medications, builder: (_, _) => const MedicationsScreen()),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(path: Routes.circle, builder: (_, _) => const CircleScreen()),
          ]),
        ],
      ),
    ],
  );
});
