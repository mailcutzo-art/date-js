import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/providers/clock_provider.dart';
import '../../app/providers/desires_providers.dart';
import '../../app/providers/session_providers.dart';
import '../../app/router/app_routes.dart';
import '../../app/providers/settings_providers.dart';
import '../../app/shell/refusals.dart';
import '../../app/shell/root_shell.dart';
import '../../data/device/location_service.dart';
import '../../design_system/design_system.dart';
import '../../shared/widgets/settings_tile.dart';
import '../premium/premium_prompt.dart';
import '../../shared/brand/melt_drips.dart';

/// Shares a fresh GPS location, at most once a day.
Future<void> updateLocation(BuildContext context, WidgetRef ref) async {
  final toasts = ref.read(toastControllerProvider);
  final now = ref.read(clockProvider)();
  final current = ref.read(sessionProvider).location;
  if (current != null && !current.canUpdate(now)) {
    toasts.show(
      'You can update your location once a day',
      description: 'Next update ${formatRetry(current.nextUpdateAt, now)}.',
    );
    return;
  }
  try {
    final status = await ref.read(sessionProvider.notifier).shareLocation();
    toasts.show(
      'Location updated',
      description: 'You\'re now in ${status.city}.',
    );
  } on LocationUnavailable catch (e) {
    toasts.show(
      'Location is off',
      description: e.message,
      variant: ToastVariant.destructive,
    );
  } on Object catch (error) {
    if (context.mounted) showOfflineToast(ref, error);
  }
}

/// What others can see, plus safety tips.
class PrivacyScreen extends ConsumerWidget {
  const PrivacyScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(settingsProvider);
    final premium = ref.watch(sessionProvider.select((p) => p.premium));
    final settings = ref.read(settingsProvider.notifier);
    final desires = ref.watch(myDesiresProvider).value;
    final location = ref.watch(sessionProvider.select((p) => p.location));
    final city = ref.watch(sessionProvider.select((p) => p.me?.city ?? ''));
    final now = ref.watch(clockProvider)();
    return Scaffold(
      backgroundColor: context.colors.background,
      body: SafeArea(
        child: Column(
          children: [
            MeltedHeader(
              seed: 5,
              child: SubpageHeader(
                title: 'Privacy and safety',
                onBack: context.pop,
                divider: false,
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
                children: [
                  SettingsSection(
                    title: 'What others see',
                    children: [
                      SettingsTile(
                        icon: MeltIcons.pin,
                        title: 'Show my distance',
                        trailing: MeltSwitch(
                          value: s.showDistance,
                          semanticLabel: 'Show my distance',
                          onChanged: (v) => settings.update(
                            (c) => c.copyWith(showDistance: v),
                          ),
                        ),
                      ),
                      SettingsTile(
                        icon: MeltIcons.cake,
                        title: 'Show my age',
                        trailing: MeltSwitch(
                          value: s.showAge,
                          semanticLabel: 'Show my age',
                          onChanged: (v) =>
                              settings.update((c) => c.copyWith(showAge: v)),
                        ),
                      ),
                      SettingsTile(
                        icon: MeltIcons.checkDouble,
                        title: 'Read receipts',
                        subtitle:
                            'Let matches see when you read their messages',
                        trailing: MeltSwitch(
                          value: s.readReceipts,
                          semanticLabel: 'Read receipts',
                          onChanged: (v) => settings.update(
                            (c) => c.copyWith(readReceipts: v),
                          ),
                        ),
                      ),
                      SettingsTile(
                        icon: MeltIcons.eyeOff,
                        title: 'Incognito mode',
                        subtitle: 'Only people you like can see you',
                        trailing: MeltSwitch(
                          value: premium && s.incognito,
                          semanticLabel: 'Incognito mode',
                          onChanged: (v) {
                            if (!premium) {
                              showPremiumPrompt(
                                context,
                                title: 'Browse privately',
                                body: 'Incognito mode is part of Premium.',
                              );
                              return;
                            }
                            settings.update((c) => c.copyWith(incognito: v));
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: MeltSpace.xl2),
                  SettingsSection(
                    title: 'Location',
                    children: [
                      SettingsTile(
                        icon: MeltIcons.pin,
                        title: city.isEmpty ? 'Share my location' : city,
                        subtitle: location == null
                            ? 'From your phone\'s GPS. Can\'t be typed in.'
                            : location.canUpdate(now)
                            ? 'Tap to update from your phone\'s GPS'
                            : 'Next update ${formatRetry(location.nextUpdateAt, now)}',
                        onTap: () => updateLocation(context, ref),
                      ),
                    ],
                  ),
                  const SizedBox(height: MeltSpace.xl2),
                  SettingsSection(
                    title: 'Sensitive',
                    children: [
                      SettingsTile(
                        icon: MeltIcons.lock,
                        title: 'Desires',
                        subtitle: desires == null || desires.isEmpty
                            ? 'None added. Hidden from everyone.'
                            : '${desires.tags.length} added · ${desires.visibility.label}',
                        onTap: () => context.push(AppRoutes.desires),
                      ),
                    ],
                  ),
                  const SizedBox(height: MeltSpace.xl2),
                  const SectionLabel('Stay safe'),
                  const SizedBox(height: 8),
                  const PastelCard(
                    tone: MeltTone.ice,
                    padding: EdgeInsets.all(18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _Tip('Meet in a public place for the first few dates.'),
                        _Tip('Tell a friend where you are going and who with.'),
                        _Tip('Never send money to someone you have not met.'),
                        _Tip(
                          'Keep chats on Melt. Scammers push you to other apps fast.',
                        ),
                        _Tip(
                          'Photos and videos are view once by default, and screenshots '
                          'are blocked.',
                        ),
                        _Tip(
                          'Report anyone who makes you uncomfortable. It is anonymous.',
                        ),
                      ],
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

class _Tip extends StatelessWidget {
  const _Tip(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.only(top: 3, right: 10),
            child: MeltIcon(MeltIcons.checkCircle, size: 16),
          ),
          Expanded(child: MeltText(text, variant: MeltTextVariant.small)),
        ],
      ),
    );
  }
}
