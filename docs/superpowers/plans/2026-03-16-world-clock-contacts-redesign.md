# World Clock Contacts Redesign Implementation Plan

> **For agentic workers:** REQUIRED: Use superpowers:subagent-driven-development (if subagents available) or superpowers:executing-plans to implement this plan. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Replace single-string city notes with structured contact shortcuts, refine home-list spacing, and show Beijing-relative offsets in custom city time zone selection.

**Architecture:** Introduce structured contact types in the shared library, migrate legacy note decoding into the new model, and keep the app UI thin by routing rendering and formatting through reusable helpers. Deliver the change in vertical slices so persistence, routing, and UI stay testable and reversible.

**Tech Stack:** Swift, SwiftUI, Swift Package Manager, XCTest

---

## Chunk 1: Shared Model Foundation

### Task 1: Add failing tests for structured contacts and settings

**Files:**
- Modify: `apple-world-clock/Tests/apple-world-clockTests/apple_world_clockTests.swift`

- [ ] **Step 1: Write the failing test**

```swift
func test_cityClock_decodesStructuredContacts() throws
func test_worldClockSettings_decodesContactDisplayStyle() throws
```

- [ ] **Step 2: Run test to verify it fails**

Run: `cd apple-world-clock && swift test --filter AppleWorldClockTests/test_cityClock_decodesStructuredContacts`
Expected: FAIL because `contacts` and `contactDisplayStyle` do not exist yet.

- [ ] **Step 3: Write minimal implementation**

Add:
- `ContactPlatform`
- `CityContact`
- `ContactDisplayStyle`
- `CityClock.contacts`
- `WorldClockSettings.contactDisplayStyle`

- [ ] **Step 4: Run test to verify it passes**

Run: `cd apple-world-clock && swift test --filter AppleWorldClockTests/test_cityClock_decodesStructuredContacts`
Expected: PASS

- [ ] **Step 5: Commit**

```bash
git add apple-world-clock/Tests/apple-world-clockTests/apple_world_clockTests.swift apple-world-clock/Sources/apple-world-clock/apple_world_clock.swift
git commit -m "feat: add structured world clock contacts"
```

### Task 2: Add legacy note migration tests

**Files:**
- Modify: `apple-world-clock/Tests/apple-world-clockTests/apple_world_clockTests.swift`
- Add: `apple-world-clock/Sources/apple-world-clock/WorldClockContacts.swift`

- [ ] **Step 1: Write the failing test**

```swift
func test_cityClock_migratesLegacyNoteFragmentsIntoContacts() throws
func test_cityClock_preservesUndecodableLegacyNoteLines() throws
```

- [ ] **Step 2: Run test to verify it fails**

Run: `cd apple-world-clock && swift test --filter AppleWorldClockTests/test_cityClock_migratesLegacyNoteFragmentsIntoContacts`
Expected: FAIL because legacy migration helpers do not exist.

- [ ] **Step 3: Write minimal implementation**

Implement note splitting and confident platform inference in `WorldClockContacts.swift`.

- [ ] **Step 4: Run test to verify it passes**

Run: `cd apple-world-clock && swift test --filter AppleWorldClockTests/test_cityClock_migratesLegacyNoteFragmentsIntoContacts`
Expected: PASS

- [ ] **Step 5: Commit**

```bash
git add apple-world-clock/Tests/apple-world-clockTests/apple_world_clockTests.swift apple-world-clock/Sources/apple-world-clock/WorldClockContacts.swift apple-world-clock/Sources/apple-world-clock/apple_world_clock.swift
git commit -m "feat: migrate legacy notes into structured contacts"
```

## Chunk 2: Routing and Formatting Helpers

### Task 3: Add failing routing tests for supported platforms

**Files:**
- Modify: `apple-world-clock/Tests/apple-world-clockTests/apple_world_clockTests.swift`
- Modify: `apple-world-clock/Sources/apple-world-clock/WorldClockContacts.swift`

- [ ] **Step 1: Write the failing test**

```swift
func test_contactPlatform_buildsLaunchURLForDiscord() throws
func test_contactPlatform_buildsLaunchURLForTelegramUsername() throws
func test_contactPlatform_buildsLaunchURLForWhatsAppPhone() throws
func test_contactPlatform_returnsNilForInvalidTargetWhenRequired() throws
```

- [ ] **Step 2: Run test to verify it fails**

Run: `cd apple-world-clock && swift test --filter AppleWorldClockTests/test_contactPlatform_buildsLaunchURLForTelegramUsername`
Expected: FAIL because structured router does not exist.

- [ ] **Step 3: Write minimal implementation**

Implement platform-specific URL generation and normalization in `WorldClockContacts.swift`.

