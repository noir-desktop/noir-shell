# Spec: Bottom Bar and Monitor Reservation

> **Issue:** #1

**Status:** Context, requirements, and architecture approved. Remaining sections require review before planning.
**Feature:** F1
**Glossary:** none

## Problem Statement

The maintainer needs a small desktop bar that fits his Umbriel workflow.
He must validate the new surface while Noctalia remains available.

## Goals

- Display one bottom bar on each active output.
- Reserve the configured height when visible and release that reservation when hidden.
- Support visibility changes and monitor hotplug without restarting the shell.

## Context

Noir Shell uses QML and Quickshell in one process.
Umbriel is the only initial compositor target.
The maintainer starts the shell manually during development.
The current Noctalia configuration provides the reference item order and a height of 34 logical pixels.
The clock belongs on the right, outside the center region.
Only implemented MVP items occupy their corresponding positions.

**Lessons applied:** none

The user approved the context, requirements, and architecture through an interactive research session.
The user approved saving this specification.
The following validation and risk sections consolidate the discussion for subsequent review.

## Verified Claims

| Claim | Source (file:line) | Verified |
|-------|--------------------|----------|
| The PRD requires the bar on every active Umbriel monitor. | `docs/PRD.md:92` | yes |
| The PRD requires reservation of the configured height. | `docs/PRD.md:93` | yes |
| The current Noctalia height is `thickness = 34`. | `~/hub/projects/dotfiles/configs/noctalia/bar.toml:10` | yes |
| The current right group ends with battery and clock. | `~/hub/projects/dotfiles/configs/noctalia/bar.toml:39` | yes |
| Quickshell and Umbriel support the required fullscreen state, animation, input regions, and dynamic reservation together. | External integration; requires a runtime spike. | assumption |

## Requirements

### P1 (MVP)

1. **[REQ-001]** WHEN configuration loads THEN the system SHALL read `bar.height` from `$XDG_CONFIG_HOME/noirshell/config.json`.
   An absent height defaults to 34 logical pixels. The default visibility mode is `always-visible`.
2. **[REQ-002]** WHEN an output becomes active THEN the system SHALL display a bottom bar with the configured height.
   The visible bar reserves that height. The hidden bar releases the reservation.
3. **[REQ-003]** WHEN the visibility mode changes THEN the system SHALL support `always-visible`, `hide-on-fullscreen`, and `auto-hide`.
   Hiding slides the bar downward. Revealing restores the bar and its reservation.
   In fullscreen mode, the bottom edge permits temporary revelation over fullscreen content.
4. **[REQ-004]** WHEN the pointer touches the bottom activation strip THEN the system SHALL reveal an automatically hidden bar without delay.
   The strip measures two logical pixels. Pointer departure starts a 500 ms hide delay.
   An open anchored panel keeps the bar visible until the panel closes and the pointer leaves the bar.
5. **[REQ-005]** WHEN the bar renders THEN the system SHALL preserve the reference order and positions for implemented MVP items.
   The clock stays outside the center. The full-width background uses 50% opacity and blur.
   The bar has no group backgrounds or separators. Theme tokens supply background and text colors.
6. **[REQ-006]** WHEN an output fails THEN the system SHALL keep unaffected bars running and record the failed output.
   Output-list changes trigger reconciliation and another creation attempt for failed outputs.
   Added outputs receive bars. Removed outputs release their bars without restarting the process.
7. **[REQ-007]** WHEN pointer input reaches the bar THEN the system SHALL pass clicks through empty regions.
   Controls and the activation strip remain interactive.

## Edge Cases

- **Unverified integration:** Validate fullscreen reporting, overlay placement, animation, blur, input regions, and dynamic reservation before building dependent behavior.
- **Fullscreen geometry:** Umbriel fullscreen windows ignore exclusive zones. A temporarily revealed overlay can cover fullscreen content.
- **Fractional scale:** Interpret height and activation-strip width as logical pixels on each output.
- **Output failure:** Record the output identity and failure without destroying unrelated bar instances.
- **Output removal:** Release the corresponding bar and cancel its pending hide timer.
- **Configuration errors:** Input validation and recovery rules still require review before planning.
- **Concurrency:** Pointer movement, panel state, and fullscreen changes can overlap. Transition precedence still requires review.
- **Redelivery:** Repeated output notifications must not create duplicate bars.

## Architecture Decisions

1. Use one Quickshell process with per-output QML surfaces. A separate daemon adds unnecessary initial coordination. ADR: none.
2. Use `Variants` over `Quickshell.screens` to create and remove per-output instances. ADR: none.
3. Use bottom-anchored `PanelWindow` surfaces with an explicit `exclusiveZone`. ADR: none.
4. Use the overlay layer to support interaction over fullscreen windows. Umbriel places top-layer surfaces beneath fullscreen windows. ADR: none.
5. Use a named Umbriel layer rule for blur. Umbriel disables layer-surface blur by default. ADR: none.
6. Observe fullscreen state per output through `ToplevelManager`, subject to verification on the actual session. ADR: none.
7. Animate bar content within its surface and retain an edge sensor while hidden. Validate input masks during the runtime spike. ADR: none.

