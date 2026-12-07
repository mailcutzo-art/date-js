import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app/providers/theme_providers.dart';
import 'app/router/app_router.dart';
import 'app/shell/root_shell.dart';
import 'design_system/design_system.dart';

/// Root widget: theme (the user's saved choice, dark by default), router and the app shell.
class DateJsApp extends ConsumerWidget {
  const DateJsApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MaterialApp.router(
      title: 'Melt',
      debugShowCheckedModeBanner: false,
      theme: MeltThemeData.light,
      darkTheme: MeltThemeData.dark,
      themeMode: ref.watch(themeModeProvider),
      routerConfig: ref.watch(appRouterProvider),
      builder: (context, child) => RootShell(child: child ?? const SizedBox()),
    );
  }
}
