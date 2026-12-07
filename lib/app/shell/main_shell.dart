import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../shared/widgets/main_nav_bar.dart';
import '../../design_system/design_system.dart';
import '../providers/chat_providers.dart';
import '../router/app_routes.dart';
import 'root_shell.dart';

/// Frame of the four main tabs (Discover, Matches, Chats, Profile) with the bottom bar. Each
/// tab keeps its own navigation stack and scroll position. A match that arrives later over
/// the WebSocket (`match.created`) shows a toast with a View action, not the full overlay.
class MainShell extends ConsumerWidget {
  const MainShell({required this.navigationShell, super.key});

  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.listen(lateMatchProvider, (_, match) {
      if (match == null) return;
      ref.read(lateMatchProvider.notifier).clear();
      ref
          .read(toastControllerProvider)
          .show(
            'New match with ${match.other.name}',
            description: 'They liked you back.',
            variant: ToastVariant.success,
            action: ToastAction(
              label: 'View',
              onPressed: () =>
                  GoRouter.of(context)
                      .push(AppRoutes.chat(match.id, focus: true)),
            ),
          );
    });
    final unread = ref.watch(conversationsProvider.select((s) => s.unread));
    return Scaffold(
      backgroundColor: context.colors.background,
      body: navigationShell,
      bottomNavigationBar: MainNavBar(
        currentIndex: navigationShell.currentIndex,
        onTap: (i) => navigationShell.goBranch(
          i,
          // Tapping the active tab pops it back to its first screen.
          initialLocation: i == navigationShell.currentIndex,
        ),
        items: [
          const NavItem(icon: MeltIcons.discover, label: 'Discover'),
          const NavItem(icon: MeltIcons.cards, label: 'Matches'),
          NavItem(icon: MeltIcons.chats, label: 'Chats', badge: unread),
          const NavItem(icon: MeltIcons.userCircle, label: 'Profile'),
        ],
      ),
    );
  }
}
