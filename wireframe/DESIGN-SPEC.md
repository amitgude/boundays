# Daybound — Design spec (from approved wireframe)

Source of truth: `country-days-tracker-wireframe.html` in this folder — open it in a browser, click through all 11 screens and the 4 use-case switchers. Match layout, copy, hierarchy and motion intent exactly; translate web values to SwiftUI equivalents below. Milo reference: `../assets/milo-character-sheet.png`.

## Tokens
- Colors: primary sky blue #2E7FD9 (deep variant #1B5FA8), accent amber #F2A93B, rust #D95F43 (warnings/throat), background soft off-white #FBF7EF, card white #FFFFFF, ink #17324A, muted #6B8296, success green #3FA46A, danger #D64545.
- Type: SF Rounded. Display 34 bold, title 24 bold, headline 18 semibold, body 16, caption 13 muted. Tight line spacing on headlines.
- Shape: cards radius 24, buttons radius 20 (full-width, height 56), pills radius 999, progress ring stroke 14 round cap.
- Spacing: screen padding 24, card padding 20, stack gaps 16/12/8. Shadows: soft, y+8 blur 24, ink at 8% opacity — depth, never harsh borders.
- Iconography: SF Symbols, rounded/filled variants, tinted primary or amber.

## Motion (from reference video principles)
- Springs everywhere: response 0.45, damping 0.8. No linear tweens, no fade-only transitions.
- Counter card → detail: matchedGeometryEffect on ring + flag + title.
- Numbers count up/down when values change; ring sweeps with spring.
- Milo: idle bob (2.4s loop, ±4pt) + blink every 3–5s; concerned tilt 6° slower bob; celebrating bounce + squash-stretch once, milestones only.
- Haptics paired with motion: selection tick on quiz answers, success thump on trial start/milestone, warning pattern at limit thresholds. Optional soft sounds, respect silent mode.
- One decision per screen, max 4 options, one primary CTA pinned bottom.
- Reduce Motion: replace springs with crossfades, stop bobbing.

## Screens (copy + structure)
1. Welcome — Milo flying/idle large, headline "Never overstay. Never miscount.", sub "Milo counts your days in every country and warns you before limits bite.", CTA "Start counting". No signup, no skip.
2. Goal quiz — Milo speech bubble asks "What are we counting for?", 4 option cards with icons: Schengen 90/180, Tax residency, Visa & permit limits, Just curious. Animated progress bar top. Selecting ticks haptic + Milo reacts, auto-advances after 350ms.
3. Where + pain — detected country card (flag + name, change link), "How do you track days today?" Spreadsheet / In my head / I don't. Milo reaction line per answer (e.g. "In your head? Brave. Let's fix that.").
4. Insight — animated ring count vs limit from answers, leave-by date big, "I'll warn you 30, 7 and 3 days before." CTA "Keep Milo counting".
5. Paywall — ✕ top-left low contrast, Restore top-right. Headline "Keep Milo counting for you". 3 benefit rows (GPS auto-counting; alerts before every limit; exports for your accountant). Trial timeline vertical: Today full access free → Day 5 reminder → Day 7 $39.99/year unless cancelled. Plan cards: Yearly pre-selected, BEST VALUE badge, "$0.77/week"; Monthly $6.99/mo. CTA "Start free trial". Disclosure one line + Terms/Privacy links. Prices from StoreKit displayPrice.
6. Exit drawer (on ✕) — sheet: "Keep the free counter" — manual logging + 1 counter free forever, buttons Continue free / Back to trial.
7. Home — greeting + today + current country chip, Milo mood reflects nearest limit, counter cards (flag, rule name, days-left pill color-coded green/amber/red, progress bar, safe-until date), Add trip CTA. Locked Pro counters show lock + upgrade tap in free mode.
8. Counter detail — big ring days left, Milo plain-words rule explanation incl. counting method, leave-by date, earn-days-back (rolling), safe-stay calculator (entry date + length → valid/invalid with haptic), export button.
9. Timeline — trips grouped by country with day counts, add/edit/delete, instant recount animation. Calendar import stub disabled "coming soon".
10. Alerts + widget — toggles 30/7/3 days, widget preview card (nearest counter, days left, safe-until).
11. Export/settings — CSV + PDF share, manage subscription, restore, privacy on-device note, disclaimer "Daybound counts days; it is not tax or legal advice."

## Use-case personalisation
Schengen nomad / Tax expat / Visa holder / Curious traveller change quiz defaults, insight numbers, counter presets and Milo lines. Implement as profile presets, not separate flows.

## Empty/error states
Every empty state has Milo + one action. No naked spinners: named stages with Milo. Location denied → manual mode with Milo explanation, never a dead end.
