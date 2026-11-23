# Noir Shell - PRD

> **Status:** draft
> **Created:** 2026-11-23
> **Updated:** 2026-11-23
> **Related documents:** BRIEF.md, MVP-SCOPE.md

---

> **Contract with `/rpi kickoff`:** each feature uses an `F1..Fn` ID and a `P0`/`P1`/`P2` priority. Priorities match `MVP-SCOPE.md`.

## Overview

### Vision

Noir Shell is a small, clean, themeable Wayland shell that fits the maintainer's Umbriel desktop workflow.

### Problem Statement

The maintainer used Noctalia v4 and preferred its interface. After moving to v5, he did not adapt to the imposed interface and did not like the result of trying to make it resemble v4. The mismatch concerns personal interface fit, not a missing feature in the Wayland shell ecosystem.

Noctalia, Dux Shell, and Mandara already provide substantial shell functionality. Noir Shell does not need to reproduce their feature sets. It will test whether a narrower set of familiar surfaces, implemented with a visual system the maintainer controls, works better for his own daily setup.

The first target is the maintainer's Umbriel session. He will keep Noctalia available while validating Noir Shell surface by surface. Compatibility with exact protocols and services remains unverified until tested on that setup.

### Goals

| # | Goal | How to measure |
|---|------|----------------|
| G1 | Provide the agreed shell surfaces for the maintainer's normal Umbriel session | P0 acceptance checklist passes on the real setup |
| G2 | Let users theme every MVP surface with complete JSON variants | Apply Noir and user-selected light/dark files across all surfaces |
| G3 | Preserve a small initial runtime and scope | One Quickshell process; no launcher or broad plugin framework in MVP |

### Non-Goals

- Match Noctalia's feature breadth: the product solves a personal interface-fit problem.
- Support multiple compositors in the first version: Umbriel is the sole initial target.
- Include a launcher in the MVP: Noir Launcher is planned as the first later plugin.
- Add calendar event sources: the requested initial calendar has no events.
- Build a general-purpose plugin ecosystem before core surfaces stabilize: extension needs are not yet validated.
- Ship a Rust renderer or separate backend service: Quickshell/QML in one process is the selected initial architecture.
- Promise external adoption or monetization: personal daily use is sufficient success.

### Invariants

| ID | Invariant | Why it holds |
|----|-----------|--------------|
| INV1 | Umbriel is the only supported compositor target until the user approves a later expansion. | Keeps implementation and validation tied to the real setup. |
| INV2 | MVP surfaces run in one Quickshell process. | Preserves the user's selected initial runtime shape. |
| INV3 | Theme colors come from the active JSON variant, never component-specific hard-coded colors. | Makes complete user palettes possible across surfaces. |
| INV4 | A failed theme load leaves the last valid theme active. | Protects the running shell from malformed user files. |
| INV5 | The MVP does not include a launcher or general plugin framework. | Keeps the first slice focused; Noir Launcher will validate future extension needs. |
| INV6 | Each Wi-Fi, Bluetooth, and audio indicator opens its own anchored panel. | Preserves the selected interaction model and avoids a combined control center. |
| INV7 | Every surface is manually validated on the maintainer's Umbriel setup during development. | Generic Wayland support does not prove the required compositor integration. |

### Not claimed

- This PRD does not claim that every required Umbriel protocol is available in Quickshell.
- This PRD does not claim a performance budget; measurements are baseline pending.
- This PRD does not claim trademark availability for Noir Shell.
- This PRD does not claim demand or adoption beyond the maintainer's own use.
- This PRD does not settle exact bar item order or icon library; the design and implementation spike will decide these details.

---

## User Personas

### Persona 1: Fernando - maintainer and daily Umbriel user

| Field | Value |
|-------|-------|
| Context | Uses his Wayland desktop for daily software work |
| Technical level | Software engineer, comfortable configuring and building Linux software |
| Job to be done | Use a clean shell with the bar and essential controls he needs |
| Current frustration | Noctalia v5 did not fit the interface he preferred in v4 after an unsuccessful customization attempt |
| Defines success as | The MVP surfaces are comfortable in normal Umbriel use and do not require Noctalia for those surfaces |
| Expected usage frequency | Daily desktop sessions |

