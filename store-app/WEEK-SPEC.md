# Week section — goal-first spec (user answers, 2026-12-26)

## Design goal (written before building)
Owner opens Today and in one glance knows the week's money split:
**paid / credit / expenses** — amounts and shares. Nothing else.
No day-by-day detail in this section (rejected twice as bars).

## User's explicit answers
1. Goal: know paid, credit, expenses.
2. Shape: ONE divided circle.
3. Circle: 3D, sculpted (depth, shadow, light — natural, not cartoon).
4. Percents ON the circle segments; amounts BELOW it in one row of
   three wide oval pills (beside it they crowded — owner, 2026-12-27).
5. NO background box — sits on the page off-white itself.
6. Circle rotates on touch/drag with soft physics.

## Measured space (ui-image-analyzer, mobile 390x844)
- Content width 358 (16 margins). Previous box 362x276, then 202 tall —
  both rejected: too dominant / wrong division.
- New section: header 28 + circle 176 + gap 14 + pill row 64 = ~282,
  no panel. Beside-layout measured: 168 circle + 18 gap left only ~172
  for amounts inside 358 content — the crowding the owner flagged.
- Circle diameter 168 centered (touch target >> 48), ring thickness 34.
  Amount pills below: full 358 width, 3 x ~114, height 64, gaps 8,
  dot 10, label 13, amount 16/800 fitted, radius 999.
- Desktop: same idea inside dark hero panel, circle 190, white text.

## Tokens (Monex, existing)
Paid mint #3EF2C8, credit yellow #F4ED5C, expenses pink #F43F5E,
ink #161B28 text, off-white #FCF8F4 page. Cairo AR / Manrope EN.

## States
Empty week (all zero): pale ring + "no movement this week" text.
Small segment (<7%): percent label moves just outside its arc.
Rotation: drag spins, release keeps inertia and eases out; tap nudges.
