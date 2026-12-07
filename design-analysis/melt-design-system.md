# Melt design system ("Royal Mischief")

Status: phases 1–4 done (audit, foundation, components, showcase). Phase 5 (screen-by-screen
redesign) has not started; see the migration checklist at the end.

Everything lives in `lib/design_system/`; screens import only `design_system/design_system.dart`.
The previous system was called Synk; every `Synk*` name was renamed to `Melt*` in place.

## Where things are

| Concern | File |
|---|---|
| Raw colours (approved palette, derived foregrounds, provisional light neutrals) | `tokens/melt_palette.dart` |
| Semantic colour roles, dark + light | `tokens/melt_colors.dart` |
| `ThemeData`, `ColorScheme`, `TextTheme`, `context.colors` | `tokens/melt_theme.dart` |
| Type scale and fonts | `tokens/melt_typography.dart` |
| Spacing (4-unit) | `tokens/melt_spacing.dart` (`MeltSpace.xs … xl5`, `screen`, `card`, `section`) |
| Sizes, borders, elevation | `tokens/melt_dimensions.dart` (`MeltSize`, `MeltBorder`, `MeltElevation`) |
| Corner radii (simple geometry) | `tokens/melt_radius.dart` |
| Motion | `tokens/melt_motion.dart` (`instant` 100, `button` 150, `component` 200, `morph` 250, `pageTransition` 300, `celebration` 750 ms; `MeltMotion.of(context, d)` gives zero under reduced motion) |
| Organic shapes | `shapes/melt_shapes.dart` |
| Theme choice (dark / light / system, persisted) | `lib/app/providers/theme_providers.dart` |
| Showcase | `lib/features/dev/design_showcase_screen.dart`, route `/dev/design-system` |

## Colour rules

* Screens read roles from `context.colors`, never `MeltPalette` and never hex.
* Role names from the brief exist as fields or aliases: `background`, `surface`,
  `surfaceElevated`, `primaryAction`, `secondaryAction`, `romanticAction` (Wine),
  `discoveryAction` (Denim), `textPrimary/Secondary/Muted`, `inputBackground`, `inputBorder`,
  `navigationBackground`, `selectedItem`, `disabledAction`, plus an `on…` foreground for each fill.
* Wine = likes, matches, connections. Denim = discovery and secondary actions. Lilac and Cream are
  for highlights only.
* The main call-to-action (`ink` / `primary`) is Royal Purple in both themes.
* Light-theme neutrals are **provisional** (marked in `melt_palette.dart`).

### Contrast (WCAG 2.x, measured)

Fills with their foreground role:

| Fill | Foreground | Ratio |
|---|---|---|
| Royal Purple | textPrimary F2ECF7 | 7.4 |
| Deep Purple | textPrimary | 9.3 |
| Soft Purple | textPrimary | 5.0 |
| Wine | textPrimary | 5.3 |
| **Denim** | **white** (textPrimary is only 4.09) | 4.7 |
| Lilac | Ink Charcoal | 6.2 |
| Cream Sand | Ink Charcoal | 13.8 |
| Success | Ink Charcoal | 5.8 |
| Warning | Ink Charcoal | 6.2 |
| **Error** | none reaches 4.5 (white 4.4, ink 4.2, textPrimary 3.7) | — |

Usage changes made instead of changing the palette:

* Denim surfaces use a white foreground (`onDenim`).
* Error is never a text background: destructive buttons and badges are an error **tint** with
  `errorText` and an error outline.
* Wine, Denim and Error are too dark to be text on dark surfaces, so text/icon roles use lighter
  derived shades: `wineText` D58BAD (7.1:1), `denimText` 8DAED0 (7.9:1), `errorText` E3909F
  (7.6:1). Lilac is `primaryText` on dark (6.2:1).
* `textMuted` (8E839C) is 5.1:1 on background and 4.7:1 on surface but only 4.2:1 on
  surfaceElevated: use `textSecondary` on elevated surfaces.
* Light theme: `successText` and `warningText` were darkened so badge labels hold 4.5:1 on their
  tint (checked by `surfaces_test.dart`).

The showcase prints the live ratio of every swatch and text role in both themes.

## Typography

Fonts (all SIL OFL 1.1, variable, bundled under `assets/fonts/`, licences alongside):
Plus Jakarta Sans (interface), Bricolage Grotesque (brand headings), Instrument Serif (romantic
lines only). Manrope, Permanent Marker and Young Serif were removed. `fontWeight` drives the
variable `wght` axis (verified), so no extra files per weight.

| Style | Size / weight | Family |
|---|---|---|
| displayLarge | 40 bold | Bricolage |
| displayMedium | 32 bold | Bricolage |
| headlineLarge | 28 bold | Bricolage |
| headlineMedium | 24 semi-bold | Bricolage |
| titleLarge | 20 semi-bold | Jakarta |
| titleMedium | 18 semi-bold | Jakarta |
| bodyLarge / Medium / Small | 16 / 14 / 12 regular | Jakarta |
| button | 16 semi-bold | Jakarta |
| caption | 12 medium | Jakarta |
| romantic | 34 regular | Instrument Serif |