### Persona 2: Other Wayland users (post-MVP)

Potential open-source users may evaluate or adapt Noir Shell after the maintainer's Umbriel setup works. Their needs and support requirements are not yet validated and are out of the MVP.

## User Stories

### Fernando

**US-001**: As Fernando, I want a bottom bar on my active monitors so that I can reach shell indicators without losing application space.

- **Priority:** P0
- **Feature:** F1
- **Acceptance criteria:**
  - [ ] The bar appears at the bottom of every active Umbriel monitor.
  - [ ] The bar reserves its configured height through the supported layer-shell mechanism.
  - [ ] Noctalia can remain available during development while Noir Shell is started manually.

**US-002**: As Fernando, I want separate Wi-Fi, Bluetooth, and audio panels so that I can change each system setting from its own indicator.

- **Priority:** P0
- **Feature:** F2
- **Acceptance criteria:**
  - [ ] Each indicator opens its own panel anchored to that item.
  - [ ] Panels open upward from the bottom bar when monitor geometry allows.
  - [ ] Panel failures do not prevent unrelated shell surfaces from working.

**US-003**: As Fernando, I want a date, time, and monthly calendar so that I can check the day from the bar.

- **Priority:** P0
- **Feature:** F3
- **Acceptance criteria:**
  - [ ] The bar shows localized date and time.
  - [ ] Activating the clock opens a monthly calendar.
  - [ ] The calendar does not load or display events.

**US-004**: As Fernando, I want notification dismissal and destination actions so that I can clear messages or open their source.

- **Priority:** P0
- **Feature:** F4
- **Acceptance criteria:**
  - [ ] Each notification has a dismiss action.
  - [ ] Activating the message opens its associated destination when one is provided.
  - [ ] Timed notifications honor the application timeout; persistent items remain until opened or dismissed.

**US-005**: As Fernando, I want complete editable theme variants so that I can change the colors of every bar and panel surface.

- **Priority:** P0
- **Feature:** F5
- **Acceptance criteria:**
  - [ ] Each JSON file defines one complete semantic theme variant.
  - [ ] Dark and light variants are supported without an application-level mode restriction.
  - [ ] Applying a valid theme changes all MVP surfaces immediately and persists after restart.
  - [ ] Invalid JSON or a missing required token leaves the current theme active and shows an actionable error.
  - [ ] Low contrast is reported as a warning and does not prevent applying the file.

**US-006**: As Fernando, I want Noir Shell to start with my Umbriel session after validation so that the shell is ready for daily use.

- **Priority:** P0
- **Feature:** F6
- **Acceptance criteria:**
  - [ ] Development startup remains manual until core surfaces stabilize.
  - [ ] The final MVP has a documented and validated Umbriel startup integration.

**US-007**: As Fernando, I want workspace controls and familiar status items so that the bar can replace the indicators I use today.

- **Priority:** P1
- **Feature:** F7, F8
- **Acceptance criteria:**
  - [ ] Workspace support is included only if the Umbriel integration is reliable.
  - [ ] Optional indicators can be removed without affecting P0 surfaces.

**US-008**: As Fernando, I want a warning for low-contrast theme colors so that I can make an informed choice.

- **Priority:** P2
- **Feature:** F9
- **Acceptance criteria:**
  - [ ] The warning identifies the affected semantic color pair when detectable.
  - [ ] The user can still apply the theme.

## Features

> Format required by kickoff: `### F{n}: {Name}` with a priority line.

### F1: Bottom bar and monitor reservation

- **Priority:** P0
- **Persona:** Fernando
- **Depends on:** Umbriel layer-shell support
- **User stories:** US-001

**Description**

Show the shell's persistent bar at the bottom of each active monitor and reserve its configured height.

**Functional requirements**

| # | Requirement |
|---|-------------|
| F1.1 | WHEN an Umbriel monitor becomes active THEN the system SHALL show the bar at the bottom edge of that monitor. |
| F1.2 | WHEN the bar is visible THEN the system SHALL reserve its configured height through the supported exclusive-zone protocol. |
| F1.3 | WHEN development starts THEN the system SHALL allow manual launch alongside Noctalia. |

