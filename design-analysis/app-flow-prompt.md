# Prompt: Melt app flow, feed and onboarding

Paste everything below the line into the coding agent that will build it. It assumes the agent
works inside this repository.

---

## Role and goal

You are working in the Melt Flutter app (Flutter 3.47 / Dart 3.13, Riverpod 3, go_router). Melt
is an 18+ dating app. Build the complete user journey end to end, in the Melt design system, on
top of what already exists:

1. Sign in
2. Profile setup (onboarding)
3. Discover feed
4. Like
5. Match celebration
6. Chat

Before you write code, read these:

- `design-analysis/melt-design-system.md`: colours, type, shapes, motion and the phase-5 screen
  checklist.
- `design-analysis/navigation-flows.md`: current routes and redirects.
- `api/openapi.yaml` and `api/README.md`: the REST and WebSocket contract.
- `lib/features/onboarding/`: the current seven-step setup (`SetupScreen`, `SetupStepScaffold`,
  `steps/`).
- `lib/features/discover/`: the current feed (`discover_screen.dart`, `feed_card.dart`,
  `profile_detail_screen.dart`, `filters_sheet.dart`).
- `lib/domain/models/` and `lib/domain/repositories/`.

Extend these files. Do not start parallel versions of screens, models or providers that already
exist.

## Ground rules

- **Data sources.** Every screen works on demo data (mocks, the default) and on the API (build
  with `--dart-define=API_BASE_URL=...`). Every new field goes through all of these together:
  1. the domain model
  2. the mock repositories
  3. `lib/data/api/api_json.dart`
  4. `api/openapi.yaml`
  5. `tool/fake_api_server.dart`
- **Styling.**
  - Screens import only `design_system/design_system.dart`.
  - Colours come from `context.colors` roles, never `MeltPalette` or hex values.
  - Text uses `MeltText` / `MeltTypography`.
  - Spacing uses `MeltSpace`; motion uses `MeltMotion`, which honours reduced motion.
- **Colour meaning.** Wine is for likes, matches and connections. Denim is for discovery and
  secondary actions. Royal Purple is the main call to action. Lilac and Cream are highlights only.
- **Shapes.** Buttons use the melted capsule. Like and match use `softBlob`. Discovery and special
  likes use `abstractSpark`. Celebration and premium use `scallopedBloom`. Chips use `organicPill`.
  Text fields, list rows, sheets and chat bubbles stay as plain rounded rectangles.
- **Accessibility.**
  - Touch targets are at least 48 dp.
  - Every icon button has a semantic label.
  - Selection is never shown by colour alone (`MeltChip` already adds a check mark).
  - Text contrast is at least 4.5:1.
  - Screens still work at 1.3× text size.
- **Both themes.** Check every screen in dark and light mode.
- **Async states.** Every network action has a loading state and an error toast
  (`showOfflineToast`), and never loses what the user typed.
- **Verification.** Before you finish, `flutter analyze` must be clean, `dart format` must leave
  nothing to change, and `flutter test` must pass. Update `test/features/journey_test.dart` and
  `test/data/api_flow_test.dart` to cover the new steps.

## 1. App flow

```
Splash ──(saved session?)──► signed in ──► Discover feed
   │                      └─► signed in, profile incomplete ──► Setup (resume at first missing step)
   └─► Welcome ─► Phone ─► OTP (6 digits) ─► new user ─► Setup ─► Discover feed
                                          └─► returning user ─► Discover feed

Discover feed ─► Like ─► (they liked you too) ─► Match celebration ─► Chat
                                              └─► Keep browsing (match lands in Chats)
Main tabs: Discover · Likes you · Chats · Me
```

- The router's stage redirect (`lib/app/router/redirect.dart`) is the only place that decides
  where a session goes. Screens never call `go()` after signing in or out.
- Setup is resumable. Keep the draft in `onboardingProvider` and persist it locally, so killing
  the app halfway brings the user back to the same step.

## 2. Onboarding: collect who they are and what they want

Keep the current pattern: one `SetupScreen`, steps in a non-swipeable `PageView`,
`StepProgressHeader` on top, `SetupStepScaffold` for each step, one primary **Continue** button
fixed at the bottom, and system back stepping back one step. Each step asks one thing, with one
headline (headlineLarge) and one muted helper line.

Steps, in order. Mark optional steps "Optional" in the header and give them a **Skip** button.

