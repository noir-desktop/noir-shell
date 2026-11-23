# Noir Shell - MVP Scope

> **Status:** draft
> **Created:** 2026-11-23
> **Related documents:** BRIEF.md, PRD.md

---

## MVP Vision

### In one sentence, what the MVP does

Noir Shell provides a usable, themeable Umbriel desktop bar with essential status controls, notifications, and a date and calendar surface.

### Which hypothesis we are testing

A small shell built around the author's daily needs can replace the corresponding Noctalia surfaces on his Umbriel setup.

**Cheapest test:** Implement and manually validate the bottom bar and one contextual control popover on Umbriel.

### How we will know it worked

| Signal | Target | Deadline |
|--------|--------|----------|
| Every P0 surface works on the author's Umbriel session | All P0 acceptance criteria | Before MVP completion |
| Daily use replaces Noctalia for the implemented surfaces | baseline pending | After the MVP is stable |

---

## Scope: What is IN

### Must Have (P0) - no launch without it

| Feature | PRD ID | Why it is indispensable |
|---------|--------|-------------------------|
| Bottom bar on active monitors, with reserved height and core indicators | F1 | It is the shell's persistent entry point and allows safe coexistence during development |
| Separate anchored Wi-Fi, Bluetooth, and audio control panels | F2 | These are the system controls explicitly required for daily use |
| Clock, date, and monthly calendar without events | F3 | The user requested time and calendar as core surfaces |
| Notifications with dismiss and destination actions | F4 | Notifications are a core surface, and both actions are part of the required behavior |
| JSON themes with complete dark or light semantic palettes | F5 | User customization and consistent surface colors are core product requirements |
| Umbriel startup integration after surface validation | F6 | The shell must be usable in the target daily session |

The P0 set forms one complete desktop-shell slice. The work is validated one surface at a time while Noctalia remains available.

### Should Have (P1) - important, can wait for v1.1

| Feature | PRD ID | Why it can wait |
|---------|--------|-----------------|
| Workspace indicator and switcher integration | F7 | Include if Umbriel exposes reliable support in Quickshell; verify during the technical spike |
| Media, system tray, battery, session menu, and other familiar bar indicators | F8 | These match the current setup but can be cut if they threaten the minimum usable shell |

### Could Have (P2) - nice to have

| Feature | PRD ID |
|---------|--------|
| Theme contrast warning and invalid-theme diagnostics | F9 |
| Additional user-provided theme variants, including Dracula and Catppuccin | F10 |

### Explicitly out of the MVP

| Item | Justification |
|------|---------------|
| Launcher | Deferred as the first later plugin, Noir Launcher, to keep the initial shell focused |
| Other compositors | Umbriel is the only initial target; broader support adds integration and test matrices before the first personal release |
| Events in the calendar | The user requested a calendar without events; event sources add unrelated integration work |
| General plugin framework | Plugins follow stable core surfaces; building the framework now would delay the shell itself |
| Noctalia feature parity | The project exists to fit the author's needs, not reproduce an established shell's breadth |
| Built-in settings application | Theme files and shell configuration can be edited directly during the personal MVP; a settings UI is not required for the core flow |
| Rust rewrite or custom renderer | Quickshell/QML is the chosen UI path; a second implementation path would increase initial effort |

**Every row needs a justification.** A cut with no written reason returns to the table the following week.

### Common temptations to avoid

| Temptation | Why it is a trap | What to do instead |
|------------|------------------|--------------------|
| Add many Noctalia features | Feature count does not validate the personal-fit hypothesis | Keep the initial bar and essential surfaces only |
| Build plugin infrastructure before a plugin exists | It creates abstraction without a tested extension need | Stabilize core surfaces, then validate the design with Noir Launcher |
| Add multi-compositor abstractions | Umbriel is the only first target | Keep boundaries simple and revisit after Umbriel works |

---

## Simplification Decisions

### Runtime architecture

- **Decision:** One Quickshell process hosts the initial shell surfaces and components.
- **Discarded:** A separate backend daemon and supervisor-managed helper processes.
- **Accepted consequence:** Failures can affect multiple surfaces, so surface-level error isolation must be verified.

### UI and integration

- **Decision:** Use Quickshell/QML and validate the actual Umbriel session early.
- **Discarded:** A Rust UI stack or a custom Wayland renderer.
- **Accepted consequence:** QML and available Quickshell protocols constrain implementation choices.

### Theme storage

- **Decision:** Store one complete semantic palette per JSON file under `$XDG_CONFIG_HOME/noirshell/themes`.
- **Discarded:** Theme data embedded in code or split across unrelated configuration files.
- **Accepted consequence:** Theme parsing, validation, contrast checks, and persistence need explicit behavior.

### Development and notification ownership

- **Decision:** Start Noir Shell manually during development and keep Noctalia available for other surfaces. Test generated notifications directly in Noir Shell while both can run.
- **Discarded:** Requiring Noir Shell to take over all shell responsibilities during early tests.
- **Accepted consequence:** Noctalia currently owns `org.freedesktop.Notifications`; real D-Bus notification ownership tests require stopping Noctalia temporarily, then restoring it.