### References

- [PanelWindow](https://quickshell.org/docs/v0.3.2/types/Quickshell/PanelWindow/)
- [Reactive monitor instances](https://quickshell.org/docs/v0.3.2/guide/introduction/)
- [Input masks and logical pixels](https://quickshell.org/docs/v0.3.2/types/Quickshell/QsWindow/)
- [Toplevel fullscreen state and screens](https://quickshell.org/docs/v0.3.1/types/Quickshell.Wayland/Toplevel/)
- [Umbriel layer rules](https://github.com/noctalia-dev/umbriel/blob/main/docs/user/layer-rules.md)
- [Umbriel virtual outputs](https://github.com/noctalia-dev/umbriel/blob/main/docs/user/outputs.md)

## Grilling Log

| # | Decision | Origin | Resolution | Rationale |
|---|----------|--------|------------|-----------|
| 1 | Shape | Visual density | One full-width strip, 50% opacity, blur, no groups. | Preserve a clean surface. |
| 2 | Height | Configuration | Configurable `bar.height`, default 34 logical pixels. | Match the current density and allow customization. |
| 3 | Output failure | Recovery | Keep other bars; retry after output-list changes. | Isolate output failures. |
| 4 | Visibility | Fullscreen discussion | Three modes; default always visible. | Let the user select the behavior. |
| 5 | Item order | Reference setup | Preserve Noctalia positions for available MVP items. | Keep familiar placement. |
| 6 | Empty regions | Input handling | Pass clicks through empty regions. | Preserve access to underlying windows. |
| 7 | Hotplug test | Validation | Create and remove a virtual output. | Exercise output changes without restarting. |
| 8 | Hidden reservation | Available space | Release the configured height while hidden. | Return space to applications. |
| 9 | Fullscreen revelation | Interaction | Allow temporary revelation from the edge. | Keep controls accessible. |
| 10 | Hide delay | Interaction | Wait 500 ms after pointer departure. | Avoid premature dismissal. |
| 11 | Activation strip | Interaction | Two logical pixels; no reveal delay. | Limit accidental activation. |
| 12 | Open panel | Interaction | Keep the bar visible while its panel remains open. | Preserve panel access. |

## Constraints

- Target the maintainer's Umbriel session first.
- Validate each implemented surface on that session.
- Start manually during development.
- Keep all generated documentation and issues in English.
- Use theme tokens for colors and support dark or light palettes.

## Out of Scope

| Item | Reason |
|------|--------|
| Other compositors | Umbriel is the sole initial target. |
| Launcher and plugin framework | Deferred by the approved MVP scope. |
| Calendar events | The initial calendar has no events. |
| Full Noctalia item parity | Preserve placement without implementing unrelated plugins. |
| Settings application | Users can edit configuration files directly. |

## Test Seams

| Seam | What it catches | What it misses |
|------|-----------------|----------------|
| Real Umbriel session on three physical outputs | Actual placement, blur, reservation, fullscreen, pointer behavior, and scale. | Other hardware and compositors. |
| Virtual output creation and removal | Runtime reconciliation without shell restart. | Physical connector and driver failures. |
| Visibility controller tests, proposed | Timer and state transitions without compositor dependencies. | Rendering and protocol integration. |
| Configuration parser tests, proposed | Invalid values, defaults, and validated configuration. | Actual filesystem monitoring and rendering. |

## Test Strategy

- **Unit, proposed:** Use Qt Quick Test for configuration validation and visibility transitions before production logic.
- **Integration:** Verify layer placement, exclusive zones, blur, and input regions in the real Umbriel session.
- **Manual:** Validate all three modes on the three physical outputs.
- **Hotplug:** Create a dedicated virtual output, verify its bar, remove it, and verify physical bars remain available.
- **Pending review:** Confirm the unit-test structure, keyboard access, reduced motion, and invalid-configuration behavior before planning.

## Requirement Traceability

| ID | Description | Priority | Status |
|----|-------------|----------|--------|
| REQ-001 | Configurable height and defaults | P1 | Pending |
| REQ-002 | Per-output placement and reservation | P1 | Pending |
| REQ-003 | Visibility modes and animation | P1 | Pending |
| REQ-004 | Edge activation, delay, and panel hold | P1 | Pending |
| REQ-005 | Visual style and item placement | P1 | Pending |
| REQ-006 | Output lifecycle and failure isolation | P1 | Pending |
| REQ-007 | Input regions | P1 | Pending |