**Acceptance criteria**

- [ ] Bar placement and reserved height are verified on every active monitor in the maintainer's setup.
- [ ] Bar appearance and removal do not cover or permanently displace application content.

**Out of scope for this feature**

- Autostart during early development: manual startup reduces integration risk while surfaces are changing.
- Other compositors: the MVP targets Umbriel only.

### F2: Contextual system control panels

- **Priority:** P0
- **Persona:** Fernando
- **Depends on:** F1, available local network, Bluetooth, and audio services
- **User stories:** US-002

**Description**

Open one panel from each Wi-Fi, Bluetooth, or audio indicator. The Wi-Fi panel supports radio toggle and network selection/connection. The Bluetooth panel supports radio toggle and connecting or disconnecting paired devices. The audio panel supports volume adjustment and mute.

**Functional requirements**

| # | Requirement |
|---|-------------|
| F2.1 | WHEN the Wi-Fi indicator is activated THEN the system SHALL open its anchored panel with radio state and available network selection. |
| F2.2 | WHEN a network is selected THEN the system SHALL request connection through the available local service and show the result. |
| F2.3 | WHEN the Bluetooth indicator is activated THEN the system SHALL open its anchored panel with radio state and paired-device controls. |
| F2.4 | WHEN a paired device action is selected THEN the system SHALL request the connect or disconnect operation and show the result. |
| F2.5 | WHEN the audio indicator is activated THEN the system SHALL open its anchored panel with volume and mute controls. |
| F2.6 | WHEN a service is unavailable THEN the system SHALL keep other shell surfaces available and show an actionable unavailable state. |

**Acceptance criteria**

- [ ] Each control opens a distinct panel anchored to its indicator.
- [ ] Panels open above the bottom bar when monitor geometry allows.
- [ ] Radio, connection, volume, and mute state reflect the service response.
- [ ] Pairing new Bluetooth devices is not required.

**Out of scope for this feature**

- Advanced Bluetooth pairing: the MVP only needs controls for paired devices.
- A single combined control center: the user chose individual contextual panels.

### F3: Date, time, and calendar

- **Priority:** P0
- **Persona:** Fernando
- **Depends on:** F1
- **User stories:** US-003

**Description**

Show the current date and time in the bar. Activating the clock opens a monthly calendar without event integration.

**Functional requirements**

| # | Requirement |
|---|-------------|
| F3.1 | WHEN the bar is visible THEN the system SHALL show date and time using the desktop locale and time zone. |
| F3.2 | WHEN the clock is activated THEN the system SHALL open the current month calendar anchored to the clock. |
| F3.3 | WHEN a month navigation action is used THEN the system SHALL display the selected month and preserve keyboard access. |

**Acceptance criteria**

- [ ] Date and time update without requiring shell restart.
- [ ] Calendar navigation supports keyboard and pointer input.
- [ ] No events or external calendar data appear.

**Out of scope for this feature**

- Event integration: explicitly deferred by the user.

### F4: Desktop notifications

- **Priority:** P0
- **Persona:** Fernando
- **Depends on:** F1, D-Bus notification service access
- **User stories:** US-004

**Description**

Display notifications with a dismiss action and an action on the message body that opens its associated destination. Honor application timeout metadata. Persistent notifications remain until opened or dismissed.

**Functional requirements**

| # | Requirement |
|---|-------------|
| F4.1 | WHEN a notification arrives THEN the system SHALL display its title and message content. |
| F4.2 | WHEN the dismiss button is activated THEN the system SHALL dismiss that notification. |
| F4.3 | WHEN the notification body is activated THEN the system SHALL invoke its associated destination action when one is provided. |
| F4.4 | WHEN a notification specifies a timeout THEN the system SHALL honor it. |
| F4.5 | WHEN a notification is persistent THEN the system SHALL retain it until the user opens or dismisses it. |

**Acceptance criteria**

