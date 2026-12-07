import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/providers/onboarding_providers.dart';
import '../../app/providers/session_providers.dart';
import '../../app/shell/root_shell.dart';
import '../../app/providers/theme_providers.dart';
import '../../app/router/app_routes.dart';
import '../../app/router/app_router.dart' show kShowcaseEnabled;
import '../../core/config/app_info.dart';
import '../../design_system/design_system.dart';
import '../../shared/widgets/settings_tile.dart';
import '../../shared/brand/melt_drips.dart';

/// Account settings: contact info, notification and privacy entry points, theme, sign out and
/// delete.
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  Future<void> _signOut(BuildContext context, WidgetRef ref) async {
    final ok = await showConfirmSheet(
      context,
      title: 'Sign out?',
      description: 'You can sign back in with your phone number any time.',
      cancelLabel: 'Cancel',
      confirmLabel: 'Sign out',
      destructive: false,
    );
    if (!ok) return;
    ref.read(onboardingProvider.notifier).reset();
    await ref.read(sessionProvider.notifier).signOut();
  }

  Future<void> _delete(BuildContext context, WidgetRef ref) async {
    final ok = await showConfirmSheet(
      context,
      title: 'Delete your account?',
      description:
          'Your profile, matches and messages are removed for good. '
          'This cannot be undone.',
      cancelLabel: 'Keep my account',
      confirmLabel: 'Delete account',
    );
    if (!ok) return;
    ref.read(onboardingProvider.notifier).reset();
    try {
      await ref.read(sessionProvider.notifier).deleteAccount();
    } on Object catch (error) {
      if (context.mounted) showOfflineToast(ref, error);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(sessionProvider);
    return Scaffold(
      backgroundColor: context.colors.background,
      body: SafeArea(
        child: Column(
          children: [
            MeltedHeader(
              seed: 9,
              child: SubpageHeader(
                title: 'Settings',
                onBack: context.pop,
                divider: false,
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
                children: [
                  SettingsSection(
                    title: 'Account',
                    children: [
                      SettingsTile(
                        icon: MeltIcons.mail,
                        title: 'Phone number',
                        subtitle: session.phone.isEmpty
                            ? 'Signed in with Google'
                            : session.phone,
                      ),
                      SettingsTile(
                        icon: MeltIcons.crown,
                        title: 'Premium',
                        subtitle: session.premium
                            ? 'Active (demo)'
                            : 'Not subscribed',
                        onTap: () => context.push(AppRoutes.premium),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  SettingsSection(
                    title: 'Preferences',
                    children: [
                      SettingsTile(
                        icon: MeltIcons.chat,
                        title: 'Notifications',
                        onTap: () => context.push(AppRoutes.notifications),
                      ),
                      SettingsTile(
                        icon: MeltIcons.lock,
                        title: 'Privacy and safety',
                        onTap: () => context.push(AppRoutes.privacy),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  SettingsSection(
                    title: 'Appearance',
                    children: [
                      Padding(
                        padding: const EdgeInsets.all(MeltSpace.md),
                        child: MeltSegmentedTabs<ThemeMode>(
                          options: const [
                            MeltTabOption(value: ThemeMode.dark, label: 'Dark'),
                            MeltTabOption(
                              value: ThemeMode.light,
                              label: 'Light',
                            ),
                            MeltTabOption(
                              value: ThemeMode.system,
                              label: 'System',
                            ),
                          ],
                          selected: ref.watch(themeModeProvider),
                          onChanged: ref.read(themeModeProvider.notifier).set,
                        ),
                      ),
                      if (kShowcaseEnabled)
                        SettingsTile(
                          icon: MeltIcons.spark,
                          title: 'Design system (internal)',
                          onTap: () => context.push(AppRoutes.designSystem),
                        ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  SettingsSection(
                    title: 'Session',
                    children: [
                      SettingsTile(
                        icon: MeltIcons.signOut,
                        title: 'Sign out',
                        onTap: () => _signOut(context, ref),
                      ),
                      SettingsTile(
                        icon: MeltIcons.trash,
                        title: 'Delete account',
                        destructive: true,
                        onTap: () => _delete(context, ref),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  const Center(
                    child: MeltText(
                      '$kAppName demo build',
                      variant: MeltTextVariant.listDescription,
                    ),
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
