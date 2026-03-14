# Apple World Clock App

This folder now contains a complete Swift Package app setup:

- Library target: `apple-world-clock`
- Executable app target: `WorldClockApp` (SwiftUI)

## What is implemented

- `CityClock` with display format: `国家中文 - CityEnglish`
- `ClockEngine.offsetLabel(hours:)` for labels like `-12HRS` and `+3HRS`
- `ClockEngine.dayRelationLabel(...)` for `Yesterday / Today / Tomorrow`
- `AwakeWindow` with overnight range support (example: `09:00 -> 01:00`)
- `ClockEngine.contactSuitability(...)` with:
  - `.best`
  - `.okay`
  - `.avoid`
- `WorldClockSummary` for shared-awake counts and top cities
- `WorldClockWidgetBuilder` data model for widget entry generation
- SwiftUI library views:
  - `CityClockRowView`
  - `WorldClockHomeView`
- App target (`Sources/WorldClockApp`):
  - `@main` entry
  - Home list UI (Apple World Clock style)
  - Add city sheet (search + city catalog)
  - Swipe delete
  - Awake-rule settings
  - JSON persistence to Application Support
  - Auto refresh every 30s

## Build

```bash
cd apple-world-clock
swift build
```

## Run in Xcode (recommended)

1. Open Xcode.
2. Choose `File -> Open...`.
3. Select `/Users/second/Documents/New project/apple-world-clock/Package.swift`.
4. Run the `WorldClockApp` scheme (macOS app).
5. For iPhone app + real Widget extension, create a new iOS/macOS App project and add this package as a local dependency.

## Generated full Xcode project (App + Widget)

I generated a complete project at:

- `/Users/second/Documents/New project/apple-world-clock/WorldClockProduct/WorldClockProduct.xcodeproj`

Targets inside:

- `WorldClockiOS` (iPhone app)
- `WorldClockmacOS` (Mac app)
- `WorldClockWidgetExtension` (iOS Widget)

If Xcode shows missing iOS destination/runtime:

1. Open Xcode -> Settings -> Components
2. Install the required iOS platform/runtime (for your Xcode version)
3. Reopen the project and build again

## Notes about tests in this CLI environment

The current CLI Swift toolchain in this environment can compile the package, but test modules (`Testing`/`XCTest`) are unavailable in this sandbox runtime.  
When opening in Xcode on your machine, you can add/execute unit tests there.
