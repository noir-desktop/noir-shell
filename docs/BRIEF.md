# Noir Shell - Brief

> **Status:** draft
> **Created:** 2026-11-23
> **Updated:** 2026-11-23

---

## Problem (in one sentence)

Fernando wants the clean daily interface he preferred in Noctalia v4, but did not adapt to Noctalia v5 after trying to customize it.

**How it was discovered:** Personal use and an unsuccessful customization attempt.
**Pain frequency:** Daily desktop use; exact friction frequency is baseline pending.
**Cost of NOT solving it:** Continued use of an interface that does not fit his preferences, or ongoing shell customization.
**Current workaround:** Noctalia remains available while Noir Shell is developed and tested in parallel.

## Solution (in one sentence)

Noir Shell provides a small, themeable Wayland desktop shell for Fernando's Umbriel setup.

## Target Audience

### Main persona

| Field | Value |
|-------|-------|
| Who they are | Fernando, a software engineer and daily Umbriel user |
| Job to be done | Use a clean bar and essential desktop surfaces without adopting a broader shell interface |
| Defines success as | Noir Shell replaces the required daily surfaces on his setup and remains pleasant to use |
| Where they are today | Noctalia v4 was preferred; Noctalia v5 is currently available during development |
| Access for testing | Yes, on his own Umbriel setup |

### Personas out of scope

- Users of other compositors: support is deferred until the Umbriel experience is stable.
- Users seeking feature parity with Noctalia: parity is not the product goal.

## Value Proposition

### Competitive differentiator

An intentionally small interface shaped around one maintainer's real setup and daily preferences. This is a personal fit, not a claim of broader capability than established shells.

### Versus current alternatives

| Alternative | How it solves it today | Limitation | Our answer |
|-------------|------------------------|------------|------------|
| Noctalia | Provides a complete Wayland shell with a broad set of surfaces and customization | The author did not adapt to the v5 interface after trying to tune it | Build only the surfaces he uses, with an interface he controls |
| Dux Shell | Provides QML surfaces with a separate Go backend and CLI | Its architecture and product scope are not a direct fit requirement | Use one Quickshell process for the initial personal shell |
| Mandara | Provides a newer shell with a supervisor and several helper processes | Its process model is broader than the chosen first version | Keep the initial runtime to one process |

## Business Model

**Current phase:** Personal use, free and open source under MIT.

There is no monetization plan. Success does not depend on adoption by other users.

## Success Metrics

### North Star Metric

**Daily use of Noir Shell for the required desktop surfaces:** baseline pending.

The product succeeds when Fernando can use the implemented surfaces in his normal Umbriel session without relying on Noctalia for those same surfaces.

### Secondary metrics

| Metric | Target | How to measure |
|--------|--------|----------------|
| Required surfaces validated on Umbriel | All MVP surfaces | Manual acceptance checklist on the author's setup |
| Theme variants applied successfully | Noir plus user-selected variants | Apply each theme and inspect all surfaces |
| Startup and idle resource use | baseline pending | Measure after a stable prototype exists |

## MVP Scope (summary)

The detail lives in `MVP-SCOPE.md`.

### In

- Bottom bar with reserved height, workspace and status indicators.
- Separate contextual Wi-Fi, Bluetooth, and audio popovers.
- Clock, date, and event-free monthly calendar.
- Notifications with dismiss and destination actions.
- JSON theme variants with immediate application and persistence.
- Umbriel startup integration after surfaces are stable.

### Out

- Launcher: deferred as the first later plugin, Noir Launcher.
- Other compositors: defer until Umbriel validation is complete.
- Events, broad plugin infrastructure, and feature parity: outside the first release.

## Timeline

| Phase | Duration | Delivery |
|-------|----------|----------|
| Surface-by-surface prototype | baseline pending | Validate each surface manually on Umbriel |
| MVP stabilization | baseline pending | Use the complete MVP in the normal session |

**Real hours available per week:** baseline pending.

## Main Risks

| # | Risk | Probability | Impact | Mitigation |
|---|------|-------------|--------|------------|
| RISK-001 | Quickshell may not expose the required Umbriel workspace integration or protocols | Medium | High | Verify the exact setup with a minimal technical spike before committing to the integration |
| RISK-002 | Network, Bluetooth, audio, and notification services behave differently across the user's setup | Medium | High | Test each integration on Umbriel and define clear failure states |
| RISK-003 | The project grows toward full-shell feature parity | Medium | High | Keep the P0 scope small and defer optional surfaces to plugins |
| RISK-004 | One process couples failures across surfaces | Low | Medium | Keep components isolated and verify that a surface error does not terminate the shell |

## Hypotheses to Validate

| # | Hypothesis | How to validate | Sign that it is wrong |
|---|------------|-----------------|-----------------------|
| H1 | A smaller shell can fit Fernando's daily workflow better than the interface he currently uses | Use the MVP on Umbriel for normal desktop work | He returns to Noctalia for the same required surfaces because Noir Shell remains less usable |
| H2 | Quickshell/QML can implement the required surfaces and Umbriel integration with acceptable effort | Build a bar and workspace indicator spike on the real setup | A required protocol or interaction is unavailable or unreliable |
| H3 | A semantic JSON palette can theme all shell surfaces consistently | Apply Noir and at least one light and one third-party palette to all MVP surfaces | A surface requires hard-coded colors or fails contrast checks |

## Useful Links

- Repository: local project; remote repository not created
- Production: not applicable
- References: `RESEARCH.md`, `PRD.md`, `MVP-SCOPE.md`, `DESIGN.md`

## Notes and Additional Context

The project name is Noir Shell. The default palette is named Noir in the application. Theme files are stored under `$XDG_CONFIG_HOME/noirshell/themes`; each JSON file defines one complete variant. Both dark and light variants are supported. Launcher is deferred and planned as the first plugin, Noir Launcher.
