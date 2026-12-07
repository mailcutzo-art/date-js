import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/mock/mock_profiles.dart';
import '../../domain/models/profile.dart';
import 'chat_providers.dart';
import 'discover_providers.dart';
import 'repository_providers.dart';
import 'session_providers.dart';

/// Finds a profile by id among the people already on screen: the user, matches, the deck and
/// likes. The demo build also falls back to its directory.
final profileByIdProvider = Provider.family<Profile?, String>((ref, id) {
  final me = ref.watch(sessionProvider).me;
  if (me != null && me.id == id) return me;
  final known = [
    for (final c in ref.watch(conversationsProvider).items) c.other,
    ...ref.watch(discoverProvider).deck,
    ...?ref.watch(likesYouProvider).value,
    if (!useApi) ...kDemoProfiles,
  ];
  for (final p in known) {
    if (p.id == id) return p;
  }
  return null;
});
