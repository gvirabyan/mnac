---
name: Mnac
description: Counting the days until home — a warm, dark, gold-lit companion for the wait.
colors:
  apricot-gold: "#F2A900"
  flag-red: "#D90012"
  flag-blue: "#0033A0"
  night-top: "#1F1812"
  night-surface: "#17120E"
  night-deep: "#110D09"
  night-card: "#241C16"
  night-outline: "#3A2F25"
  parchment-ink: "#F4EADB"
  dusk-muted: "#B7A792"
  day-surface: "#FBF8F3"
  day-beige: "#F4ECE1"
  day-ink: "#1E1B16"
  day-muted: "#8A8276"
  day-outline: "#E4DACB"
  success: "#4FB87A"
  danger: "#D64545"
  danger-night: "#F0625A"
  sunset-violet: "#8A3FD1"
  sunset-pink: "#D63384"
  sunset-coral: "#F0643C"
typography:
  display:
    fontFamily: "Noto Serif Armenian, Noto Serif, serif"
    fontSize: "57sp"
    fontWeight: 700
    lineHeight: 1.05
    letterSpacing: "-0.5px"
  headline:
    fontFamily: "Noto Serif Armenian, Noto Serif, serif"
    fontSize: "24sp"
    fontWeight: 600
    lineHeight: 1.05
    letterSpacing: "-0.5px"
  title:
    fontFamily: "Noto Sans Armenian, Noto Sans, sans-serif"
    fontSize: "22sp"
    fontWeight: 600
    lineHeight: 1.35
  body:
    fontFamily: "Noto Sans Armenian, Noto Sans, sans-serif"
    fontSize: "14sp"
    fontWeight: 400
    lineHeight: 1.35
  label:
    fontFamily: "Noto Sans Armenian, Noto Sans, sans-serif"
    fontSize: "14sp"
    fontWeight: 600
    lineHeight: 1.35
rounded:
  sm: "12dp"
  card: "16dp"
  md: "20dp"
  lg: "28dp"
  xl: "36dp"
  pill: "999dp"
spacing:
  xxs: "4dp"
  xs: "8dp"
  sm: "12dp"
  md: "16dp"
  screen: "20dp"
  lg: "24dp"
  xl: "32dp"
  xxl: "48dp"
  xxxl: "64dp"
components:
  button-primary:
    backgroundColor: "{colors.apricot-gold}"
    textColor: "{colors.day-ink}"
    typography: "{typography.label}"
    rounded: "{rounded.md}"
    height: "56dp"
  button-sunset:
    textColor: "#FFFFFF"
    typography: "{typography.label}"
    rounded: "{rounded.md}"
    height: "56dp"
  card-glass:
    backgroundColor: "#FFFFFF0F"
    rounded: "{rounded.lg}"
    padding: "24dp"
  card-quiet:
    backgroundColor: "#F4EADB08"
    rounded: "{rounded.card}"
    padding: "16dp"
  nav-glass:
    rounded: "{rounded.pill}"
    height: "68dp"
---

# Design System: Mnac

## Overview

**Creative North Star: "The Lit Window"**

Mnac is the warm window of a house at night, where someone keeps the light on until the soldier comes home. The screen is dark and quiet like the night around it; the light inside is apricot gold, used where the waiting is counted: the days left, the progress ring, the day's milestone. The person's own photo is the room behind the glass: it fills the Home screen, and every card and the menu float over it as frosted panes, so the photo is always partly seen.

Warmth comes from the light, not from decoration. Type is literary in the big moments (a serif for numbers and titles) and plain everywhere else. Effects are rare and earned: the dove's light sweep on the splash, a sunset gradient on the few things that must stand out, a gentle pop on the share button. The look never turns military: no camouflage greens, no stencil type, no medals as ornament.

**Key Characteristics:**
- Dark, warm-black surfaces; the light theme exists but is hidden for now.
- One gold light (Apricot Gold) for what matters; flag red and blue only as user accent options.
- The soldier's photo full-bleed behind frosted-glass layers.
- Serif for numbers and titles, sans for everything read or tapped.
- Soft, generous rounding; nothing sharp.

## Colors

"Apricot Evening": a night palette of warm browns and parchment whites, lit by one apricot gold.