| # | Step | Collects | Rules |
|---|---|---|---|
| 1 | Name | First name | 1–30 chars, letters, spaces and hyphens. Shown publicly. |
| 2 | Birthday | Date of birth, shown as "You're 27" | Must be 18 or older, or the user is blocked with a kind message. The age is public; the date is not. It can't be changed later without support. |
| 3 | Gender | Woman, Man, Non-binary, plus "More options" (a searchable list). Optional pronouns. | A toggle: "Show my gender on my profile". |
| 4 | Interested in | Who they want to see: Women, Men, Non-binary people. Multi-select, at least one. | This becomes `Preferences.interestedIn`. |
| 5 | Looking for | Intent, pick one: Long-term partner · Something casual · New friends · Not sure yet · Open to exploring | Shown on the profile as a small badge. |
| 6 | Age and distance | Age range (dual slider, 18–80) and maximum distance (1–150 km) | Prefilled from their own age (±5 years). |
| 7 | Desires (fantasies) | **Optional and private by default.** See below. | Must have its own consent screen first. |
| 8 | Interests | 3–10 chips from a fixed list, grouped (Food, Outdoors, Arts, Nightlife, …) | Used for "You both like…" on cards. |
| 9 | Photos | 2–6 photos. The first is the cover. Drag to reorder. | Keep `photo_source_sheet.dart`. |
| 10 | About | Bio (≤ 300 chars), plus optional job and height | Shows a live character counter. |
| 11 | Location | City from device location, or typed in | Only the city and distance are shown, never coordinates. |
| 12 | Verify | Selfie verification (can be skipped) | Verified gets the badge and unlocks the "Verified only" filter. |
| 13 | Done | Profile preview card and a **Start exploring** button | Saves through `completeOnboarding`. |

### The Desires (fantasies) step

This data is sensitive. Treat it that way in the UI, the model and the API.

- **Consent screen first.** Use Instrument Serif (romantic) for the line "What sparks you?" with
  plain text below it:
  - This is optional.
  - It is hidden from everyone by default.
  - You choose if and when a match can see it.
  - You can delete it at any time.

  It has two buttons: **Add my desires** (primary) and **Skip for now** (ghost).
- **Then the picker.**
  - Curated chips only, no free text, so nothing explicit can be published unreviewed.
  - Group them, for example:
    - Romance: Slow dates, Love letters, Weekend getaways
    - Adventure: Spontaneous trips, Trying new things together
    - Intimacy: a tasteful, non-graphic list
    - Dynamics: tasteful, non-graphic labels
  - Up to 10 chips.
- **Visibility control.** Each group, or the whole set, has a visibility setting with three
  options:
  - Only me (the default)
  - Matches only
  - Matches I choose (shared from inside a chat)
- **Use in matching.** Shared desires count toward a compatibility hint ("3 things in common").
  The hint only appears when both people have shared with each other. One-sided data is never
  revealed.
- **Model and API.**
  - Store desires on a separate `Desires` object, not on `Profile`, so it never travels with
    `/discover` cards.
  - Add an endpoint: `GET/PUT /me/desires`.
  - A match's shared desires come with `GET /conversations/{id}` only when they have granted
    access.
  - Document in `api/openapi.yaml` that a real server must encrypt this data at rest and exclude
    it from analytics.
- **Settings.** Me, then Privacy, then Desires: edit the choices, change the visibility, and a
  **Delete all** button that asks for confirmation (`ConfirmSheet`).

### Model changes

- `Preferences`: add `lookingFor` (enum), and keep `interestedIn`, `minAge`, `maxAge`,
  `maxDistanceKm` and `verifiedOnly`.
- `Profile`: add `pronouns?`, `showGender`, `lookingFor`, `heightCm?`.
- New `Desires`: `Set<String> tags` and `DesireVisibility visibility`.
- The filters sheet edits the same `Preferences` fields: age, distance, interested in, looking
  for and verified only.

## 3. Discover feed (the matching page)

The feed is a **vertical scroll** of full-width profile cards: one card fills most of the
viewport, and the next one peeks in at the bottom. There is no swipe-to-like.

### Card layout (`feed_card.dart`)

- The cover photo fills the card, with an organic `softBlob`-cornered mask at the bottom.
- A gradient scrim at the bottom carries:
  - name and age (headlineMedium);
  - the verified badge;
  - "Looking for" badge;
  - city · distance;
  - up to three interest chips, with shared interests highlighted in Lilac.