The older component roles (`h1`, `p`, `cardTitle`, `poster`, `bio` …) map onto this scale.
Nothing below 12 except `badgeSmall` (10, bold, upper-case).

## Shapes

`MeltShape` + `MeltShapeBorder` (an `OutlinedBorder`, so it works in `Material`, `InkWell`,
`ShapeDecoration`, `ClipPath`).

| Shape | Use |
|---|---|
| meltedCapsule | default for every `MeltButton` |
| organicPebble | default for `MeltIconButton` / `CircleIconButton` / icon-size buttons |
| softBlob | likes, matches |
| scallopedBloom | premium, celebration |
| abstractSpark | discovery, special likes |
| wavyRectangle | promo / announcement cards (`MeltCard(shape: …)`) |
| asymmetricSquircle | nav items, secondary controls |
| organicPill | `MeltChip` |

How they work: each outline is 96 points, built from a base path (stadium, rounded rect or polar
curve), nudged along its normals by fixed sine terms, fitted to the box and smoothed with
Catmull-Rom curves. Same shape and size always give the same path (cached). Because every shape has
96 points, any two shapes lerp point-for-point: `AnimatedContainer`/`Material` morph between
them with no extra code, and `phase` (0..1) gives a subtle same-shape morph for pressed/selected.

Text fields, lists, settings rows, dialogs and chat bubbles keep plain rounded rectangles.

## The melting motif

The brand's signature: colour that melts off an edge in drips with round, heavy tips
(`lib/shared/brand/melt_drips.dart`). One path builder, `meltDripPath(size, seed, drips,
baseline, stretch)`, draws every drip, so they all match. The same seed always gives the same
drips.

| Piece | Where |
|---|---|
| `MeltedHeader` | The header of every page: Discover, Matches, Chats, Profile, chat, setup, sign-in, OTP, settings, privacy, notifications, edit profile, desires, Premium. The band is the header's background (status bar included) and its drips hang just below it. Primary at 34% (dark) / 16% (light). The paywall uses `strength: 1.6`. Headers on it turn off their hairline (`SubpageHeader(divider: false)`). |
| `MeltedLayers` | Poster art: bands of Wine, Royal Purple and Deep Purple, each melting into the next. Used for the Premium hero and the Premium card on Profile. |
| `MeltDripClipper` | Makes artwork melt off its lower edge (the Premium hero and the Profile card). |
| `MeltDrips` | A painted band of drips: Wine on the match celebration, and on the welcome panel where the art melts onto the black. |

Motion: drips run down once when a header appears, and the paywall's drips slowly stretch.
Under reduced motion they are drawn already in place. All of it is decorative and hidden from
screen readers.

## Components changed in phases 3–4

* `MeltButton`: sizes are now 36 / 48 / 56 (compact / secondary / primary) and 48 for icons;
  new `wine` and `denim` variants, `trailingIcon`, `shape`. Destructive is an error tint. Pressing
  squeezes the button to 0.96 and morphs its outline (both skipped under reduced motion).
* `MeltIconButton` (default 48) and `CircleIconButton`: `shape` parameter, pebble by default.
* `MeltChip`: organic pill, a hairline border when unselected, and a check mark when selected
  (selection is not shown by colour alone).
* `MeltCard`: optional organic `shape`; tappable cards squeeze on press.
* `MeltBadge`: destructive / success / warning use semantic tints.
* `MeltTextField` and date fields: 54 tall, radius 14.
* `SubpageHeader`: title uses titleMedium (18).
* `MainNavBar`: an organic squircle behind the active item (it morphs in), a bolder active icon,
  and a Wine unread badge.
* `MeltPressable`: optional `pressedScale`.

## Using it

```dart
MeltButton(label: 'Continue', size: MeltButtonSize.lg, expand: true, onPressed: next);
MeltButton(label: 'Like', leadingIcon: MeltIcons.heart, variant: MeltButtonVariant.wine,
    shape: MeltShape.softBlob, onPressed: like);
MeltIconButton(icon: MeltIcons.spark, semanticLabel: 'Spark', variant: MeltButtonVariant.denim,
    shape: MeltShape.abstractSpark, size: MeltSize.iconButtonLarge, onPressed: spark);
MeltCard(shape: MeltShape.wavyRectangle, color: context.colors.primary, child: promo);
Container(decoration: ShapeDecoration(color: c.wine, shape: const MeltShapeBorder(MeltShape.softBlob)));
Text('Hi', style: MeltTypography.of(MeltTextVariant.titleMedium).copyWith(color: c.textSecondary));
```

## Theme modes

`themeModeProvider` (Riverpod) holds dark / light / system. It defaults to **dark** and is saved
in `shared_preferences` under `melt.themeMode`. The picker is in Settings → Appearance. Tests
run without the preferences override, so the choice is kept in memory only there.

## Showcase