### Bar and popovers

- **Decision:** Place the bar at the bottom of every active monitor, reserve its height, and open indicator panels upward below or above their anchor as screen geometry allows.
- **Discarded:** A single combined control center.
- **Accepted consequence:** Each contextual panel needs correct monitor, anchor, and available-space handling.

### Resolved in grilling

| # | Decision | Origin | Resolution | Rationale |
|---|----------|--------|------------|-----------|
| 1 | Product name | Naming | Noir Shell | The user selected this name after checking for exact project-name conflicts |
| 2 | Runtime shape | Architecture | One process | The initial personal shell has a small surface set |
| 3 | Initial compositor | Platform scope | Umbriel only | It is the user's target session and keeps validation concrete |
| 4 | Launcher timing | Scope | Exclude from MVP; first later plugin is Noir Launcher | Preserve focus on core surfaces |
| 5 | Calendar scope | Surface behavior | Date, time, monthly calendar, no events | This is the requested initial behavior |
| 6 | Theme format and path | Configuration | JSON, one complete variant per file under `$XDG_CONFIG_HOME/noirshell/themes` | Easy to inspect and customize |
| 7 | Theme modes | Appearance | Support both dark and light variants; each theme defines surface and text colors | Theme files, not an application-wide restriction, determine appearance |
| 8 | Default theme label | Branding | Noir | The existing Terminal Noir palette is called Noir in the application |
| 9 | Theme application | Theme behavior | Apply immediately and persist across sessions | Feedback is direct and the selected variant survives restart |
| 10 | Theme errors | Failure behavior | Keep the active theme; show an actionable error for invalid files | A bad user file must not break the running interface |
| 11 | Contrast | Accessibility | Warn on low contrast but allow applying the theme | Users keep control while receiving useful feedback |
| 12 | Notification actions | Notification behavior | Dismiss button and click message to open destination | These are the required message actions |
| 13 | Notification timeout | Notification behavior | Honor app timeout; persistent items remain until dismissed or opened | Match notification metadata and preserve explicit user control |
| 14 | Panel interaction | Control panels | Each indicator opens its own anchored popover | Controls stay close to the relevant bar item |
| 15 | Development mode | Workflow | Start manually | Avoid early autostart complexity and allow safe parallel validation |
| 16 | Startup integration | Release behavior | Include Umbriel startup integration when the MVP surfaces are stable | Daily use needs startup support, while early experiments should stay manual |

---

## Personas in the MVP

### Main persona (total focus)

Fernando, the maintainer and daily Umbriel user. Every MVP decision serves his own desktop workflow.

### Personas out of the MVP

| Persona | Why they stay out |
|---------|-------------------|
| Users of other Wayland compositors | Cross-compositor behavior is deferred until Umbriel is stable |
| Users looking for a general-purpose shell with extensive plugins | Broad extensibility is not the first release goal |

---

## Critical Flows

### Flow 1: Start and use the shell

1. During development, start Noir Shell manually in the Umbriel session.
2. See the bottom bar on each active monitor with reserved screen height.
3. Open a Wi-Fi, Bluetooth, or audio popover from its own indicator and change the available setting.
4. Open the clock to view the date and monthly calendar.
5. Receive a notification, dismiss it or open its destination.
6. Apply a theme variant, see it immediately across surfaces, and retain it after restart.

**Acceptable friction:** Manual startup during development and direct JSON editing.
**Unacceptable friction:** A malformed theme blanking the shell, a bar covering application content, or a required surface failing on Umbriel.

---

## MVP Stack

### Final choices

| Layer | Choice | Reason |
|-------|--------|--------|
| Shell runtime | Quickshell | Chosen for the QML-based Wayland shell experiment |
| UI and configuration | QML and JSON | QML defines the interface; JSON files define complete theme variants |
| Initial compositor | Umbriel | The user's real daily validation environment |
| Runtime architecture | One process | Keeps the first shell small and easy to run manually |

### What NOT to use

| Technology | Why the complexity does not pay off now |
|------------|-----------------------------------------|
| Custom Rust rendering stack | Adds UI and Wayland integration work without validating the initial product hypothesis |
| Separate Go backend daemon | The MVP does not require a separate service boundary |
| Multi-compositor adapter framework | There is one supported compositor in the initial scope |

---

## Estimated Timeline

| Phase | Effort | Delivery |
|-------|--------|----------|
| Umbriel compatibility spike | baseline pending | Verify layer-shell, workspace access, and service integrations |
| Core surfaces | baseline pending | Implement and validate each P0 surface separately |
| MVP stabilization | baseline pending | Use the full P0 set in the normal session and enable startup integration |

### Milestones

