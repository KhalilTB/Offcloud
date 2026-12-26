import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:offcloud_client/core/theme/app_theme.dart';
import 'package:offcloud_client/features/account/providers/theme_provider.dart';
import 'package:offcloud_client/routing/app_router.dart';

class OffcloudApp extends ConsumerWidget {
  const OffcloudApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(appRouterProvider);
    final themeMode = ref.watch(themeModeProvider);

    return MaterialApp.router(
      title: 'Offcloud',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: themeMode,
      routerConfig: router,
    );
  }
}