### Primary
- **Apricot Gold** (#F2A900): the light in the window. The days left, the progress ring and percentage, filled buttons, the selected nav item, milestone accents. Users may swap the accent for Flag Red (#D90012), Flag Blue (#0033A0) or Plum (#7B4B6B); everything gold follows the accent.

### Tertiary
- **Sunset** (#8A3FD1 → #D63384 → #F0643C → #F2A900, left to right): the app's own gradient, only for the few things that must stand out: Pro purchase buttons, the unread dot on the bell, a reached milestone's name.
- **Instagram gradient** (#833AB4 → #C13584 → #E1306C → #FD1D1D → #F77737): Instagram's own colours, only on things that lead into Instagram (the Stories button, the Instagram mark in Settings).

### Neutral
- **Night Surface** (#17120E): screen background (dark), and the tint of the photo's shade on Home.
- **Night Top / Night Deep** (#1F1812 → #110D09): the screen background gradient, with a soft glow of the accent (16%) from the top.
- **Night Card** (#241C16): solid cards and the nav bar's base.
- **Night Outline** (#3A2F25): dividers and outlines.
- **Parchment Ink** (#F4EADB): text and icons on dark.
- **Dusk Muted** (#B7A792): secondary text, small labels.
- **Day Surface / Beige / Ink / Muted / Outline** (#FBF8F3, #F4ECE1, #1E1B16, #8A8276, #E4DACB): the same roles in the hidden light theme.

### Named Rules
**The One Light Rule.** Gold marks what is counted or what to tap next; if everything is gold, nothing is lit.

**The Sunset Is Rare Rule.** The sunset gradient appears on at most one thing per screen; the Instagram gradient only on Instagram actions.

## Typography

**Display Font:** Noto Serif Armenian (falls back to Noto Serif for Cyrillic), the voice of the big moments: the day count, titles, milestone names.
**Body Font:** Noto Sans Armenian (falls back to Noto Sans for Cyrillic), for everything read or tapped.

The serif lends the wait a literary, dignified weight; the sans keeps long Armenian and Russian texts easy to read. Sizes are in sp and follow the user's Small / Medium / Large setting (×0.9 / ×1.0 / ×1.12).

### Hierarchy
- **Display** (serif 700, 57/45 sp; 600 at 36 sp; line-height 1.05, −0.5 tracking): the days left on Home (57 sp), other countdown numbers.
- **Headline** (serif 600, 32/28/24 sp): screen and dialog titles, milestone names.
- **Title** (sans 600, 22/16/14 sp): app bar titles, card headings.
- **Body** (sans 400, 16/14 sp, line-height 1.35; 12 sp in Dusk Muted for small print): texts, descriptions.
- **Label** (sans 600, 14/12 sp; 500 at 11 sp in Dusk Muted): buttons, chips, nav labels.

## Layout

A single phone column with 20 dp side padding, on a 4 dp grid (4, 8, 12, 16, 24, 32, 48, 64). Home is a vertical stack over the full-bleed photo: top bar (name, bell, background, share), song-of-the-day strip, the countdown (a 240 dp progress ring with, inside it, the days left in the display serif, "days until home" and the ticking percentage), the day's text, and a swipeable breakdown card; the floating nav bar sits over the bottom. Texts must wrap: Armenian and Russian lines run long.

## Elevation & Depth

Layered, not flat: frosted panes over the photo. Depth comes from translucency and blur first, a soft ambient shadow second.

**Shadow Vocabulary:**
- **Glass ambient** (`0 10px 24px rgba(0,0,0,0.30)` on dark, 0.06 on light): glass cards.
- **Nav ambient** (`0 …px 24px rgba(0,0,0,0.35)` on dark, 0.10 on light): the floating nav bar.
- **Quiet glow** (optional coloured shadow, blur 32, spread −8, y 8): a quiet card that needs a hint of its accent.

### Named Rules
**The Photo Shows Through Rule.** Panes over the photo are glass (blur 18–22 and a 6–10% white tint with a hairline white border), never opaque slabs.

## Shapes

Soft and generous: 12 dp for small pieces, 16 dp for quiet cards, 20 dp for buttons and snackbars, 28 dp for glass cards, dialogs and share-card previews, pill (999) for the nav bar, chips and badges. The progress ring has rounded ends; avatars are circles. Borders are hairlines at 6–10% opacity.

## Components

### Buttons
Calm and full-width. **Primary** is filled Apricot Gold with a dark ink label (white on the gold is under 2:1; on the red, blue, plum and forest accents the label turns white) (56 dp tall, 20 dp radius, label style). **Secondary** is outlined with the same shape. **Sunset / Instagram buttons** share one GradientButton: the gradient fills the face, label and mark in white, dimmed to 60% while disabled. Icon buttons in the Home top bar are 48 dp (36 dp when the name is long).

### Cards
- **Glass card:** the default over the photo (6% white tint on dark, 18 blur, hairline 8% white border, 28 dp radius, 24 dp padding, glass ambient shadow).
- **Quiet card:** for lists and settings (3% ink fill, 6% ink border, 16 dp radius, 16 dp padding, ink ripple).

### Navigation
**Glass nav bar:** a floating pill (68 dp tall) of frosted glass with a soft vertical white gradient, inset from the screen edges. The selected item sits in an 18% accent disc with the icon in the accent; others are 55% ink. Selection animates in 260 ms, ease-out cubic.

### Chips and badges
Pill-shaped; the percentage badge is accent at 18% fill with a 45% accent border and accent text.

### Signature components
- **Countdown:** a 240 dp ring (8 dp stroke, rounded ends) filling with the service so far; inside it the days left in the display serif (57 sp, accent), "days until home" under them, and the per-second percentage under that. Before the service and after it, the percentage leads inside the ring instead.
- **Share card:** the photo full-bleed, a darkening wash for legibility, the Mnac logo beside the name, the day count in serif, the day's text, a progress bar and the Mnac wordmark footer.
- **Attention shine:** a white light band sweeping across a control every few seconds, with a small pop; used only to make a share action noticed.

## Do's and Don'ts

### Do:
- **Do** keep the screen dark and let Apricot Gold (#F2A900) mark only what is counted or tapped next.
- **Do** keep the soldier's photo visible behind glass panes (blur 18–22, 6–10% white tint).
- **Do** use the serif only for numbers, titles and milestone names; sans for everything else.
- **Do** keep the sunset gradient to one element per screen, and Instagram's gradient to Instagram actions.
- **Do** respect the system's reduce-motion setting in every animation.

### Don't:
- **Don't** add coloured glows or halos around controls; the owner rejected a yellow glow as cheap.
- **Don't** use camouflage greens, stencil type or military ornament.
- **Don't** put opaque slabs over the photo.
- **Don't** hard-code strings or sizes per screen: text comes from AppStrings in hy/ru/en and must wrap.