- Photo dots at the top show how many photos there are. Tapping the left or right edge of the
  photo moves between photos.

### Actions on every card

- **Like**: a Wine `MeltButton` with the `softBlob` shape and a heart icon, at the bottom right of
  the card. It is always visible while the card is on screen.
  - Tapping it plays a short heart burst (`MeltMotion.celebration`; nothing under reduced motion)
    and a `MeltHaptic`.
  - The button turns into a "Liked" state, and the feed scrolls on to the next card on its own.
- **Ignore**: the user simply scrolls past. Scrolling past records nothing and is never shown as
  a rejection. Profiles scrolled past may come back later, ranked lower.
  - Also add a small "Not for me" item in the card's ⋯ menu. It sends a real pass, so that
    profile never returns, and the same menu carries Report and Block.
- **Super like** (optional, premium): a Denim `abstractSpark` icon button next to Like, with the
  daily limit shown in a `UsageMeter`.

### Swipe for details

- The card is a two-page horizontal `PageView`: page 1 is the photo card, page 2 is the details
  panel. The user swipes the card sideways (the details slide in from the right) to explore.
- A small "More ›" hint shows on the first two cards and then disappears for good (stored in
  `shared_preferences`).
- Vertical scrolling must keep working: the horizontal gesture only wins after a clear
  horizontal drag.
- The details panel is a `MeltCard` on `surfaceElevated` and scrolls on its own. It shows:
  - full bio;
  - Basics (height, job, pronouns if shown, Looking for);
  - all interests;
  - more photos;
  - "You both like…";
  - Like and ⋯ at the bottom.
- Swiping back, or tapping the back pebble, returns to the photo.
- Tapping the name still opens `ProfileDetailScreen` with a hero transition, for a full-screen
  view.

### Feed states

- Loading: skeleton cards.
- Empty: "You've seen everyone nearby", with buttons **Widen filters** and **Check back later**.
- Offline: `OfflineBanner`.
- A failed like puts the card back and shows a toast (this already works through
  `DiscoverNotice.swipeFailed`).

## 4. Match celebration

When a like returns a match, open a full-screen overlay on Deep Purple:

- the two avatars meeting inside a `scallopedBloom` shape;
- confetti;
- the line "It's a match" in the romantic serif style;
- **Send a message**: the primary button. It goes to `AppRoutes.chat(conversation.id)`, with the
  composer focused.
- **Keep exploring**: a ghost button that closes the overlay.
- Three suggested openers, as chips, built from shared interests. Tapping one fills the composer.

A match that arrives later over the WebSocket (`match.created`) shows a toast with a View action,
not the full overlay.

## 5. Chat

- **Chats tab**:
  - New matches with no messages yet sit in a horizontal avatar row at the top. Conversations
    are listed below.
  - Each conversation row shows the last message, its time, an unread count in a Wine badge,
    and "typing…" when the other person is typing.
- **Chat screen**:
  - The header has the avatar, name, verified badge, and a ⋯ menu with View profile, Share
    desires, Unmatch, Report and Block.
  - Bubbles are plain rounded rectangles: mine in Royal Purple, theirs on `surfaceElevated`.
  - Each of my messages shows its status: sending, sent or read.
  - Day separators split the conversation by date.
  - The composer handles text, photos and voice notes. Unsent text is restored if sending fails.
  - Send the user's own typing status: the `typing` client frame is already in
    `api/README.md`, so wire it, at most one frame every 3 s.
- **Sharing desires from a chat**: the user picks which groups to share. The other person gets a
  system message, "Aria shared some desires with you", and can open them.

## 6. Deliverables

1. The updated models, mocks, API mappers, OpenAPI contract and fake server for all new fields
   and the `/me/desires` endpoint.
2. The 13-step setup with resume, validation, and the consent-first Desires step.
3. The feed with a vertical scroll, a Like button, ignoring by scrolling past, a horizontal swipe
   to details, and a ⋯ menu.
4. The match overlay with openers; the chat with typing sent and desire sharing.
5. Tests:
   - a widget test for each new step;
   - feed gesture tests: vertical scroll, horizontal swipe to details, like;
   - the journey test extended from login through every setup step to like, match, chat and a
     reply;
   - API flow tests for `/me/desires` visibility (a match without access must not receive them).
6. Updates to `design-analysis/navigation-flows.md` and `implementation-status.md`.
7. Analyze clean, format clean, all tests passing, checked in dark and light mode and at 1.3×
   text size.
