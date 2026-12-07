# Navigation flows

Router: `lib/app/router/app_router.dart`. A redirect (`redirect.dart`) keeps each session stage on
its own screens: signed out -> auth screens, onboarding -> `/setup`, signed in -> the tabs.
Tabs are an `indexedStack` (each tab keeps its stack and scroll). Detail screens push over the tabs.

## Sign-in and setup

```mermaid
flowchart LR
  Splash -->|1.5 s, no saved session| Welcome
  Splash -->|saved session, profile done| Discover
  Welcome -->|phone| SignIn[Phone number]
  Welcome -->|Google| Setup
  SignIn -->|10 digits, Send code| OTP
  OTP -->|wrong code| OTP
  OTP -->|123456 in demo| Setup
  OTP -->|returning user| Discover
  Setup --> S1[1 Name] --> S2[2 Birthday 18+] --> S3[3 Gender] --> S4[4 Interested in] --> S5[5 Looking for] --> S6[6 Age + distance]
  S6 --> S7{7 Desires, optional}
  S7 -->|Skip for now| S8
  S7 -->|Add my desires: picker + visibility| S8[8 Interests 3-6]
  S8 --> S9[9 Photos 2-6] --> S10[10 About] --> S11[11 Location] --> S12{12 Verify, optional} --> S13[13 Done]
  S13 -->|Start discovering| Discover
```

Thirteen steps, one question each (`SetupStep` in `onboarding_providers.dart`). The progress bar
counts all 13; optional steps carry an "Optional" tag. Desires opens on a consent card ("This is
optional. It is hidden from everyone by default...") and only shows the picker after "Add my
desires"; visibility defaults to Only me.

Back: each setup step goes back one step (system back included); the first step leaves the screen.
The draft is saved after every step (`SharedPreferences`), so a restart resumes at the first step
that is still missing. Done saves the profile (`PUT /me`) and, when any were picked, the desires
(`PUT /me/desires`).

## Main navigation

```mermaid
flowchart TB
  Discover <--> Matches <--> Chats <--> Profile
  Discover -->|swipe card left, or More| DetailsPanel[Details panel in the card]
  Discover -->|tap name| ProfileDetail
  Matches -->|tile| Chat
  Matches -->|Likes you tile, free| PremiumPrompt --> Premium
  Chats -->|row| Chat
  Chat -->|header or menu| ProfileDetail
  Profile --> EditProfile
  Profile --> Settings --> Notifications
  Profile --> Privacy
  Settings --> Privacy
  Privacy -->|Sensitive: Desires| DesiresSettings
  Profile -->|Go Premium| Premium
```

## Discovery and matching

```mermaid
flowchart LR
  Feed[Vertical feed, one card per screen] -->|scroll up| Next[Next card; the one passed is marked seen]
  Feed -->|swipe card left / More| Details[About, basics, interests, more photos]
  Details -->|back pebble / swipe right| Feed
  Feed -->|Like| Like
  Feed -->|spark button| Super
  Super -->|free, out for today| PremiumPrompt
  Feed -->|more options| Menu{Not for me / Report / Block}
  Menu -->|Not for me| Hidden[Card removed, toast]
  Like -->|they liked you| Match[Match overlay]
  Like -->|no match yet| Next
  Match -->|opener chip| ChatDraft[Chat, composer focused, opener filled in]
  Match -->|Send a message| ChatFocus[Chat, composer focused]
  Match -->|Keep exploring| Next
  Feed -->|end of list| End[That's everyone / Change filters]
  Feed -->|empty| Empty[Widen filters / Check back later]
  Later[They like you back later] --> Toast[New match toast] -->|View| ChatFocus
```

The first two cards show a "More" hint; it stops once two cards have been
scrolled past (`feedHintSeenProvider`). Pull down at the top to reload. Under reduced motion the
feed jumps to the next card instead of scrolling.

Chat routes take two optional query parameters: `/chats/:id?focus=1&draft=<opener>`
(`AppRoutes.chat(id, focus: true, draft: ...)`).

## Messaging and safety

```mermaid
flowchart LR
  Chat -->|text, photo, voice| Chat
  Chat -->|menu| Menu
  Menu --> ViewProfile
  Menu -->|Share desires| ShareSheet[Pick groups, Share / Stop sharing] --> SystemLine[You shared some desires]
  Menu -->|Share desires, none set| AddDesires[No desires yet] --> DesiresSettings
  TheirLine[X shared some desires with you] -->|Open| Viewer[Their desires + in common]
  Menu -->|Report| Reasons --> Toast[Report sent]
  Menu -->|Block| ConfirmBlock --> Chats
  Menu -->|Unmatch| ConfirmUnmatch --> Chats
```

## Subscription

```mermaid
flowchart LR
  Lock[Any Premium lock] --> Prompt[Premium prompt sheet] -->|See Premium| Paywall
  Profile --> Paywall
  Paywall -->|plan, Continue| Confirm[Demo billing sheet] -->|Unlock for demo| Active[Premium active, locks open]
  Paywall -->|close| Back
```

Locks: Likes you (grid is blurred), verified-only filter (also open to verified members), Incognito
mode, Super Likes beyond the daily free one. Premium and modal behaviour: the paywall rises from the bottom (full-screen dialog route);
sheets and dialogs use the design system's own routes.

## Messaging details

Messages are grouped under day separators (Today, Yesterday, weekday, date). Typing sends a
`typing` frame at most once every 3 s while the user types, and `typing: false` on clear, send or
leaving the chat. "N things in common" shows only when both people have shared desires.

## Data behind the flow

Every step above goes through a repository (`lib/domain/repositories/`). Built with
`--dart-define=API_BASE_URL=...` they call the Melt API (`api/`); otherwise the demo ones.

| Step | API |
|---|---|
| Phone, OTP, launch restore, sign out | `POST /auth/otp/request`, `/auth/otp/verify`, `/auth/refresh`, `/auth/logout` |
| Setup done, edit profile, filters | `PUT /me` (`GET /me` on sign-in decides setup vs. Discover) |
| Desires (setup, settings, delete all) | `GET`/`PUT`/`DELETE /me/desires` (never part of `GET /discover`) |
| Share desires in a chat, see theirs | `PUT /conversations/{id}/desires`, `GET /conversations/{id}` (`desires`) |
| Feed, swipe, match | `GET /discover`, `POST /swipes` (the reply carries the new conversation) |
| Chats, chat, read | `GET /conversations`, `POST /conversations/{id}/messages`, `/read` |
| Replies, typing, read ticks, late matches | WebSocket `/realtime` events; the app sends `typing` frames |
| Report, block, unmatch, delete account | `POST /reports`, `POST /blocks`, `DELETE /conversations/{id}`, `DELETE /me` |
