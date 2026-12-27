# Nuqta — whole-app design system (owner's reference files)

Source: DESIGN.md / theme.css / variables.css + reference video, applied
token-by-token to every screen. Style/system only — no ORYZO content,
mark, or text. Nuqta functions and data unchanged.

## Tokens applied literally
- Colors: cream #FFEDD7 text, walnut #100904 canvas, bark #382416
  elevated/filled surface, cork #40372E hairlines, driftwood #6C5F51
  muted, ember #DC5000 rare accent (expenses/alerts/decision label/
  logo dot), pure black icons/decor only. No #FFF text, no #000 bg.
- Type: weights 400/500 only, letter-spacing 0; scale 51/41/29/24/18
  with line-heights 0.9/0.9/1.26/1.09/1.0 in tokens; English labels
  uppercase; Manrope (bundled closest match) + Cairo for Arabic.
- Spacing scale 6/8/9/10/12/14/18/24/31/41/45/68; card padding 24,
  element gap 18 (tokens).
- Radius vocabulary only: cards 12, ghost outlined 22.5, filled pill
  36, full-round 9999, inputs 0.
- No shadow elevation: depth is walnut -> bark step only.
- Components: one filled bark pill CTA style, ghost outlined buttons
  (cream 1px border, transparent), underline text-link navigation with
  dashed active underline, underline-only inputs, 1px dashed cork
  dividers, top nav wordmark + uppercase items, mobile bottom nav
  transparent with dashed active underline.
- Week disc keeps the video's sculpted 3D: thick body, raised rim,
  recessed centre, warm upper-right light, ground shadow, spin/tilt/
  float; slices cream (paid) / driftwood (credit) / ember (expenses).

## Visual-match diff table (screenshot vs files, fixed)
| element | files | before fix | fix |
|---|---|---|---|
| canvas/text | walnut/cream | off-white/ink/yellow/mint | full token remap |
| cards | bark, r12, cork border, no shadow | white r18-30 + shadows | bark r12 cork, shadows removed |
| buttons | filled bark pill r36 / ghost r22.5 | ink/yellow stadium | bark pill + cream ghost |
| inputs | underline only r0 | filled white boxes r16 | underline cream/cork |
| nav | text links, dashed active | yellow pills/bar | dashed underline links |
| in-card CTA | must read on bark | bark-on-bark invisible | walnut fill + cream hairline |
| chips selected | ghost/bark defined | dissolved on bark | cream border |
| EN labels | uppercase w500 | sentence case w800 | uppercase, w500 cap |
| ember | rare accent only | pink everywhere | expenses/alerts/labels only |

Verified: flutter analyze clean; flutter test 21/21 (goldens: home
AR/EN, sell, inventory, credit, reports, settings, desktop, logo).