- [ ] **M1:** A bottom Quickshell surface reserves space on every active Umbriel monitor.
- [ ] **M2:** Wi-Fi, Bluetooth, and audio each open a working anchored panel.
- [ ] **M3:** Date, time, and monthly calendar work without event data.
- [ ] **M4:** Notifications support dismissal, destination opening, timeout, and persistent state.
- [ ] **M5:** Noir and user-selected dark and light JSON themes apply and persist.
- [ ] **M6:** The complete P0 set works in an Umbriel session and startup integration is documented and validated.

**Real hours per week:** baseline pending.

---

## Definition of Done

The MVP is done when every applicable box is checked.

### Functionality

- [ ] All P0 features work on the maintainer's Umbriel session.
- [ ] The bar appears at the bottom of every active monitor and reserves its configured height.
- [ ] Wi-Fi, Bluetooth, and audio panels open from their respective indicators and expose the agreed controls.
- [ ] The calendar shows a monthly view without event integration.
- [ ] Notifications can be dismissed, opened, and removed according to their timeout or persistent state.
- [ ] Noir and at least one user-selected light or third-party variant theme every MVP surface and persist after restart.
- [ ] Invalid themes leave the current palette active and produce an actionable error.
- [ ] Umbriel startup integration is validated after manual surface testing.

### Quality

- [ ] Logic has unit tests, and the project validation commands pass.
- [ ] Keyboard navigation and visible focus work for all interactive surfaces.
- [ ] Screen-reader labels are available where the QML and host accessibility stack support them; limitations are documented.
- [ ] Low-contrast themes produce a warning without blocking application.
- [ ] Reduced-motion settings have a usable static path.
- [ ] Idle and interaction performance have a measured baseline; numeric budgets remain pending until measured.

### Deploy

- [ ] MIT license and English open-source documentation are present.
- [ ] No deployment service is required for the desktop MVP.

### Real use

- [ ] Fernando uses the full P0 set in his regular Umbriel session for a review period selected during implementation; duration is baseline pending.
- [ ] Noctalia remains available for recovery until the user accepts the replacement in daily use.

---

## Risks and Mitigations

| # | Risk | Probability | Impact | Mitigation | Plan B |
|---|------|-------------|--------|------------|--------|
| RISK-001 | Umbriel protocols or Quickshell integration do not support a required surface | Medium | High | Build a compatibility spike on the exact setup before broad implementation | Use the available Umbriel IPC or cut the unsupported indicator from P0 only after an explicit product decision |
| RISK-002 | D-Bus notification ownership conflicts with Noctalia | High | Medium | Test notifications independently; stop and restore Noctalia only for ownership validation | Keep notification UI isolated until the real service can be tested |
| RISK-003 | External desktop services are absent or inconsistent | Medium | High | Detect service availability and present actionable unavailable states | Allow unaffected shell surfaces to continue working |
| RISK-004 | One-process failures affect the whole shell | Low | Medium | Isolate component state and test error containment | Restart the shell manually during early development; reconsider process boundaries only with evidence |
| RISK-005 | Theme files contain malformed data or poor contrast | Medium | Medium | Validate schema and color contrast before applying | Keep the last valid theme active and show an error or warning |
| RISK-006 | Scope expands toward feature parity | Medium | High | Use this P0/P1/P2 boundary and defer plugin infrastructure | Ship only the P0 slice |

---

## Hypotheses to Validate

| # | Hypothesis | How to validate | Refutation signal |
|---|------------|-----------------|-------------------|
| H1 | A focused shell better fits the author's daily workflow | Use the P0 surfaces on Umbriel during normal work | The author returns to Noctalia for the same surfaces due to usability gaps |
| H2 | Quickshell supports the required Umbriel surfaces | Verify each protocol and service in a real session | A required capability has no reliable integration path |
| H3 | One process is sufficient for the initial product | Exercise surface and service errors without terminating unrelated surfaces | A single component failure repeatedly stops the shell |
| H4 | Semantic JSON themes can style every core surface | Apply Noir, a light variant, and a third-party palette | A surface requires hard-coded colors or remains unreadable |

---

## Post-MVP Next Steps

### v1.1 (quick wins)

- Add Noir Launcher as the first plugin.
- Add the selected P1 bar indicators if their integrations are reliable.

### v1.2

- Add plugin infrastructure after validating it with Noir Launcher.
- Add improved theme management if direct file editing becomes a real friction point.

### v2.0 (expansion)

- Consider another compositor only after Umbriel support is stable and the maintainer wants it.
- Consider event integration only if the calendar's event-free form proves insufficient.

---

## Golden Rule

> "Can I validate that a clean, small shell fits my Umbriel workflow without this feature?"

If the answer is yes, the feature does not go in the MVP.

---

## Launch Foundations

- [ ] All motion respects reduced-motion settings.
- [ ] CI runs tests on push or pull request.
- [ ] Dependency scanning is configured.
- [ ] No secrets or ignored local environment files are tracked.
- [ ] README commands run from a clean documented setup when installation exists.
- [ ] Shell-specific error reporting and recovery behavior are documented.
