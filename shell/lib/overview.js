.pragma library

// Tab rules for the Overview popover. Pure logic, tested without a
// compositor. The tab row shows when two or more tabs exist; the active
// tab underline is built now and used as soon as a second tab registers.

function tabRowVisible(tabs) {
  return Array.isArray(tabs) && tabs.length >= 2;
}

function nextTab(current, delta, count) {
  if (typeof count !== "number" || !isFinite(count) || count <= 0) {
    return 0;
  }
  return ((current + delta) % count + count) % count;
}
