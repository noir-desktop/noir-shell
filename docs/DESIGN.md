---
version: alpha
status: draft
name: Noir
description: A clean Wayland shell with quiet surfaces, clear hierarchy, and user-selected color variants.
colors:
  primary: "#F5A623"
  secondary: "#34D399"
  tertiary: "#79C0FF"
  neutral: "#121214"
  background: "#0B0B0C"
  surface: "#121214"
  border: "#222226"
  foreground: "#F4F4F5"
  muted-foreground: "#A1A1AA"
  success: "#34D399"
  warning: "#FACF9E"
  destructive: "#FFB7B0"
typography:
  display:
    fontFamily: Inter
    fontSize: 32px
    fontWeight: 600
    lineHeight: 1.1
  headline-md:
    fontFamily: Inter
    fontSize: 20px
    fontWeight: 600
    lineHeight: 1.2
  body-md:
    fontFamily: Inter
    fontSize: 16px
    fontWeight: 400
    lineHeight: 1.5
  label-sm:
    fontFamily: Inter
    fontSize: 12px
    fontWeight: 500
    lineHeight: 1
  mono:
    fontFamily: JetBrains Mono
    fontSize: 14px
    fontWeight: 400
    lineHeight: 1.5
rounded:
  sm: 4px
  md: 6px
  lg: 8px
  full: 9999px
spacing:
  xs: 4px
  sm: 8px
  md: 16px
  lg: 24px
  xl: 32px
components:
  control-popover:
    backgroundColor: "#121214"
    textColor: "#F4F4F5"
    typography: "typography.body-md"
    rounded: "rounded.lg"
    padding: "spacing.md"
  control-button:
    backgroundColor: "{colors.neutral}"
    textColor: "{colors.foreground}"
    typography: "typography.label-sm"
    rounded: "rounded.md"
    padding: "spacing.sm"
  success-status:
    backgroundColor: "{colors.success}"
    textColor: "{colors.background}"
    typography: "typography.body-md"
    rounded: "rounded.md"
    padding: "spacing.sm"
  warning-status:
    backgroundColor: "{colors.warning}"
    textColor: "{colors.background}"
    typography: "typography.body-md"
    rounded: "rounded.md"
    padding: "spacing.sm"
  destructive-status:
    backgroundColor: "{colors.destructive}"
    textColor: "{colors.background}"
    typography: "typography.body-md"
    rounded: "rounded.md"
    padding: "spacing.sm"
  info-status:
    backgroundColor: "{colors.tertiary}"
    textColor: "{colors.background}"
    typography: "typography.body-md"
    rounded: "rounded.md"
    padding: "spacing.sm"
  surface-divider:
    backgroundColor: "{colors.border}"
    textColor: "{colors.muted-foreground}"
    typography: "typography.label-sm"
    rounded: "rounded.sm"
    padding: "spacing.xs"
---

# Noir Shell - Design

## Overview

The shell is compact and calm. A low-profile bar anchors the desktop, while each indicator opens one focused panel. The default variant is the dark Noir palette. Users can select any complete dark or light theme file. Avoid visual density and decoration that compete with desktop content.

**References:** Noctalia v4: the author's preferred interaction feel; Terminal Noir: source for the default dark palette and token roles.

## Colors

- **Primary (#F5A623):** selected actions and focus emphasis.
- **Secondary (#34D399):** positive system state.
- **Tertiary (#79C0FF):** informational state, only when needed.
- **Neutral (#121214):** raised surface in the default Noir variant.

The default tokens come from Terminal Noir palette version 0.3.2. They are provisional for Noir Shell. Every JSON theme file defines a full semantic variant. The product supports dark and light palettes. Preserve at least 4.5:1 contrast for normal text and 3:1 for large text and meaningful icons where practical. Never convey state by color alone. Low-contrast user themes show a warning but remain applicable.

### Named Rules

- `surface.base` backs the desktop shell surface.
- `surface.raised` backs panels and elevated bar sections.
- `surface.elevated` backs cards and nested controls.
- `surface.border` separates adjacent surfaces with a 1px edge.
- `text.primary` labels main content; `text.muted` carries secondary content.
- `accent.primary` marks primary actions. Text on the accent uses `accent.onPrimary`.
- `accent.success`, `accent.warning`, `accent.error`, and `accent.info` express state with labels or icons.
- Map these roles from each active theme. Do not hard-code Noir colors in components.
- Disabled controls remain legible. Focus uses a visible ring with sufficient contrast.

## Typography

- **Display and panel headings:** Inter, regular or semibold, with restrained scale.
- **Body:** Inter, readable at the user's display scale.
- **Labels:** Inter, medium weight.
- **Code or numeric detail:** JetBrains Mono only when tabular alignment helps.

Running text stays between 45 and 75 characters per line where the surface permits. Bar labels can be shorter.

### Named Rules

Use the font sizes and weights in the token scale. Keep number displays tabular. Do not use monospaced text as decoration.

## Layout

The bar spans each active monitor along the bottom edge and reserves its configured height through the supported layer-shell exclusive zone. Use a compact horizontal layout with clear groups. Panels anchor to the indicator that opened them and open upward when space permits. If a panel cannot fit above its anchor, place it where available geometry permits without leaving the monitor.

Use the spacing tokens only. Controls retain keyboard focus and usable hit targets. The initial design targets desktop monitors; multi-monitor placement is required, while touch layouts are out of scope.

## Elevation & Depth

Use stepped solid surface colors and thin borders to distinguish the bar, panels, and nested cards. Avoid shadows as the primary hierarchy mechanism. Avoid translucent overlays that reduce text contrast. A modal overlay, if later needed, must preserve readable underlying focus state.

### Named Rules

Use one depth cue per surface. Prefer a border for adjacent shell surfaces and a distinct tonal step for nested content.

## Shapes

Use 4px radius for compact chips, 6px for controls, and 8px for panels. Use 1px borders. Use a consistent line icon family with clear labels for icon-only controls and accessible names.

## Components

Build QML components around shared semantic theme tokens. Avoid a dependency on web CSS; QML styles and bindings consume the same theme data.

Every interactive component has default, hover, focus-visible, active, disabled, and error states where applicable. Data-backed controls show loading, empty, error, and success states. Provide keyboard alternatives for pointer actions. Notification click and dismiss actions remain independently reachable.

### Motion

Use short transitions for popover entry and control feedback. Respect the desktop reduced-motion preference. The static path keeps the same information and actions.

## Do's and Don'ts

- Do keep a visible focus indication on every interactive control.
- Do give icon-only buttons accessible names.
- Do keep all colors in the active semantic theme.
- Do warn about low contrast without blocking a user's chosen theme.
- Don't add gradients or decoration without a functional role.
- Don't hardcode the default Noir palette into UI components.
- Don't use a single combined control center when an indicator-specific panel is required.