Settings → "Design system (internal)" or `/dev/design-system`. It has its own Dark/Light switch
and covers colours (with contrast ratios), type, shapes, a tap-to-morph demo, buttons, icon
buttons, inputs, chips, badges, cards, avatars, icons, navigation, chat, loading, empty states,
and dialog / sheet / toast triggers. It is compiled in only when `kDebugMode` is true or the build
passes `--dart-define=MELT_SHOWCASE=true`. In a release build the route and the Settings entry
do not exist.

`test/features/showcase_golden_test.dart` renders it in four groups per theme
(`test/features/goldens/showcase_*.png`).

## Phase 1 audit

Architecture: Flutter 3.47, Riverpod 3 (state), go_router (stage-machine redirect + 4-tab shell),
mock repositories. There was already a central token layer (`SynkColors` ThemeExtension) and most
screens read `context.colors`; nothing in business logic or navigation needed to change.

Screens (16): splash, welcome (5 poster slides), sign in, OTP, setup (8 steps: name, gender,
about, photos, location, verify, done + photo source sheet), discover feed, filters sheet,
profile detail, matches (+ likes you), chats list, chat (+ composer, safety actions), me,
edit profile, settings, privacy, notifications, premium (+ premium prompt), match overlay.

Duplicated UI: interest chips (`CreamChip`) vs `MeltChip`; swipe actions (`swipe_action_bar`)
vs `MeltIconButton`; `ProfileAvatar` vs `MeltAvatar`; `brand_colors.dart` (`creamSurface`) vs
semantic roles.

Unused design-system components (checked: nothing in `lib/` references them, only their tests):
`BarChartCard`, `WatchTrendChart`, `UsageMeter(Card)`, `StatTile`, `RingCounter`, `DotLogo`,
`DotGridBackground`, `BauhausAvatar`, `AvatarStack`. Candidates for deletion (not deleted yet).

## Screen migration checklist (phase 5)

Count = hard-coded style values (palette constants, `Color(0x…)`, `Colors.*`, literal
`fontSize`, literal radii) still in the file. The legacy palette aliases (`hotMagenta`,
`flameOrange`, `cream`, `nightInk` …) now point at Melt colours, which is why the app already
looks Royal Mischief. Each item below is done when its count is zero and it uses Melt components.

- [ ] `features/auth/welcome_slides.dart` (29): poster art, brand illustrations, serif headlines
- [ ] `shared/widgets/profile_card.dart` (13): photo-first card, Wine like / Denim spark actions
- [ ] `shared/widgets/photo_art.dart` (9): placeholder art colours → brand-only gradients
- [ ] `shared/brand/doodles.dart` (9): redraw as Melt surreal illustrations (no copied art)
- [ ] `shared/widgets/match_overlay.dart` (7): match celebration (two shapes merging, 750 ms)
- [ ] `features/discover/profile_detail_screen.dart` (7): editorial prompt cards, organic chips
- [ ] `shared/widgets/message_bubble.dart` (6): Royal Purple outgoing, surfaceElevated incoming
- [ ] `shared/brand/framed_photo.dart` (6)
- [ ] `features/auth/welcome_screen.dart` (6)
- [ ] `shared/widgets/swipe_action_bar.dart` (5): `MeltIconButton` skip / spark / like
- [ ] `shared/widgets/typing_indicator.dart` (4)
- [ ] `shared/widgets/interest_chips.dart` (4): replace `CreamChip` with `MeltChip`
- [ ] `features/profile/me_screen.dart` (4)
- [ ] `features/premium/premium_screen.dart` (4): fix plan-card / CTA overlap (pre-existing)
- [ ] `features/auth/splash_screen.dart` (4)
- [ ] `features/discover/feed_card.dart` (3)
- [ ] `shared/widgets/verified_badge.dart`, `photos_grid.dart`, `photo_progress_bars.dart`,
      `brand/wavy_backdrop.dart`, `brand/poster_title.dart`, `premium/premium_prompt.dart`,
      `onboarding/steps/verify_step.dart` (2 each)
- [ ] `swipe_deck.dart`, `brand_colors.dart`, `matches_screen.dart`, `discover_screen.dart`,
      `chat/composer.dart`, `chat/chats_screen.dart` (1 each)
- [ ] Remaining screens with no hard-coded values still get the Melt layout pass: sign in,
      OTP, setup steps, filters, chats, settings, privacy (safety controls, plain language),
      notifications, edit profile
- [ ] Delete the legacy alias block in `melt_palette.dart` and `shared/brand_colors.dart`
- [ ] Decide on deleting the unused components listed in the audit
- [ ] Not built yet (needed by the redesign): `MeltMatchCelebration`, `MeltPhotoGallery`,
      `MeltProfilePrompt`, `MeltDateSeparator`, Melt illustration set

## Verification

* `flutter analyze`: no issues.
* `flutter test`: 699 passed, 0 failed (includes 5 new shape tests and 9 showcase tests).
* Goldens were regenerated on Windows. The committed goldens from before this change already
  failed on this machine (85 pixel diffs, a platform rendering difference), so any CI on another
  OS must regenerate them once.
* Not verified: a run on a physical device, low-end Android performance profiling, screen-reader
  passes (TalkBack/VoiceOver), keyboard behaviour on device, and a release build.
