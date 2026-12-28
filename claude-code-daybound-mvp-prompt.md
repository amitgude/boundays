# Claude Code prompt — Daybound MVP

Copy everything below the line into Claude Code on your Mac, in an empty folder.
Work milestone by milestone; after each, run the app in Simulator and show me.

**Assets:** put the `assets/` folder (Milo character sheet + 4 state PNGs: idle, concerned, celebrating, flying) into the project folder before starting, and tell Claude Code: "Milo reference images are in ./assets — match this character exactly."

---

You are building **Daybound**, an iOS app (SwiftUI, iOS 17+, SwiftData, StoreKit 2) that counts days spent in each country for visa limits and tax residency. No backend, no account, 100% on-device. I do NOT have an Apple Developer account yet — use a local StoreKit configuration file for all purchase testing, personal team signing, Simulator + my iPhone only.

## Product in one line
A migratory swallow named **Milo** counts your days in every country and warns you before you overstay or become tax resident. One honest price, correct per-rule counting, free floor.

## Design language (this matters as much as features — no AI slop, no stagnant screens)
- Warm handcrafted: rounded typography (SF Rounded), saturated but tasteful palette (sky blue primary, warm amber accent, soft off-white background), chunky rounded cards/buttons with subtle depth.
- Fluid motion everywhere: spring animations (response ~0.45, damping ~0.8), shared-element transitions (matchedGeometryEffect) when a counter card expands to detail, interruptible gestures, content follows the finger.
- Cross-modal feedback: every meaningful state change pairs motion + haptic (selection tick / success thump / warning pattern via UIFeedbackGenerator) + optional soft sound respecting silent mode. Define a small Feedback enum and use it consistently.
- Milo the swallow: reference images are in `./assets/` (milo-character-sheet.png + milo-idle/concerned/celebrating/flying.png). Match this character exactly: deep sky-blue back/wings, cream belly, rust-orange throat, amber scarf, forked tail, big dark eyes. Recreate him as layered SwiftUI shapes so he can animate (bob, blink, wing raise, squash-stretch); use the PNGs only as visual reference and for static spots (empty states, icon) if shape recreation falls short — flag which you used. State machine: idle (gentle bob, blink), calm, concerned (tilt, slower), celebrating (bounce + squash-stretch, rare: milestones only). Milo asks onboarding questions in speech bubbles, reacts to answers, mood on home reflects nearest limit. Vary his lines; never repeat canned encouragement.
- One decision per screen, max 4 options, one primary CTA.
- Respect Reduce Motion, Dynamic Type, VoiceOver labels for every Milo cue.

## User journey (build exactly this flow)
1. **Welcome** — Milo introduces himself, outcome headline "Never overstay. Never miscount.", Start button. No signup.
2. **Goal quiz** — What are you counting for? Schengen 90/180 / Tax residency / Visa & permit limits / Just curious. Progress bar animates.
3. **Where + pain** — detected country (CoreLocation, with manual picker fallback), "How do you track days today?" Spreadsheet / In my head / I don't. Milo reacts to the answer.
4. **Personalised insight** — animated ring showing their count vs limit (seed with their answers + a sample backfill prompt), leave-by date, warning promise (30/7/3 days).
5. **Paywall** — Milo headline "Keep Milo counting for you", 3 benefit lines, trial timeline (Today: full access free → Day 5: reminder → Day 7: $39.99/year unless cancelled), two plan cards (Yearly $39.99/yr pre-selected, badge BEST VALUE, "$0.77/week"; Monthly $6.99/mo), both 7-day free trial, full-width CTA "Start free trial", Restore top-right, ✕ top-left, one disclosure line + Terms/Privacy.
6. **Exit drawer** on ✕ — "Keep the free counter": manual logging + 1 counter free forever. Continue free / back to trial.
7. **Home dashboard** — Today + current country, Milo mood, counter cards (flag, rule name, days left pill, animated progress), safe-until date, Add trip CTA.
8. **Counter detail** — big ring days left, Milo explains the rule in plain words (incl. how days are counted), leave-by date, earn-days-back date (rolling rules), safe-stay calculator (pick entry date + stay length → valid/invalid), export.
9. **Timeline** — trips list by country with day counts, add/edit/delete trip (country picker, date range), instant recount with animation, import-from-calendar stub button (disabled, "coming soon" — do not fake it).
10. **Alerts + widget** — local notifications at 30/7/3 days before limit and on limit day; WidgetKit home-screen widget (nearest counter, days left, safe-until). Settings: manage subscription (StoreKit), restore, counting preferences, privacy (on-device explanation), support email, disclaimer "Daybound counts days; it is not tax or legal advice."

