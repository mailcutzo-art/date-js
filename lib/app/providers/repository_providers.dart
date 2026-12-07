import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/config/env_config.dart';
import '../../data/api/api_client.dart';
import '../../data/api/api_repositories.dart';
import '../../data/api/token_store.dart';
import '../../data/mock/mock_repositories.dart';
import '../../domain/repositories/auth_repository.dart';
import '../../domain/repositories/chat_repository.dart';
import '../../domain/repositories/desires_repository.dart';
import '../../domain/repositories/discovery_repository.dart';
import '../../domain/repositories/profile_repository.dart';
import 'clock_provider.dart';

/// `--dart-define=API_BASE_URL=http://host:8080/v1` switches every repository to the Melt API
/// (`api/openapi.yaml`); without it the app runs on in-memory demo data.
bool get useApi => EnvConfig.current.apiBaseUrl.isNotEmpty;

final apiClientProvider = Provider<ApiClient>(
  (ref) => ApiClient(
    baseUrl: Uri.parse(EnvConfig.current.apiBaseUrl),
    tokens: SecureTokenStore(),
  ),
);

final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => useApi
      ? ApiAuthRepository(ref.watch(apiClientProvider))
      : MockAuthRepository(),
);

final profileRepositoryProvider = Provider<ProfileRepository>(
  (ref) => useApi
      ? ApiProfileRepository(ref.watch(apiClientProvider))
      : MockProfileRepository(),
);

final discoveryRepositoryProvider = Provider<DiscoveryRepository>(
  (ref) => useApi
      ? ApiDiscoveryRepository(ref.watch(apiClientProvider))
      : MockDiscoveryRepository(),
);

final chatRepositoryProvider = Provider<ChatRepository>(
  (ref) => useApi
      ? ApiChatRepository(ref.watch(apiClientProvider))
      : MockChatRepository(clock: ref.watch(clockProvider)),
);

final desiresRepositoryProvider = Provider<DesiresRepository>((ref) {
  if (useApi) return ApiDesiresRepository(ref.watch(apiClientProvider));
  final chat = ref.watch(chatRepositoryProvider);
  return MockDesiresRepository(
    emit: chat is MockChatRepository ? chat.emit : null,
    clock: ref.watch(clockProvider),
  );
});