- [ ] A test notification can be displayed while Noctalia remains available for other surfaces.
- [ ] Dismiss and destination actions work independently by keyboard and pointer.
- [ ] Real D-Bus ownership is tested with Noctalia stopped and restored afterward because it currently owns `org.freedesktop.Notifications`.

**Out of scope for this feature**

- Extra application action buttons: the MVP only requires dismiss and destination actions.

### F5: JSON theme variants

- **Priority:** P0
- **Persona:** Fernando
- **Depends on:** none
- **User stories:** US-005

**Description**

Load one complete semantic palette from each JSON theme file in `$XDG_CONFIG_HOME/noirshell/themes`. The default theme label is Noir. Users may add dark or light variants; each selected file defines all bar and panel background and text roles.

**Functional requirements**

| # | Requirement |
|---|-------------|
| F5.1 | WHEN the shell starts THEN the system SHALL load the selected complete JSON theme variant or use the default Noir variant. |
| F5.2 | WHEN a valid variant is selected THEN the system SHALL apply its semantic colors to every shell surface immediately. |
| F5.3 | WHEN a valid variant is applied THEN the system SHALL persist the selection across sessions. |
| F5.4 | WHEN a theme file is invalid or incomplete THEN the system SHALL keep the current theme active and show an actionable error. |
| F5.5 | WHEN a theme has low contrast THEN the system SHALL warn the user but allow application. |
| F5.6 | WHEN a theme file is read THEN the system SHALL use the configured XDG path and validate its data before applying it. |

**Acceptance criteria**

- [ ] Noir, a user-selected light theme, and one additional palette apply across every MVP surface.
- [ ] The selected theme remains active after restart.
- [ ] Invalid theme files do not partially update the current palette.
- [ ] No runtime surface has a component-specific hard-coded palette.

**Out of scope for this feature**

- Built-in theme editor: direct JSON files are sufficient for the MVP.
- Bundling every popular theme: the user can add variants as files.

### F6: Umbriel startup integration

- **Priority:** P0
- **Persona:** Fernando
- **Depends on:** F1-F5 stabilized
- **User stories:** US-006

**Description**

Document and validate how Noir Shell starts in the maintainer's Umbriel session. Manual launch remains the development workflow until the P0 surfaces are stable.

**Functional requirements**

| # | Requirement |
|---|-------------|
| F6.1 | WHEN core surfaces are under development THEN the system SHALL support manual startup without replacing the current shell. |
| F6.2 | WHEN the P0 surfaces are stable THEN the project SHALL provide a documented Umbriel startup integration. |

**Acceptance criteria**

- [ ] Manual start and stop behavior is documented.
- [ ] Startup integration is validated in the actual Umbriel session after core surface tests pass.

**Out of scope for this feature**

- Generic startup integration for other compositors: only Umbriel is in scope.

### F7: Workspace integration

- **Priority:** P1
- **Persona:** Fernando
- **Depends on:** F1 and reliable Umbriel workspace protocol support
- **User stories:** US-007

**Description**

Show and switch workspaces only if the exact Umbriel and Quickshell integration is reliable.

**Functional requirements**

| # | Requirement |
|---|-------------|
| F7.1 | WHEN workspace data is available through a verified integration THEN the system SHALL show the active workspace and provide supported switching actions. |
| F7.2 | WHEN workspace integration is unavailable THEN the system SHALL omit the optional control without affecting P0 surfaces. |

**Acceptance criteria**

- [ ] The technical spike records the protocol/API evidence before implementation.
- [ ] Workspace support can be omitted without blocking MVP completion.

### F8: Optional bar indicators

- **Priority:** P1
- **Persona:** Fernando
- **Depends on:** F1 and available desktop services
- **User stories:** US-007

**Description**

Add media, system tray, battery, session menu, and other familiar indicators only when they are needed for the maintainer's workflow and have reliable service integration.

**Functional requirements**

| # | Requirement |
|---|-------------|
| F8.1 | WHEN an optional service is available and the indicator is selected for inclusion THEN the system SHALL expose its status in the bar. |
| F8.2 | WHEN an optional service is unavailable THEN the system SHALL omit or clearly mark its indicator without affecting P0 behavior. |

**Acceptance criteria**

