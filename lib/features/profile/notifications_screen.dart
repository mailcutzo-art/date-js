import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/providers/settings_providers.dart';
import '../../design_system/design_system.dart';
import '../../shared/widgets/settings_tile.dart';
import '../../shared/brand/melt_drips.dart';

/// Which events send a push notification.
class NotificationsScreen extends ConsumerWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(settingsProvider);
    final settings = ref.read(settingsProvider.notifier);
    return Scaffold(
      backgroundColor: context.colors.background,
      body: SafeArea(
        child: Column(
          children: [
            MeltedHeader(
              seed: 7,
              child: SubpageHeader(
                title: 'Notifications',
                onBack: context.pop,
                divider: false,
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
                children: [
                  SettingsSection(
                    title: 'Push notifications',
                    children: [
                      SettingsTile(
                        icon: MeltIcons.heart,
                        title: 'New matches',
                        trailing: MeltSwitch(
                          value: s.pushMatches,
                          semanticLabel: 'New matches',
                          onChanged: (v) => settings.update(
                            (c) => c.copyWith(pushMatches: v),
                          ),
                        ),
                      ),
                      SettingsTile(
                        icon: MeltIcons.chat,
                        title: 'Messages',
                        trailing: MeltSwitch(
                          value: s.pushMessages,
                          semanticLabel: 'Messages',
                          onChanged: (v) => settings.update(
                            (c) => c.copyWith(pushMessages: v),
                          ),
                        ),
                      ),
                      SettingsTile(
                        icon: MeltIcons.flame,
                        title: 'Likes',
                        trailing: MeltSwitch(
                          value: s.pushLikes,
                          semanticLabel: 'Likes',
                          onChanged: (v) =>
                              settings.update((c) => c.copyWith(pushLikes: v)),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
