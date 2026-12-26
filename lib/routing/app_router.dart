import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:offcloud_client/core/theme/offcloud_colors.dart';
import 'package:offcloud_client/core/widgets/app_shell_header.dart';
import 'package:offcloud_client/core/widgets/offcloud_bottom_nav.dart';
import 'package:offcloud_client/features/account/screens/account_sites_screen.dart';
import 'package:offcloud_client/features/add_download/screens/add_download_screen.dart';
import 'package:offcloud_client/features/auth/providers/auth_provider.dart';
import 'package:offcloud_client/features/auth/screens/sign_in_screen.dart';
import 'package:offcloud_client/features/cache/screens/cache_lookup_screen.dart';
import 'package:offcloud_client/features/transfers/screens/cloud_transfers_screen.dart';
import 'package:offcloud_client/features/transfers/screens/transfer_explorer_screen.dart';

class _RouterRefreshNotifier extends ChangeNotifier {
  void refresh() => notifyListeners();
}

final appRouterProvider = Provider<GoRouter>((ref) {
  final refreshNotifier = _RouterRefreshNotifier();
  ref.listen<AuthState>(authProvider, (_, _) {
    refreshNotifier.refresh();
  });
  ref.onDispose(refreshNotifier.dispose);

  return GoRouter(
    initialLocation: '/transfers',
    refreshListenable: refreshNotifier,
    redirect: (context, state) {
      final auth = ref.read(authProvider);
      final loc = state.matchedLocation;

      if (auth.status == AuthStatus.initializing) {
        return loc == '/splash' ? null : '/splash';
      }
      if (!auth.isAuthenticated) {
        return loc == '/auth' ? null : '/auth';
      }
      if (loc == '/auth' || loc == '/splash') {
        return '/transfers';
      }
      return null;
    },
    routes: [
      GoRoute(
        path: '/splash',
        builder: (context, state) => const _SplashScreen(),
      ),
      GoRoute(
        path: '/auth',
        builder: (context, state) => const SignInScreen(),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return _AppShellScaffold(navigationShell: navigationShell);
        },
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/transfers',
                builder: (context, state) => const CloudTransfersScreen(),
                routes: [
                  GoRoute(
                    path: ':requestId',
                    builder: (context, state) {
                      final requestId = state.pathParameters['requestId'] ?? '';
                      return TransferExplorerScreen(requestId: requestId);
                    },
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/add',
                builder: (context, state) => const AddDownloadScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/cache',
                builder: (context, state) => const CacheLookupScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/account',
                builder: (context, state) => const AccountSitesScreen(),
              ),
            ],
          ),
        ],
      ),
    ],
  );
});

class _AppShellScaffold extends StatelessWidget {
  const _AppShellScaffold({required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context) {
    final c = OffcloudColors.of(context);
    return Scaffold(
      backgroundColor: c.surface,
      body: navigationShell,
      bottomNavigationBar: OffcloudBottomNav(
        currentIndex: navigationShell.currentIndex,
        onTap: (index) {
          ScaffoldMessenger.of(context).hideCurrentSnackBar();
          navigationShell.goBranch(
            index,
            initialLocation: index == navigationShell.currentIndex,
          );
        },
      ),
    );
  }
}

class _SplashScreen extends StatelessWidget {
  const _SplashScreen();

  @override
  Widget build(BuildContext context) {
    final c = OffcloudColors.of(context);
    return Scaffold(
      backgroundColor: c.surface,
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const OffcloudLogoMark(size: 48, borderRadius: 6),
            const SizedBox(height: 16),
            SizedBox(
              width: 22,
              height: 22,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: c.primary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