## Core logic (get this exactly right — write unit tests first)
Data model (SwiftData): `DayRecord(date, countryCode, source: gps/manual)`, `Trip(countryCode, startDate, endDate)`, `Counter(ruleID, countryCode, limit, windowDays, countingMode)`, `UserProfile(goal, homeCountry, isPro cached)`.
Counting modes: `arrivalAndDeparture` (both days count — Schengen), `overnightOnly`, `fullDaysOnly`. Presets v1:
- Schengen 90/180 rolling, arrival+departure, all Schengen countries as one zone.
- Tax 183 calendar year; Tax 183 rolling 365.
- US Substantial Presence: current year + 1/3 prior + 1/6 year before, threshold 183, min 31 days current year.
- ESTA 90 per visit; UAE residence 90/180; Thailand 60 per entry; UK SRT basic 183.
- Custom counter: user sets country, limit, window (rolling/calendar/per-visit), counting mode.
Engine functions (pure, tested): daysUsed(counter, on date), daysLeft, leaveByDate, earnBackDate (rolling), isStayValid(entry, length). Edge cases in tests: same-day border crossing counts in both countries (Schengen), leap year, rolling window expiry, per-visit reset, SPT weighting.
Auto-tracking: CoreLocation significant-change + visits; reverse-geocode to country, cache result; write one DayRecord per day; manual edits always override GPS. Explain Always permission with a Milo primer screen before the system prompt; app must fully work with While-Using + manual logging.
Free vs Pro: Free = manual logging, 1 counter, timeline. Pro = GPS auto-tracking, unlimited counters/presets, alerts, widget, CSV/PDF export. Gate with contextual paywall (same paywall view, headline adapts), never lock existing history.
Export: CSV of day records + PDF report (counter summary table + trip list) via share sheet.

## StoreKit (no developer account)
- `Daybound.storekit` config: subscription group "Daybound Pro", products `daybound.yearly` $39.99/yr and `daybound.monthly` $6.99/mo, both 7-day free trial introductory offer.
- StoreKit 2: Product.products, purchase, Transaction.currentEntitlements, restore, manage subscriptions sheet. Entitlement check on launch + transaction listener.
- Paywall prices read from Product.displayPrice — never hardcode in UI.

## Milestones (stop after each, build + run, summarise what to test)
M1. Project skeleton, design system (colors, type, buttons, cards, Feedback), Milo component with 4 states + animation playground screen.
M2. Counting engine + unit tests (all presets, edge cases above). No UI.
M3. Onboarding flow (welcome → quiz → where/pain → insight) with Milo reactions and springs.
M4. Paywall + exit drawer + StoreKit config + entitlement gating + free mode.
M5. Home dashboard + counter detail + safe-stay calculator.
M6. Timeline + add/edit trips + manual logging + recount animations.
M7. GPS auto-tracking + permission primer + notifications.
M8. Widget + CSV/PDF export + settings + polish pass (haptics audit, Reduce Motion, empty states with Milo).
M9. App icon (Milo mark), launch screen, screenshot-ready seed data mode (debug toggle), README with architecture + how to test purchases.

## Rules
- No third-party dependencies. No analytics SDKs. No network calls except reverse geocoding.
- Every screen must have an empty/loading/error state with Milo — no naked spinners, no dead ends.
- Commit after each milestone with a clear message. Keep files small and named by feature.
- If a rule's counting method is ambiguous, implement the documented method, show it in-app, and flag it in your summary — do not silently guess.