- [ ] Each included indicator has a documented reason and a manual Umbriel validation.
- [ ] P0 requirements remain unchanged if an optional indicator is removed.

### F9: Theme contrast diagnostics

- **Priority:** P2
- **Persona:** Fernando
- **Depends on:** F5
- **User stories:** US-008

**Description**

Identify low-contrast semantic token pairs and explain the warning while allowing the user to apply the chosen theme.

**Functional requirements**

| # | Requirement |
|---|-------------|
| F9.1 | WHEN a measurable semantic pair falls below the documented contrast target THEN the system SHALL display a warning naming the affected tokens. |
| F9.2 | WHEN the warning is displayed THEN the system SHALL allow the user to keep applying the theme. |

**Acceptance criteria**

- [ ] Known low-contrast test colors produce a warning.
- [ ] The warning does not block theme application.

### F10: User-added theme palette examples

- **Priority:** P2
- **Persona:** Fernando
- **Depends on:** F5
- **User stories:** US-005

**Description**

Validate extensibility by adding user-provided theme examples such as Dracula and Catppuccin. These are palette examples, not mandatory application modes.

**Functional requirements**

| # | Requirement |
|---|-------------|
| F10.1 | WHEN a user adds a valid theme file THEN the system SHALL expose that variant through the theme selection mechanism. |
| F10.2 | WHEN a theme example is provided THEN the system SHALL allow a dark or light palette according to that file's content. |

**Acceptance criteria**

- [ ] At least one Dracula or Catppuccin palette can be loaded as a complete theme variant.
- [ ] Theme darkness is determined by the palette file, not by the theme's brand name.

## Technical Stack

| Layer | Technology | Version | Justification |
|-------|------------|---------|---------------|
| Shell framework | Quickshell | Verify during implementation | User selected QML/Quickshell for rapid Wayland surface development |
| Language | QML | Qt version to verify | Defines shell surfaces and interactions |
| Theme data | JSON | Standard JSON | One inspectable complete palette per variant |
| Compositor | Umbriel | Installed version to record during implementation | Sole initial target and real test environment |
| Process architecture | Single process | N/A | Explicitly selected for the initial shell |

**Versions verified on:** 2026-11-23 for project research only; exact installed versions and protocol support must be recorded during the implementation spike.

Quickshell compatibility with the user's exact Umbriel build, its layer-shell behavior, workspace protocol access, D-Bus notification ownership, and service APIs remain risks until tested locally. See `RESEARCH.md`.

### What NOT to use

- A custom Rust rendering stack: too much UI and protocol work for the first personal MVP.
- A separate Go backend daemon: no service boundary is required by the initial scope.
- A general cross-compositor adapter framework: only Umbriel is supported initially.
- Web CSS as the QML styling system: QML components consume semantic palette data through QML bindings, not browser CSS.

## Data Models

### ThemeVariant

| Field | Type | Required | Description |
|-------|------|----------|-------------|
| name | string | yes | User-facing theme name |
| variant | string | yes | User-defined variant label, such as dark or light |
| surface | object | yes | Complete semantic surface colors |
| text | object | yes | Primary, muted, and faint text colors |
| accent | object | yes | Primary, on-primary, and state colors |
| ansi | object | optional | Optional terminal palette values; not required by shell surfaces |

**Access rules:** Read local theme files from `$XDG_CONFIG_HOME/noirshell/themes`. The user owns and edits these files. Validate before applying. Never execute content from a theme file.

### NotificationView

| Field | Type | Required | Description |
|-------|------|----------|-------------|
| application | string | no | Source application label |
| summary | string | yes | Notification title |
| body | string | no | Notification message |
| timeout | integer | no | Application-provided timeout; persistent notifications have no expiry |
| destinationAction | action | no | Action that opens the associated destination |

**Access rules:** Receive notifications through the local desktop notification service. Invoke only the action provided by that notification protocol. Do not invent an application-specific command fallback.

## User Flows

### Flow 1: Start the shell and use core controls

