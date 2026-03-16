# World Clock Contacts Redesign

**Date:** 2026-03-16

## Goal

Upgrade the world clock app from a single free-form note per city to structured contact shortcuts that can launch messaging apps directly, while also refining the home list spacing to better match Apple Clock and exposing each time zone's live offset relative to Beijing time in custom city creation.

## Current Context

The current implementation stores a single optional `note` string on `CityClock`, detects an app heuristically from that string, and renders the note as plain text in the home list. This creates three problems:

- The UI cannot reliably show multiple contact shortcuts for one city.
- App routing depends on typo-prone free-form input.
- Home list spacing is tighter than the Apple Clock reference and the note text is visually cramped.

## Requirements

- Home list content should keep more left-side breathing room, closer to Apple Clock.
- A city must support multiple contact shortcuts.
- Adding a contact shortcut should use a fixed app picker instead of requiring the user to type app names.
- Supported apps for this redesign are `Discord`, `WhatsApp`, `WeChat`, `Telegram`, and `VK`.
- Contact shortcuts should launch the app directly when tapped.
- Contact shortcuts should be tappable from both the home list and the city detail view.
- The detail view should show shortcuts on separate lines, with no extra "open app" button text.
- Settings should control how contact shortcuts render: `text`, `icon`, or `icon + text`.
- Custom city time zone picking should display the live offset relative to Beijing time, including DST-aware changes.
- Existing saved note data must remain readable and should migrate into the new structure without silently discarding content.

## Recommended Approach

Introduce a first-class structured contact model and keep legacy note decoding only as a migration path. This provides predictable rendering, stable app routing, and room for future enhancements without repeatedly parsing display text.

## Data Model

### New Types

- `ContactPlatform`
  - Enum with cases: `discord`, `whatsapp`, `wechat`, `telegram`, `vk`
  - Stores display name, SF Symbol name, and URL-building logic
- `CityContact`
  - Fields:
    - `id: UUID`
    - `label: String`
    - `platform: ContactPlatform`
    - `target: String`
    - `sortOrder: Int`
- `ContactDisplayStyle`
  - Enum with cases: `text`, `icon`, `iconAndText`

### Updated Models

- `CityClock`
  - Replace `note: String?` with `contacts: [CityContact]`
  - Add custom decoding to preserve compatibility with old saved payloads that still contain `note`
- `WorldClockSettings`
  - Add `contactDisplayStyle: ContactDisplayStyle`

## Persistence and Migration

### Backward Compatibility

`CityClock` should decode both formats:

- New payload: `contacts`
- Legacy payload: `note`

If `contacts` exists, it wins. If only `note` exists:

- Split by separators: `,` `，` `;` `；` `|` and newline
- Trim whitespace
- Drop empty fragments
- Convert fragments into migration contacts

### Migration Heuristic

For legacy note fragments:

- Try to infer the platform from prefixes or keywords such as `discord:`, `tg`, `wechat`, `wa`, `vk`
- If no reliable platform is detected, keep the fragment as a `Discord` placeholder is not acceptable because it changes behavior unexpectedly
- Instead, preserve the fragment in a lightweight `legacy` migration path until the user edits it, or map only confidently detected fragments and keep undecodable fragments as non-clickable legacy text in detail view

### Final Recommendation

To avoid behavior surprises, add a `legacyNoteLines: [String]` computed migration result during decoding only for undecodable fragments. They remain visible but not tappable until edited into a structured contact. Structured contacts are the only tappable items.

## Routing

Each `ContactPlatform` should know how to build a launch URL from the saved target.

Expected first-pass schemes:

- `discord` -> `discord://`
- `whatsapp` -> `whatsapp://send?phone=...` or `whatsapp://send?text=...` depending on target shape
- `wechat` -> `weixin://`
- `telegram` -> `tg://resolve?domain=...` when target looks like a username, otherwise `tg://`
- `vk` -> `vk://`

Routing should be encapsulated in a new structured router instead of the current free-form `NoteAppRouter.detect(from:)`.

## UI Design

### Home List

- Increase left-side insets so city metadata no longer hugs the edge.
- Keep the existing large time treatment on the right.
- Left column hierarchy:
  - Day relation and offset line
  - Country
  - City
  - Contact shortcut area
- Contact area should render at most two structured shortcuts per city.
- If more shortcuts exist, show a subdued overflow indicator such as `+2`.
- Shortcut text itself is the tap target.
- Display respects `contactDisplayStyle`.

### Detail View

- Show all structured shortcuts as separate rows.
- Each row itself is tappable.
- Do not show helper text like "Open App".
- Legacy undecodable lines, if any, should render separately as plain secondary text until edited.

### Settings

- Add a picker for contact shortcut display style:
  - Text
  - Icon
  - Icon + Text

### Contact Editing

- Replace the free-form note editor with a structured contact editor.
- User flow:
  - Add contact
  - Choose app from a fixed picker
  - Enter label
  - Enter target
  - Save
- Existing contacts can be deleted and reordered later if needed; for this iteration, add and delete support is sufficient.

### Custom City Time Zone Picker

- Keep searchable time zone selection.
- Each row should show:
  - Time zone identifier
  - Relative offset from Beijing time, computed for `Date()`
- The selected zone summary should also show the same Beijing-relative offset.

## Testing Strategy

Use TDD for each behavior change.

### Model and Persistence Tests

- Decode a new-format city with structured contacts.
- Decode a legacy city with a single `note` string and migrate valid fragments into contacts.
- Preserve undecodable legacy fragments as non-clickable legacy lines.
- Encode and decode `WorldClockSettings.contactDisplayStyle`.

### Routing Tests

- Generate expected URLs for each supported platform.
- Verify username/phone normalization for Telegram and WhatsApp.
- Verify invalid targets do not produce malformed URLs.

### View Model / Presentation Tests

- Home list contact preview returns at most two structured shortcuts.
- Overflow count is correct.
- Beijing-relative offset formatting is correct for representative zones.

## File Impact

### Library

- Modify `apple-world-clock/Sources/apple-world-clock/apple_world_clock.swift`
  - Move or slim existing core models and legacy router code
- Modify `apple-world-clock/Sources/apple-world-clock/WorldClockModels.swift`
  - Extend snapshots/presentation helpers if needed
- Add `apple-world-clock/Sources/apple-world-clock/WorldClockContacts.swift`
  - Contact platform, contact model, structured routing, migration helpers
- Add `apple-world-clock/Sources/apple-world-clock/WorldClockTimeZoneFormatting.swift`
  - Beijing-relative offset helpers

### App

- Modify `apple-world-clock/Sources/WorldClockApp/WorldClockRootView.swift`
  - Home list spacing
  - Structured shortcut rendering
  - Replace note editor flow with contact management UI
- Modify `apple-world-clock/Sources/WorldClockApp/WorldClockAppViewModel.swift`
  - Contact CRUD
  - Settings updates for contact display style

### Tests

- Modify `apple-world-clock/Tests/apple-world-clockTests/apple_world_clockTests.swift`
- Add focused tests if splitting the current large test file becomes clearer

## Risks

- Deep-link formats vary by platform and some apps may not support entity-specific launch targets consistently.
- Legacy note migration can only be reliable when the text already implies a platform.
- The app currently keeps a lot of UI in `WorldClockRootView.swift`; targeted extraction may be needed to keep this change understandable.

## Out of Scope

- Full contact reordering UI
- Per-contact icons from brand assets
- Contact validation against remote platform APIs
- Automatic repair of ambiguous legacy note strings
