# Tokens (Flutter, logical pixels = dp)

Adapted from unslop by Damir Sokolovsky (@heydamir), https://github.com/heydamir/unslop, CC BY 4.0.
Before using these, check the project's own tokens in `lib/core/theme/` and `lib/core/constants/`; prefer aligning existing tokens to these values over adding parallel ones.

## Spacing
- Scale: 4, 8, 12, 16, 20, 24, 32, 40, 48, 64.
- Inside a control: 4–12. Related items (list rows): 2–8. Groups (label + list, two cards): 12–24. Sections: 32–48.
- Screen side padding on phones: 16–24.
- Row heights: 48–56 for tappable rows (Material minimum tap target 48×48).

## Neutral ramps
**Dark (Graphite / Warm / Ink)**
- Deepest surface: #0F0F10 / #12110F / #07080D
- Background: #141415 / #161513 / #0B0D14
- Card: #19191B / #1C1A18 / #11141C
- Raised (selected row, input): #232325 / #262421 / #1A1E28
- Primary text: #EDEDED / #EFE9DE / #EEF0F5
- Secondary text: #A1A1A6 / #AAA398 / #A3A9B8
- Muted text, icons: #85858B / #8A847A / #7A8296

**Light (Graphite / Warm / Ink)**
- Background: #FAFAFA / #F7F4EE / #F5F7FA
- Card: #FFFFFF / #FDFBF7 / #FFFFFF
- Raised: #F4F4F5 / #EFE9DF / #ECEFF4
- Primary text: #171717 / #1F1B16 / #111827
- Secondary text: #525252 / #5E554A / #4B5565
- Muted text, icons: #737373 / #7B7266 / #6B7487

**Both:** hairline = primary text at 8% opacity. Muted text only for meta/captions (≈4.5:1). Body text uses primary or secondary.
**Semantic:** positive #4CC38A (dark) / #16A34A (light); negative #E5484D (dark) / #DC2626 (light).

## Accent
- Use the real brand color. No violet→blue glow gradients unless the brand is purple.
- Text on accent ≥ 4.5:1 (darken the accent or use dark text).
- Covers only a few percent of the screen.

## Buttons
- Main action height 48–52; secondary 40–44. Side padding 16–20.
- Primary (dark): off-white fill with dark text, or accent. Primary (light): primary-text fill with white text, or accent.
- Secondary: raised surface + hairline border + primary text.

## Type
Use `TextTheme` roles; map roughly:

| Use | Size | Line height (`height`) | Weight |
|---|---|---|---|
| Small labels, meta, counts (`labelSmall`/`bodySmall`) | 12 | 16/12 ≈ 1.33 | w400 |
| Secondary text, captions | 13–14 | ≈ 1.45 | w400 |
| Body | 15–16 | ≈ 1.4 | w400–w500 |
| Card figures | 28–32 | 1.0 | w500, `FontFeature.tabularFigures()` |
| Screen title | 24–28 | 1.15 | w500–w600 |
| Hero number / headline | 36–56 | 1.02–1.08 | w400–w600 |

- Letter spacing: 0 under 16; ≈ +0.1 for small muted text; −0.02×size from 40; −0.03×size from 56.
- Armenian script runs visually larger and taller than Latin at the same size — check line height with hy text, not en.
- Serif (Noto Serif Armenian) only for large headlines, never for labels or buttons.

## Radius
- Tag, small button: 4–6. Row, input, button: 8–12. Card: 12–16. Sheet / dialog: 16–24.
- Nested: inner = outer − padding, minimum 4.

## Icons
- One set (Material Symbols outlined/rounded, or the set already in use). 20 or 24 dp on phones.
- Color: muted or secondary text role. Gap to label: 8–12.

## Depth
- Dark: surface steps + hairline; no colored shadows.
- Light small: `BoxShadow(color: Color(0x0D000000), blurRadius: 2, offset: Offset(0, 1))`.
- Light floating: `BoxShadow(color: Color(0x0F000000), blurRadius: 24, offset: Offset(0, 8))`.

## Motion
- Curve: `Cubic(0.22, 1, 0.36, 1)` (≈ `Curves.easeOutQuint`).
- Press / toggles: 120–180 ms. Menus, tooltips: 160–220 ms. Entrances, sheets, layout changes: 300–500 ms.
- Stagger 40–60 ms, at most six items. Enter rise 6–12 dp. Press scale 0.97–0.98.
- Animate only opacity, transform, color. Respect `MediaQuery.disableAnimations`.