1. Start Noir Shell manually in the Umbriel development session.
2. Confirm the bottom bar appears on each active monitor and reserves space.
3. Activate Wi-Fi, Bluetooth, or audio independently.
4. Change an available setting and observe service feedback.
5. Open the clock, inspect the month, and navigate using keyboard or pointer.

**Unhappy path:** If an integration service or protocol is unavailable, show an actionable status and keep unrelated surfaces working.

### Flow 2: Receive a notification

1. A notification arrives from the local desktop service.
2. The shell shows its summary and body with a dismiss action.
3. The user dismisses it or opens its destination by activating the message.
4. The shell applies its provided timeout, or retains it if it is persistent.

**Unhappy path:** If the destination action is missing, keep the message readable and allow dismissal. During development, real service ownership testing requires temporarily stopping Noctalia, which currently owns the notification name.

### Flow 3: Change theme

1. The user adds a complete JSON variant under `$XDG_CONFIG_HOME/noirshell/themes`.
2. The user selects the variant.
3. The shell validates its structure and color values.
4. The shell warns about low contrast when detected, but allows application.
5. The shell changes all surfaces immediately and persists the selected theme.

**Unhappy path:** Keep the last valid palette active and report how to fix the invalid file.

## Non-Functional Requirements

### Performance

- Measure startup, idle CPU/RAM, and interaction response on the maintainer's setup after a stable prototype exists; baseline pending.
- Avoid polling services when event-driven updates are available.
- Keep bar and popover interactions responsive while services update.

### Security

- The shell has no planned network listener or remote control surface.
- Integrate with local Wayland, D-Bus, and desktop services using least privilege available to the session.
- Treat JSON themes and notification text as untrusted input. Validate theme structure and safely render text.
- Do not execute commands from theme data or notification content.
- Document local service and D-Bus actions based on the implementation before public release.

### Accessibility

- Provide complete keyboard navigation and visible focus for interactive controls.
- Provide accessible names for icon-only controls and meaningful notification actions.
- Respect the desktop reduced-motion preference.
- Do not rely on color alone to communicate state.
- Target WCAG 2.2 AA contrast values for text and meaningful graphical controls where applicable; warn when a user-selected palette falls below the target.

### Scalability

- Initial target: the maintainer's active Umbriel monitors and local desktop services.
- Keep optional indicators independent so missing services do not break P0 surfaces.
- Other compositor support is a later product decision.

### Support

- Runtime host: Umbriel Wayland session only for MVP.
- Input: keyboard and pointer.
- Monitor layouts: validate all active monitors in the maintainer's setup.

## Integrations

### Umbriel and Wayland protocols

- **Use:** Create layer-shell bar and anchored popovers; reserve bar space; access workspaces if supported.
- **Authentication:** Same local user session and compositor connection.
- **Limits:** Exact protocol and Quickshell adapter support are unverified.
- **Failure mode:** Detect unavailable capabilities; preserve other surfaces and show a clear status.

### Local desktop services

- **Use:** Network, Bluetooth, audio, and desktop notifications.
- **Authentication:** Local session service access, without a separate remote account.
- **Limits:** Service availability and D-Bus ownership may conflict with Noctalia during testing.
- **Failure mode:** Show unavailable states and leave unrelated surfaces active.

## Edge Cases

| # | Scenario | Expected behavior |
|---|----------|-------------------|
| EC-001 | Theme file is malformed or incomplete | Keep the last valid theme and show an actionable error |
| EC-002 | Theme contrast is below target | Warn and allow the user to apply it |
| EC-003 | A network, Bluetooth, audio, or notification service is unavailable | Show an unavailable state without disabling unrelated shell surfaces |
| EC-004 | Popover has insufficient room above its anchor | Place it within available monitor geometry and keep it attached to the indicator |
| EC-005 | Notification has no destination action | Keep it readable and dismissible; do not invoke an invented action |
| EC-006 | Notification is persistent | Keep it until opened or dismissed |
| EC-007 | Monitor is added or removed | Attach or remove its bar and update reserved space without affecting other monitors |
| EC-008 | Noctalia owns the notification service name | Do not claim real notification ownership validation until Noctalia is stopped and restored |

## Hypotheses and Tests