- [ ] **Step 4: Run test to verify it passes**

Run: `cd apple-world-clock && swift test --filter AppleWorldClockTests/test_contactPlatform_buildsLaunchURLForTelegramUsername`
Expected: PASS

- [ ] **Step 5: Commit**

```bash
git add apple-world-clock/Tests/apple-world-clockTests/apple_world_clockTests.swift apple-world-clock/Sources/apple-world-clock/WorldClockContacts.swift
git commit -m "feat: add contact shortcut routing"
```

### Task 4: Add failing tests for Beijing-relative offsets

**Files:**
- Modify: `apple-world-clock/Tests/apple-world-clockTests/apple_world_clockTests.swift`
- Add: `apple-world-clock/Sources/apple-world-clock/WorldClockTimeZoneFormatting.swift`

- [ ] **Step 1: Write the failing test**

```swift
func test_beijingRelativeOffsetLabel_formatsNegativeOffset() throws
func test_beijingRelativeOffsetLabel_formatsPositiveOffset() throws
```

- [ ] **Step 2: Run test to verify it fails**

Run: `cd apple-world-clock && swift test --filter AppleWorldClockTests/test_beijingRelativeOffsetLabel_formatsNegativeOffset`
Expected: FAIL because helper does not exist.

- [ ] **Step 3: Write minimal implementation**

Implement a helper that compares the selected zone against `Asia/Shanghai` for the provided date.

- [ ] **Step 4: Run test to verify it passes**

Run: `cd apple-world-clock && swift test --filter AppleWorldClockTests/test_beijingRelativeOffsetLabel_formatsNegativeOffset`
Expected: PASS

- [ ] **Step 5: Commit**

```bash
git add apple-world-clock/Tests/apple-world-clockTests/apple_world_clockTests.swift apple-world-clock/Sources/apple-world-clock/WorldClockTimeZoneFormatting.swift
git commit -m "feat: add beijing-relative timezone labels"
```

## Chunk 3: View Model Behavior

### Task 5: Add failing tests for contact preview behavior

**Files:**
- Modify: `apple-world-clock/Tests/apple-world-clockTests/apple_world_clockTests.swift`
- Modify: `apple-world-clock/Sources/apple-world-clock/WorldClockModels.swift`

- [ ] **Step 1: Write the failing test**

```swift
func test_contactPreview_returnsFirstTwoContactsAndOverflowCount() throws
```

- [ ] **Step 2: Run test to verify it fails**

Run: `cd apple-world-clock && swift test --filter AppleWorldClockTests/test_contactPreview_returnsFirstTwoContactsAndOverflowCount`
Expected: FAIL because preview helper does not exist.

- [ ] **Step 3: Write minimal implementation**

Add a shared presentation helper for preview contacts and overflow count.

- [ ] **Step 4: Run test to verify it passes**

Run: `cd apple-world-clock && swift test --filter AppleWorldClockTests/test_contactPreview_returnsFirstTwoContactsAndOverflowCount`
Expected: PASS

- [ ] **Step 5: Commit**

```bash
git add apple-world-clock/Tests/apple-world-clockTests/apple_world_clockTests.swift apple-world-clock/Sources/apple-world-clock/WorldClockModels.swift
git commit -m "feat: add contact preview presentation helpers"
```

### Task 6: Add failing tests for contact CRUD in the app view model

**Files:**
- Modify: `apple-world-clock/Sources/WorldClockApp/WorldClockAppViewModel.swift`
- Modify: `apple-world-clock/Tests/apple-world-clockTests/apple_world_clockTests.swift`

- [ ] **Step 1: Write the failing test**

```swift
func test_viewModel_addsContactToMatchingCity() throws
func test_viewModel_removesContactFromMatchingCity() throws
```

- [ ] **Step 2: Run test to verify it fails**

Run: `cd apple-world-clock && swift test --filter AppleWorldClockTests/test_viewModel_addsContactToMatchingCity`
Expected: FAIL because contact CRUD API does not exist.

- [ ] **Step 3: Write minimal implementation**

Add methods for adding and removing contacts and updating display style settings.

- [ ] **Step 4: Run test to verify it passes**

Run: `cd apple-world-clock && swift test --filter AppleWorldClockTests/test_viewModel_addsContactToMatchingCity`
Expected: PASS

- [ ] **Step 5: Commit**

```bash
git add apple-world-clock/Tests/apple-world-clockTests/apple_world_clockTests.swift apple-world-clock/Sources/WorldClockApp/WorldClockAppViewModel.swift
git commit -m "feat: manage city contacts in app view model"
```

## Chunk 4: SwiftUI Integration

### Task 7: Rework the home list row UI

