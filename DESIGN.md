---
name: Spendly
description: Offline-first personal expense tracker for iOS & Android
colors:
  ledger-indigo: "#6366F1"
  indigo-soft: "#818CF8"
  indigo-deep: "#4F46E5"
  amber-accent: "#F59E0B"
  signal-pink: "#EC4899"
  teal: "#14B8A6"
  alert-red: "#EF4444"
  paper-light: "#F5F5F7"
  card-light: "#FFFFFF"
  ink-light: "#14141C"
  ink-light-dim: "#666675"
  hairline-light: "#E9E9EF"
  void-dark: "#0B0B12"
  card-dark: "#16161F"
  card-dark-2: "#1D1D28"
  ink-dark: "#F4F4F8"
  ink-dark-dim: "#9A9AAB"
  hairline-dark: "#26262F"
  nav-plum-light: "#1B1533"
  nav-plum-dark: "#201A3D"
typography:
  display:
    fontFamily: "Sora"
    fontSize: "36px"
    fontWeight: 700
    letterSpacing: "-0.5px"
  headline:
    fontFamily: "Sora"
    fontSize: "20px"
    fontWeight: 600
    letterSpacing: "-0.5px"
  title:
    fontFamily: "Sora"
    fontSize: "18px"
    fontWeight: 600
    letterSpacing: "-0.5px"
  body:
    fontFamily: "Inter"
    fontSize: "15px"
    fontWeight: 400
  label:
    fontFamily: "Inter"
    fontSize: "11px"
    fontWeight: 500
rounded:
  chip: "100px"
  card: "26px"
  hero: "32px"
  button: "18px"
  icon: "14px"
spacing:
  xs: "4px"
  sm: "8px"
  md: "12px"
  lg: "16px"
  xl: "20px"
  xxl: "24px"
components:
  button-primary:
    backgroundColor: "{colors.ledger-indigo}"
    textColor: "#FFFFFF"
    typography: "{typography.title}"
    rounded: "{rounded.button}"
    padding: "16px 24px"
  card:
    backgroundColor: "{colors.card-light}"
    rounded: "{rounded.card}"
    padding: "20px"
  chip-selected:
    backgroundColor: "{colors.ink-light}"
    textColor: "#FFFFFF"
    rounded: "{rounded.chip}"
  chip-ghost:
    backgroundColor: "{colors.card-light}"
    textColor: "{colors.ink-light}"
    rounded: "{rounded.chip}"
---

# Design System: Spendly

## Overview

This describes the phone app since the December 2026 redesign, chosen page by page by the
owner. Code: `lib/core/ui/` (one import, `ui.dart`). The Mac app deliberately keeps the
earlier look through `lib/core/theme/` and `lib/core/widgets/`; nothing below applies to it.

Bold tiles, big figures, and presses you can feel. Colour carries meaning: a category's own
colour marks it everywhere, the indigo-to-pink gradient marks the header of a money screen
and the one action that commits something.

## Colours

`UiPalette` (light and dark), read through `context.ui`.

- **Background** #F5F5F7 / #0B0B12. **Card** #FFFFFF / #16161F. "Clean" pages (Income,
  Recurring, Goals, Insights, Edit profile, Backup) use the card colour edge to edge.
- **Text** #14141C / #F4F4F8, **dim** #666675 / #9A9AAB. Both pass 4.5:1 on background and card.
- **Indigo** #6366F1 for controls and charts, #4F46E5 deep. As text or icons use `primaryText`.
- **Pink** #EC4899 for the current bar in dark charts and gradient ends.
- **Plum** #1B1533 / #201A3D for the navigation bar and the dark chart tiles.
- **Green / amber / red** for on track, near the limit, over; always with words, never alone.
- **Tints**: a tile is its category colour at 13 to 18% over the page. In dark mode the icon on
  it is lifted towards white (`ui.icon`).

## Type

Sora for headings and every amount, Inter for everything read. The bundled Sora has no ₹, so
`sora()` falls back to Inter for that one glyph; always use the helpers `sora()` and `inter()`,
which also fix line heights. Amounts show without ".00" (`Money.show()`); exports keep it.

## Shape and depth

Corners grow with the thing: 14 to 16 icon boxes, 18 to 20 buttons and fields, 22 to 26 cards,
28 to 34 tiles and headers. Light cards have a soft two-part shadow and no border; dark cards
have a hairline inside and no shadow.

## Motion

- **Squash**: everything tappable sinks a little wider than tall and springs back. One widget
  (`Squash`) does it, with its label for screen readers.
- **Rise**: content arrives in order, a beat apart, only on the first screenful.
- **Grow** for bars and rings, **RollingText** for figures that change, **Pop** for a choice.
- A save button turns into a tick before the screen closes.
- **Tab bar**: one highlight whose front edge leads and whose back edge catches up. No bounce,
  and it turns round smoothly when another tab is tapped halfway.
- **Chain** and **Beat**: every page opens as one move, each part setting off as the last lands.
  `UiPage`, `UiFooterPage` and `UiFillPage` line their children up by themselves (`inLine` does
  it for a page built by hand). It plays once: scrolling back up doesn't play it again, and it
  counts from when the page shows, so a slow phone still sees it in order. A new month or range
  (`turn`) brings its own rows in.
- **GrowRoute**: a tile grows into the page it opens, and the page shrinks back into it.
- **Landing**: a saved expense flies to Home, and figures move when it arrives, not before.
- **FlowTiles**: tiles and bars travel to their new places, never past the edge.
- **UiLiveRows** (and `UiDivided` with keyed rows): a new row makes room for itself, and one
  dealt with closes up.
- **UiHold**: the old month stays up until the new one has loaded. No page blinks through a
  spinner to change what it shows. **SlideText** slides its heading over.
- Popups and dialogs leave in 130 to 160 ms, whatever they took to arrive.
- Every page goes back with a swipe from the left edge on an iPhone. A page with something
  unsaved asks (`UiBackGuard`); no page is a `fullscreenDialog`, which would switch it off, and a
  route must keep one shape while a swipe is under way or the swipe is lost.
- With Reduce Motion on, all of it stops.

These widgets keep the same shape at rest and in motion. Swapping wrappers in and out would
reset whatever is inside them.

## Asking first

`confirmUi` in the middle of the screen: an icon, a plain question, what will change, the thing
itself when there is one, and two buttons of the same size. The safe one is on the left.

## Rules

- **Folds, never runs off.** What doesn't fit ends in a "More" button that opens a small popup
  scrolling up and down. No sideways-scrolling rows.
- **Drawn icons, stored emojis.** The database still holds an emoji per category and event;
  `category_icons.dart` maps it to an icon. An unknown emoji shows as itself.
- **Room for big text.** Every screen is tested at 150% text on a 340-point-wide phone in
  `test/design/all_screens_test.dart`, which can also save pictures.
- **Say it plainly.** Sentence case, no jargon, dates as people say them.