| # | Hypothesis | Cheapest test | Confirmed if | Refuted if |
|---|------------|---------------|--------------|------------|
| H1 | A smaller custom shell better fits the maintainer's daily workflow | Use each completed MVP surface on Umbriel during normal work | The maintainer prefers it for the same tasks after the MVP is complete | He consistently returns to Noctalia for the required surfaces |
| H2 | Quickshell supports the required surfaces on the exact Umbriel setup | Build a minimal bottom bar and verify protocols and service access | Layer-shell behavior and required APIs work reliably in the session | A required surface has no reliable Quickshell integration path |
| H3 | One process is sufficient for the initial product | Induce a recoverable failure in one surface while exercising others | Other surfaces remain usable | A surface failure repeatedly terminates the complete shell |
| H4 | Complete semantic JSON variants can theme every surface | Apply Noir and user-selected dark and light palettes | All surfaces update consistently and remain readable | A surface requires hard-coded palette values or becomes unusable |

## Success Metrics

### North Star

**Daily use of Noir Shell for the implemented shell surfaces:** baseline pending.

### Per feature

| Feature | Metric | Target |
|---------|--------|--------|
| F1-F6 | P0 acceptance criteria passing on Umbriel | All criteria pass before MVP completion |
| F5 | Complete variants applied across all MVP surfaces | Noir plus at least one light and one additional user-selected palette |
| F1-F6 | Idle resources and interaction latency | baseline pending |

## Open Questions

| # | Question | Origin | Blocks | Owner |
|---|----------|--------|-------|-------|
| Q1 | Which Quickshell protocols and APIs are available in the installed Umbriel version? | compatibility research | F1, F2, F7 | Maintainer |
| Q2 | What exact bar item order and icon set best fit the user's setup? | visual design detail | F1 | Maintainer |
| Q3 | Which local service APIs should control network, Bluetooth, and audio on the target system? | implementation research | F2 | Maintainer |
| Q4 | What review period is enough to judge replacement in daily use? | success measurement | MVP completion | Maintainer |

### Resolved in grilling

| # | Decision | Origin | Resolution | Rationale |
|---|----------|--------|------------|-----------|
| 1 | Name and project identity | Naming | Noir Shell; default palette label Noir | User selected Noir Shell and clarified Terminal Noir should be called Noir in the product |
| 2 | Runtime process model | Architecture comparison | One process hosts surfaces and components | Small initial scope and explicit user preference |
| 3 | Initial compositor | Platform scope | Umbriel only | User requires early testing on their own setup |
| 4 | MVP launcher | Scope | Excluded; first later plugin is Noir Launcher | Keeps MVP focused on shell essentials |
| 5 | Calendar content | Surface scope | Date, time, monthly calendar, no events | Direct user requirement |
| 6 | Theme file model | Configuration | JSON, one complete variant per file under `$XDG_CONFIG_HOME/noirshell/themes` | Easy customization and complete semantic palettes |
| 7 | Theme modes | Appearance | Dark and light are both supported; the theme file defines background and text | User clarified examples were palettes, not mode restrictions |
| 8 | Theme switching and validation | Failure behavior | Apply immediately and persist; invalid file keeps current theme; low contrast warns but does not block | Safe and direct customization |
| 9 | Notification actions | Notification behavior | Dismiss button; click message to open destination; honor app timeout; persistent until opened or dismissed | Required user behavior |
| 10 | Context panel behavior | Surface interaction | One separate panel per indicator, anchored to the item | User explicitly rejected a combined control center |
| 11 | Development startup | Workflow | Manual startup during development; Umbriel startup integration after stability | Keeps early testing reversible and release usable |
| 12 | Comparator projects | Architecture review | Continue comparing with Noctalia, Dux Shell, and Mandara as decisions arise | User wants these as ongoing references |

## References

- Competitor analysis: `RESEARCH.md`
- Research and interviews: `BRIEF.md`; maintainer interview occurred in this conversation.
- Design references: `DESIGN.md`; Noctalia v4 is an interaction reference, not a parity target.
- Repository structure and language contract: project documentation and future issues are in English; user conversation remains in Brazilian Portuguese.
