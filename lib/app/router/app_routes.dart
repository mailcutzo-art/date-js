/// Route paths, kept in one place so screens never build path strings by hand.
abstract final class AppRoutes {
  // Signed out
  static const String splash = '/';
  static const String welcome = '/welcome';
  static const String signIn = '/sign-in';
  static const String otp = '/otp';

  // Signed in, profile not finished
  static const String setup = '/setup';

  // Main tabs
  static const String discover = '/discover';
  static const String matches = '/matches';
  static const String chats = '/chats';
  static const String me = '/me';

  // Pushed on top of the tabs
  /// A conversation. [focus] opens it with the composer focused (after a match); [draft]
  /// prefills the composer (a suggested opener), unsent.
  static String chat(String id, {bool focus = false, String? draft}) {
    final query = {
      if (focus) 'focus': '1',
      if (draft != null && draft.isNotEmpty) 'draft': draft,
    };
    final path = '/chats/$id';
    return query.isEmpty
        ? path
        : Uri(path: path, queryParameters: query).toString();
  }

  static const String chatPattern = '/chats/:id';
  static String profile(String id) => '/profile/$id';
  static const String profilePattern = '/profile/:id';
  static const String editProfile = '/me/edit';
  static const String settings = '/me/settings';
  static const String privacy = '/me/privacy';
  static const String desires = '/me/privacy/desires';
  static const String notifications = '/me/notifications';
  static const String premium = '/premium';

  // Internal (debug builds or --dart-define=MELT_SHOWCASE=true only)
  static const String designSystem = '/dev/design-system';
}