**Files:**
- Modify: `apple-world-clock/Sources/apple-world-clock/apple_world_clock.swift`
- Modify: `apple-world-clock/Sources/WorldClockApp/WorldClockRootView.swift`

- [ ] **Step 1: Write the failing test**

If view tests are impractical in this package, write a shared presentation test that proves the row receives the new contact preview content and display style.

- [ ] **Step 2: Run test to verify it fails**

Run: `cd apple-world-clock && swift test --filter AppleWorldClockTests/test_contactPreview_returnsFirstTwoContactsAndOverflowCount`
Expected: FAIL or remain missing until the presentation contract is in place.

- [ ] **Step 3: Write minimal implementation**

Update row layout to:
- add left inset
- show structured contact shortcuts
- respect display style
- keep large right-aligned time

- [ ] **Step 4: Run test to verify it passes**

Run: `cd apple-world-clock && swift test`
Expected: PASS

- [ ] **Step 5: Commit**

```bash
git add apple-world-clock/Sources/apple-world-clock/apple_world_clock.swift apple-world-clock/Sources/WorldClockApp/WorldClockRootView.swift
git commit -m "feat: redesign world clock home list contacts"
```

### Task 8: Replace note editing with structured contact editing

**Files:**
- Modify: `apple-world-clock/Sources/WorldClockApp/WorldClockRootView.swift`

- [ ] **Step 1: Write the failing test**

Add a model-level test if UI automation is unavailable:

```swift
func test_contactEditorDraft_createsStructuredContact() throws
```

- [ ] **Step 2: Run test to verify it fails**

Run: `cd apple-world-clock && swift test --filter AppleWorldClockTests/test_contactEditorDraft_createsStructuredContact`
Expected: FAIL because contact editor draft/helper does not exist.

- [ ] **Step 3: Write minimal implementation**

Replace:
- note editing sheet

With:
- contact list section
- add-contact sheet
- fixed app picker
- label field
- target field
- delete action

- [ ] **Step 4: Run test to verify it passes**

Run: `cd apple-world-clock && swift test`
Expected: PASS

- [ ] **Step 5: Commit**

```bash
git add apple-world-clock/Sources/WorldClockApp/WorldClockRootView.swift apple-world-clock/Tests/apple-world-clockTests/apple_world_clockTests.swift
git commit -m "feat: add structured contact editor"
```

### Task 9: Add display-style settings and Beijing-relative offset UI

**Files:**
- Modify: `apple-world-clock/Sources/WorldClockApp/WorldClockRootView.swift`
- Modify: `apple-world-clock/Sources/WorldClockApp/WorldClockAppViewModel.swift`
- Modify: `apple-world-clock/Sources/apple-world-clock/WorldClockTimeZoneFormatting.swift`

- [ ] **Step 1: Write the failing test**

```swift
func test_settings_persistsContactDisplayStyle() throws
```

- [ ] **Step 2: Run test to verify it fails**

Run: `cd apple-world-clock && swift test --filter AppleWorldClockTests/test_settings_persistsContactDisplayStyle`
Expected: FAIL because the UI path does not use the setting yet.

- [ ] **Step 3: Write minimal implementation**

Add:
- display-style picker in settings
- display-style persistence wiring
- Beijing-relative offset labels in custom city list and selected summary

- [ ] **Step 4: Run test to verify it passes**

Run: `cd apple-world-clock && swift test`
Expected: PASS

- [ ] **Step 5: Commit**

```bash
git add apple-world-clock/Sources/WorldClockApp/WorldClockRootView.swift apple-world-clock/Sources/WorldClockApp/WorldClockAppViewModel.swift apple-world-clock/Sources/apple-world-clock/WorldClockTimeZoneFormatting.swift apple-world-clock/Tests/apple-world-clockTests/apple_world_clockTests.swift
git commit -m "feat: add contact display settings and timezone offset labels"
```

## Chunk 5: Final Verification

### Task 10: Run full verification and document any platform caveats

**Files:**
- Modify: `apple-world-clock/README.md`

- [ ] **Step 1: Run package tests**

Run: `cd apple-world-clock && swift test`
Expected: PASS

- [ ] **Step 2: Run package build**

Run: `cd apple-world-clock && swift build`
Expected: PASS

- [ ] **Step 3: Update docs**

Document:
- structured contact support
- supported launch platforms
- legacy note migration behavior
- contact display style setting
- Beijing-relative offset labels

- [ ] **Step 4: Commit**

```bash
git add apple-world-clock/README.md
git commit -m "docs: update world clock contact redesign notes"
```

Plan complete and saved to `docs/superpowers/plans/2026-03-16-world-clock-contacts-redesign.md`. Ready to execute?
