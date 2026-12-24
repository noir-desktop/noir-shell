# Widgets, visualizer and sidebar

The audio visualizer, the desktop widget cards, edit mode and the widget sidebar.

## Visualizer

The Media page in Settings enables an opt-in live audio spectrum: six bars inside the media bar item and a 24-band strip along the bottom of the Media panel artwork card. Intensity scales both from 50% to 200% without restarting capture. The shell starts one `cava` process on demand and only while a visible placement exists during MPRIS playback; it captures the PipeWire default output mix, so other apps on the same output can contribute. Capture stops when playback pauses, when the feature or its last placement is turned off, or when motion is reduced for that surface. Without `cava` installed the music icon, artwork and playback controls stay in place, and Settings names what is missing.

## Desktop widgets

![The Widgets page in Settings, listing every card with its toggle](../assets/screenshots/settings-widgets.jpg)

The desktop shows Clock, Weather, System metrics, Calendar and Music player cards above the wallpaper and below windows. The Clock card shows the time and the long date, the System card shows CPU, memory and disk rows with a bar and a percent each, the Weather card shows the temperature, the condition, the location and the high and low values, the Calendar card shows the current month with today filled, and the Music card shows the now playing art, title, artist, seek bar and transport buttons. Each card keeps its own output, position and size in `widgets.layout.<card>` (`monitor`, `x`, `y`, `width`, `height`): an empty `monitor` means the output named by `bar.monitor` when it is set and connected, otherwise the leftmost output. The cards never steal clicks: right-clicking between them still opens the desktop menu. Only the Music card takes input, and only over its seek bar and its three buttons. The Widgets page in Settings turns the whole layer off or toggles each card, and adds widget-surface plugin cards such as the Cava visualizer below the built-in ones; the gear button on a row opens that card's settings in the config window.

Edit mode moves the cards around: open it from the desktop menu ("Edit widgets"), the "Edit layout" button on the Widgets page, or `qs -c noir-shell ipc call widgets edit`. Cards show a dashed outline with a grip handle and follow the pointer; dropping a card over another output moves it there, the chips under each card jump it between outputs, and Tab, the arrow keys (Shift for 32 px) and M move the focused card from the keyboard. End with the Done pill, the Escape key, or `qs -c noir-shell ipc call widgets done`. The Widgets page lists every widget in one place: the built-in Clock, Weather, System, Calendar and Music player cards with their toggles, then each installed widget-surface plugin with Add, Remove and Configure. Removing a plugin widget keeps its saved position, so re-adding restores it.

Edit mode also resizes and styles each card. Drag the right edge, the bottom edge or the bottom-right corner in 8 px steps (Alt plus the arrow keys resizes the focused card by 8 px, 32 px with Shift), and the shell keeps the choice in `widgets.layout.<card>.width` and `.height` with per-card minimum sizes (Clock 240 x 96, Weather 240 x 88, System 280 x 112, Calendar 280 x 240, Music 300 x 208, plugin cards 200 x 120). Cards can grow to the usable space on their output. While dragging or resizing near another card or the output edge, the card snaps to the matching line within 6 px and a solid accent line marks the snap; hold Ctrl to bypass the guides. The gear button on each card opens its settings popover (G on the focused card, Escape closes it): the Background switch picks `solid`, `translucent` or `none` in `widgets.style.<card>.background`, the Opacity slider sets `opacity` from 0.2 to 0.95 for `translucent` cards, the Scale slider sets `scale` from 0.75 to 1.5 on the card content, and the Width and Height steppers (8 px per click) plus Reset card restore the size and style without moving the card. `solid` is the default; `translucent` and `none` are an explicit per-card opt-in.

## Widget sidebar

The sidebar parks widget cards off the desktop and slides them over the windows on demand. It opens on the bar output from the right screen edge (`widgets.sidebar.edge` set to `"left"` moves it to the left) as an overlay, so windows never reflow when it opens. Open it from the sidebar bar item or from the terminal:

```bash
qs -c noir-shell ipc call sidebar toggle
qs -c noir-shell ipc call sidebar open
qs -c noir-shell ipc call sidebar close
qs -c noir-shell ipc call sidebar status
```

`status` prints `open` or `closed`. The panel header shows the docked count plus an "Edit widgets" button that starts edit mode. Every card stays fully interactive inside, and the pin button on a hovered or keyboard-focused card undocks it back to its saved desktop spot. Escape, a click outside the panel, game mode turning on, or widgets turned off closes it; edit mode opens the sidebar automatically so desktop and docked cards can be arranged together. While closed the sidebar keeps no card content loaded and runs nothing, so opening and closing it leaves memory flat.

Dock a card by dragging it onto the open Sidebar in edit mode or by pressing D on the focused card. In edit mode each docked card has the same chrome and controls as a desktop card: a six-dot grip tab, a dashed outline, a settings gear button, a close button to remove it, and full-card dragging (drop inside to reorder, drop outside the panel to move it back to the desktop at that spot). Alt+Up and Alt+Down on a focused card reorder it without dragging. Cards stack in dock order with the newest at the bottom; undocking keeps the saved position, size and style, and Reset in the edit toolbar undocks everything. Existing saved bar layouts gain the sidebar item automatically after updating; remove it on the Bar page in Settings to hide it.

Bind a key by copying this fragment into your last-loaded Umbriel overlay, inside the `[keybinds]` table, replacing `super+w` with a free key. List the current bindings with `umbriel config get keybinds` first and pick one that is not taken:

```toml
"super+w" = { action = "spawn qs -c noir-shell ipc call sidebar toggle", allow_when_locked = true, repeat = false }
```
