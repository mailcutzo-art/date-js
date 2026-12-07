# Screen inventory

Every screen below exists in code and has a light and dark golden screenshot unless marked.
Goldens live in `test/features/goldens/`.

| Screen | Route | File | Reached from | Golden |
|---|---|---|---|---|
| Splash | `/` | `features/auth/splash_screen.dart` | App start | - |
| Welcome | `/welcome` | `features/auth/welcome_screen.dart` | Splash | `welcome_*` |
| Phone sign-in | `/sign-in` | `features/auth/sign_in_screen.dart` | Welcome | `sign_in_*` |
| OTP | `/otp` | `features/auth/otp_screen.dart` | Phone sign-in | - |
| Setup (13 steps) | `/setup` | `features/onboarding/setup_screen.dart` + `steps/` | OTP or Google | `setup_gender_*` (step 3), `setup_desires_*` (step 7) |
| Discover (vertical feed, card + details panel) | `/discover` | `features/discover/discover_screen.dart`, `feed_card.dart` | Tab 1 | `discover_*`, `discover_details_*` |
| Filters (sheet) | - | `features/discover/filters_sheet.dart` | Discover | - |
| Profile detail | `/profile/:id` | `features/discover/profile_detail_screen.dart` | Card name, matches, chat header | `profile_detail_*` |
| Match overlay | - | `shared/widgets/match_overlay.dart` | A mutual like | `match_*` |
| Matches / Likes you | `/matches` | `features/matches/matches_screen.dart` | Tab 2 | `matches_*` |
| Chats | `/chats` | `features/chat/chats_screen.dart` | Tab 3 | `chats_*` |
| Chat | `/chats/:id` | `features/chat/chat_screen.dart` | Chats, matches, match overlay | `chat_*` |
| My profile | `/me` | `features/profile/me_screen.dart` | Tab 4 | `me_*` |
| Edit profile | `/me/edit` | `features/profile/edit_profile_screen.dart` | Profile | - |
| Settings | `/me/settings` | `features/profile/settings_screen.dart` | Profile | - |
| Privacy and safety | `/me/privacy` | `features/profile/privacy_screen.dart` | Profile, settings | - |
| Desires | `/me/privacy/desires` | `features/profile/desires_settings_screen.dart` | Privacy, chat share prompt | `desires_settings_*` |
| Share desires / their desires (sheets) | - | `features/chat/desires_sheets.dart` | Chat menu, shared line | - |
| Notifications | `/me/notifications` | `features/profile/notifications_screen.dart` | Settings | - |
| Premium | `/premium` | `features/premium/premium_screen.dart` | Profile, locks, prompts | `premium_*` |
| Report / block / unmatch (sheets) | - | `features/chat/safety_actions.dart` | Chat, profile detail | - |

Alternative states covered by tests: loading skeletons (matches, chats, discover), empty states
(no matches, no chats, feed exhausted, no desires to share), error with retry (discover, likes), locked content (Likes
you, verified-only, incognito, super-like limit), under-18 age gate, wrong OTP, offline toasts.
