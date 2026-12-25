---
version: 1
slug: "tion-home-widgets-breakdown-carousel-dart-00ed25e0"
primary_target: "lib/presentation/home/widgets/breakdown_carousel.dart"
related_targets: ["lib/presentation/home/widgets/unit_breakdown_row.dart"]
---

# Home: time breakdown card

Scope: the "ՄՆԱՑ / ԱՆՑԱՎ" breakdown card under the countdown ring on Home. Mode: Operate. Extends the established Home world (DESIGN.md); no system change.
Constraints: structure unchanged (two swipeable pages, title, Y/M/W/D row over H/Min/Sec row, dots, 10 s auto-scroll, tap cycles views). Must stay quieter than the ring. Owner: no coloured glows.
Owner's problems: reads poorly over the photo; does not look alive.

## Direction contract

THESIS: A station departure board for the waiting: each unit sits on its own dark flap tile, so it reads over any photo, and the seconds roll over like a board. Refuses the floating-numbers-on-glass default.
OWN-WORLD: Night-brown tiles (#17120E-ish, top lighter) with a hairline split across the middle, off-white tabular numbers, the seconds in Apricot Gold, small muted unit labels under the tiles, accent title with a swap mark, accent active dot.
STORY: The visitor sees the exact time left at a glance, sees the seconds rolling so the count is live, and knows a tap switches the view and a swipe shows the time served.
FIRST VIEWPORT: Under the ring and the day's text: title row, four tiles, three tiles, dots; tiles about 44 dp tall, numbers about 22 sp, never larger than the days in the ring.
FORM: Split-flap board inside the existing card layout; seed: none (pinned) "ne izmeni struktura tolko design etogo widgeta", "Ярче, с характером".
FINISH: "unreviewed and undocumented is unfinished; this build ends with the finish review, the verdict, DESIGN.md, and every shipping raster carrying its provenance"
