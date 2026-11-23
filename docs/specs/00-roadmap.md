---
project: noir-shell
generated_at: 2026-11-23
current_sprint: 1
completed_features: []
total_sprints: 5
source_docs:
  - docs/BRIEF.md
  - docs/PRD.md
  - docs/MVP-SCOPE.md
  - docs/PRODUCT.md
  - docs/DESIGN.md
  - docs/RESEARCH.md
---

# Roadmap: Noir Shell

## Overview

Noir Shell is a personal Wayland desktop shell for the maintainer's Umbriel setup. It explores whether a smaller, clean interface with only the required daily surfaces can fit his workflow better than the interface he currently uses. The MVP hypothesis depends on verifying Quickshell protocols and local service integrations on the actual setup. Each surface will be tested manually while Noctalia remains available.

## Sprint Table

| Sprint | Slug | Goal | Features | Depends on | Done criteria |
|--------|------|------|----------|------------|---------------|
| 1 | umbriel-foundation | Verify Quickshell layer-shell and exclusive-zone behavior on Umbriel, then deliver the bottom bar on every active monitor. | bottom-bar-and-monitor-reservation (F1) | none | The compatibility outcome is recorded; the bar appears at the bottom and reserves its configured height on each active monitor. |
| 2 | theme-and-calendar | Apply complete JSON theme variants and provide the date, time, and event-free monthly calendar. | date-time-calendar (F3), json-theme-variants (F5) | sprint-1 | Noir and a user-selected variant apply across surfaces; date, time, and keyboard-accessible monthly calendar work on Umbriel. |
| 3 | system-controls | Provide independent anchored Wi-Fi, Bluetooth, and audio panels through available local services. | contextual-system-control-panels (F2) | sprint-1 | Each panel opens from its own indicator, exposes the agreed controls, and handles unavailable services without breaking unrelated surfaces. |
| 4 | notifications-and-startup | Integrate notification actions and timeouts, then validate startup after core surfaces stabilize. | desktop-notifications (F4), umbriel-startup-integration (F6) | sprint-2, sprint-3 | Notifications support dismiss, destination, timeout, and persistent behavior; documented startup works in the Umbriel session. |
| 5 | optional-indicators-and-theme-qa | Add selected optional indicators and validate theme diagnostics and user-added palette examples. | workspace-integration (F7), optional-bar-indicators (F8), theme-contrast-diagnostics (F9), user-added-theme-palette-examples (F10) | sprint-4 | Optional features are independently validated or explicitly omitted; low-contrast variants warn without blocking; a user-added palette applies across MVP surfaces. |

## Feature Index

Each feature becomes a spec in `docs/specs/<slug>/SPEC.md`. Each plan becomes a plan issue under its spec issue when `/rpi plan` creates the plan file.

| Slug | PRD ID | Priority | Sprint | Description |
|------|--------|----------|--------|-------------|
| bottom-bar-and-monitor-reservation | F1 | P0 | 1 | Show a bottom bar on every active Umbriel monitor and reserve its configured height. |
| date-time-calendar | F3 | P0 | 2 | Show localized date and time and an event-free monthly calendar. |
| json-theme-variants | F5 | P0 | 2 | Load complete user-editable JSON theme variants and apply them across every shell surface. |
| contextual-system-control-panels | F2 | P0 | 3 | Open separate anchored Wi-Fi, Bluetooth, and audio control panels. |
| desktop-notifications | F4 | P0 | 4 | Display notifications with dismiss, destination, timeout, and persistent behavior. |
| umbriel-startup-integration | F6 | P0 | 4 | Document and validate Umbriel startup after the core surfaces stabilize. |
| workspace-integration | F7 | P1 | 5 | Show and switch workspaces only when the Umbriel integration is reliable. |
| optional-bar-indicators | F8 | P1 | 5 | Add selected media, tray, battery, session, or other familiar indicators. |
| theme-contrast-diagnostics | F9 | P2 | 5 | Warn about low-contrast semantic theme pairs while allowing the selected theme. |
| user-added-theme-palette-examples | F10 | P2 | 5 | Validate user-added theme variants with palettes such as Dracula or Catppuccin. |

## How to Use This Roadmap

1. Run `/rpi research <feature-slug>` for a feature in the current sprint.
2. Run `/rpi plan <feature-slug>` after its spec is ready.
3. Implement and validate the plans. Update `completed_features` and `current_sprint` when a sprint is complete.
4. Repeat until every MVP feature is complete or explicitly deferred.

## Decision Log

- 2026-11-23: Umbriel compatibility and the bottom bar lead the roadmap because layer-shell behavior and exclusive-zone support are technical risks.
- 2026-11-23: Date/calendar and theme work share a sprint because both are local visual surfaces and do not depend on service integrations.
- 2026-11-23: System controls run in their own sprint to isolate network, Bluetooth, and audio service behavior.
- 2026-11-23: Notifications and startup follow the core surfaces; startup integration waits until those surfaces stabilize.
- 2026-11-23: P1 and P2 work follows the P0 release path and can be omitted without blocking the MVP.
