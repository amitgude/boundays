# Daybound

Counts the days you spend in each country, for visa limits (Schengen 90/180, UK, ESTA…) and tax residency
(183 days and friends). SwiftUI, iOS 17+, 100% on-device: no account, no server, no analytics, no third-party
dependencies. The only network call is reverse-geocoding a GPS fix to a country, and only the country is stored.

Milo, a swallow in a scarf, is the guide. The UI follows `wireframe/` (`DESIGN-SPEC.md` + the HTML prototype).

## Build and run

```sh
brew install xcodegen          # once
xcodegen generate              # project.yml -> Daybound.xcodeproj (re-run after adding files)
open Daybound.xcodeproj        # run the Daybound scheme on an iPhone simulator or your own iPhone
```

Needs Xcode 26+. Signing is a personal team; no paid Apple Developer account is required.
The widget uses the App Group `group.app.daybound.Daybound`. On a real device a free team may need you to
re-sign it under your own prefix (change it in `project.yml`, `WidgetPayload.appGroup`).

### Tests

```sh
xcodebuild -project Daybound.xcodeproj -scheme Daybound \
  -destination 'platform=iOS Simulator,name=iPhone 17 Pro' test
```

The counting engine, trip stitching, alert planner, report builder and entitlement rules are covered by unit tests.

### Testing purchases (no Apple account)

Purchases run against the local `Daybound/Store/Daybound.storekit` file (`daybound.yearly` $39.99, `daybound.monthly`
$6.99, both with a 7-day free trial). The scheme's *Run* and *Test* actions already point at it, so:

1. Open the project **in Xcode** and press Run. Launching with `xcrun simctl launch` skips the StoreKit configuration.
2. Go through onboarding to the paywall, buy, and check Pro unlocks (extra counters, alerts, widget, export).
3. Use *Debug > StoreKit > Manage Transactions* in Xcode to refund, expire or fast-forward the trial.

`ProStoreTests` needs a real StoreKit session and is skipped when none is available (e.g. headless runs).

### Debug launch arguments (DEBUG builds only)

| Argument | Effect |
| --- | --- |
| `-seedDemo` | Seeds the wireframe's Schengen persona once and skips onboarding |
| `-pro` | Forces Pro on every launch |
| `-mockStore` | Shows mock plans without StoreKit |
| `-playground` | Opens the Milo / design-system playground |

Settings (Export tab) also has a *Developer* card that replaces all data with the demo persona for screenshots.

## Architecture

```
Daybound/
  Engine/       pure counting logic: Day, rules/presets, CountingEngine, StayBuilder, snapshots, trip impact
  Models/       SwiftData: Counter, Trip, DayRecord (GPS/manual per-day), UserProfile
  Store/        StoreKit 2 (ProStore), entitlement rules, local .storekit config
  Shell/        tabs, LiveData (one live recount for every screen), WidgetBridge
  Home/ Detail/ Counters/ Trips/ Alerts/ Export/ Paywall/ Onboarding/   feature screens
  Tracking/     CoreLocation auto-tracking, country resolver, Milo permission primer
  DesignSystem/ Milo/ Components/                                        tokens, Milo drawing, shared views
DayboundWidget/ WidgetKit extension; compiles the same engine files and reads counters via the App Group
```

* All counting is on `Day` values (calendar dates, no time zones), so DST and travel can't shift a count.
* Manual trips always beat GPS-detected days. `StayBuilder` merges both into the stays the engine counts.
* One `LiveData` value feeds every screen, so editing a trip recounts everything at once.
* The widget doesn't receive finished numbers; it gets counters + stays and runs the engine itself, so it is right
  at midnight without the app running.

## Counting choices to know about

Rules are ambiguous in places. These are implemented as documented, shown in the app, and easy to change:

* An ongoing stay counts today. Arrival and departure days both count unless a counter says otherwise (Settings > *How days are counted*).
* Safe-stay length is calendar days present. Leave-by assumes you stay put.
* Schengen: Croatia from 1 Jan 2023, Bulgaria and Romania from 1 Jan 2025. **Verify before relying on earlier days.**
* ESTA counts per visit and bridges Canada/Mexico trips. UK SRT counts midnights.
* Tax counters count per calendar year.

Daybound counts days; it is not tax or legal advice.
