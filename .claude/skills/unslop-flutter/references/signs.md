# Signs of slop (Flutter)

Adapted from unslop by Damir Sokolovsky (@heydamir), https://github.com/heydamir/unslop, CC BY 4.0.

## Surfaces and color
- Purple→blue or violet→pink `LinearGradient` on backgrounds, cards, buttons or the selected nav item.
- Gradient text (`ShaderMask` on headings, numbers or the logo).
- Colored glows: `BoxShadow` with a saturated color and big blur, shadows on emoji, glowing chips.
- Radial washes or blurred blobs (`RadialGradient`, `ImageFiltered`/`BackdropFilter` blobs) behind content.
- Neon or high-contrast colored borders.
- Many near-identical tints of one hue used for text.
- Everything highlighted, so nothing stands out.
- "Glass" cards: `BackdropFilter` + white inner highlight + colored shadow.

## Type
- Headings at `FontWeight.w800` / `w900`.
- Uppercase labels with wide `letterSpacing`.
- Too many sizes and weights on one screen.
- Numbers in mixed formats or inconsistent zero-padding; digits that jump width while counting (missing `FontFeature.tabularFigures()`).
- Negative `letterSpacing` on small text.
- Italics for emphasis.

## Icons
- Emoji as nav icons, label decoration or status.
- Emoji inside chips and counts.
- Icons in mixed sizes, colors or sets (Material + Cupertino + custom mixed).
- Icons not on a shared column, so rows don't line up.
- ✨ used to signal "magic" or AI.

## Spacing
- Arbitrary values (`EdgeInsets.only(top: 13)`, `SizedBox(height: 31)`) instead of the 4-dp scale.
- Rows in one list with different heights or gaps.
- A group closer to its neighbor than to its own items.
- Uneven padding across sibling cards.
- Unbalanced rhythm: large gap above a section, cramped below.

## Copy
- Greeting headlines with emoji ("Welcome back! 👋").
- Exclamation marks, especially doubled.
- Changes shown without a reference period ("+12%" — since when?).
- Wordy hints like "Search anything…".
- Hype words: supercharge, seamless, unlock, magic, revolutionize (and their hy/ru equivalents).
- Trailing periods on labels and buttons.
- Fake-looking data: round placeholder figures, `[X]`.

## Components
- Glowing chips/badges for counts, plans or status.
- "PRO", "New", "Beta" badges everywhere, often with emoji.
- Everything a full pill (`StadiumBorder`) — fields, buttons, cards.
- Charts with rainbow, glowing or pill bars; uppercase day labels.
- Charts in several shades of the accent, so nothing leads.
- A sparkline or mini bar on every stat card.
- Equal cards side by side with identical layouts.
- Logo as a gradient tile with a sparkle, or a glossy orb.

## Visuals
- Glossy 3D blobs, orbs, liquid chrome, nebula art.
- Text, fake buttons or a fake logo baked into an image.
- Images with hard edges or a background that doesn't match the surface.
- A picture in every section.

## Motion
- Pulsing/breathing glows on things that aren't live (`repeat(reverse: true)` on decoration).
- Scale-on-tap on every card and button.
- Bouncy curves (`Curves.elasticOut`, `bounceOut`, overshooting springs) on simple UI.
- Elements flying in from different directions on load.
- Endless floating loops, parallax.
- Animating width/height/padding (relayout every frame) where opacity/transform would do.

## Template look (what a cleaned screen falls back to — avoid it too)
- Plain grey page, default font, white text, old brand color only on buttons — for a product whose world is warm.
- A headline that would fit any other app.
- An empty box or generic picture as the main visual.
- The same layout, type and palette as every other app.
