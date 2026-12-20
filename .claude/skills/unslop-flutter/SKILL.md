---
name: unslop-flutter
description: Redesign an AI-looking ("vibecoded") Flutter screen so it reads as deliberately designed, without changing features, content or section order. Use when the user asks to unslop, polish, clean up or redesign a screen of this Flutter app, or invokes /unslop-flutter. Works from phone screenshots the user sends plus the Dart code; never runs the app or builds.
---

# Unslop for Flutter

Adapted from **unslop** by Damir Sokolovsky (@heydamir), https://github.com/heydamir/unslop, CC BY 4.0.
Changes: rewritten for Flutter (Dart widgets, ThemeData, logical pixels) and for this project's rules. Keep this credit in copies.

## Ground rules for this project

- **Never run the app, `flutter analyze`, `flutter run` or any build.** You see the screen only through screenshots the user sends (ask for both dark and light theme, and the smallest phone they have if layout is tight).
- Keep every feature, piece of content and the section order. This is a visual pass, not a redesign of what the screen does.
- UI text lives in `AppStrings` getters in three languages (hy / ru / en). A copy change must be made in all three. Code and comments stay in English.
- Shared values live in `lib/core/theme/` (`app_colors.dart`, `accent_palette.dart`, `app_gradients.dart`, `app_typography.dart`, `app_theme.dart`) and `lib/core/constants/` (`app_sizes.dart`, `app_durations.dart`). Change or add tokens there instead of hard-coding numbers in widgets.
- Fonts must render Armenian and Cyrillic. The app uses Noto Sans Armenian / Noto Serif Armenian with Noto fallbacks. Do not suggest a font without Armenian glyphs.
- Check `git status` first: uncommitted edits on the screen are the user's work in progress. Build on them, never revert them.

## Workflow

1. **Look.** Read the screen's Dart file and its widgets, then the screenshots. If there are no screenshots, ask for them and do only a code-based audit, saying so.
2. **Audit.** Go through `references/signs.md`. One line per sign found: what it is and where (file:line, and where on the screenshot).
3. **Scope.**
   - Heavy slop → full process.
   - Light slop → polish mode: keep the existing brand colors and feel, fix only the signs.
   - No slop → say so, suggest at most a few small refinements, stop.
4. **Direction (5 lines), then STOP and wait for the user's OK:**
   - Product — what this screen is for, in one line.
   - Character — 2–3 adjectives for the feel.
   - World — the material/colors/references it borrows from.
   - Moments — the one or two things on the screen that must stand out.
   - Signature — one distinctive detail that makes it this app and not a template.
5. **Apply the passes, in order**, using values from `references/tokens.md`:
   1. Spacing — `EdgeInsets`, `SizedBox`, `Gap`; 4-dp scale; consistent padding across sibling cards.
   2. Color — `ColorScheme` / `AppColors`; one accent, few percent of the screen; no glow gradients.
   3. Icons — one icon set, one size per context, muted color; no emoji as icons.
   4. Copy — shorter, calmer, no exclamation marks; all three languages.
   5. Type — use `Theme.of(context).textTheme` roles; few sizes and weights per screen; tabular figures for numbers that change.
   6. Layout — hierarchy and alignment; touch targets ≥ 48 dp; respects `SafeArea` and large text scale.
   7. Details — radii (nested rule), hairline dividers, shadows, number formats.
   8. Visuals — only if a picture earns its place; never fake UI inside images.
   9. Motion — durations/curves from tokens; animate opacity/transform/color only.
6. **Check** against the checklist below. Ask the user for fresh screenshots to confirm; do not build anything yourself.
7. **Report:** the direction, then what changed in each pass (with file:line), then anything left undone and why.

## Checklist

- No item from `references/signs.md` remains (or each remaining one is a stated, deliberate choice).
- Every padding/gap is on the 4-dp scale and comes from a token or a clear local constant.
- One accent color; text contrast ≥ 4.5:1 on its surface in both themes.
- At most ~4 text sizes and 2 weights on the screen.
- Tap targets ≥ 48×48 dp; nothing clipped at 1.3× text scale or on a narrow phone (360 dp wide).
- Dark and light themes both handled — no colors hard-coded for one theme only.
- Copy changes exist in hy, ru and en.
- Animations use token durations and curves; nothing pulses unless it is actually live.
