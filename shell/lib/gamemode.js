.pragma library

// Pure helpers for game mode in the shell: while it is on, the wallpaper
// layer, the desktop widgets and the wallpaper rotation stop. The flag is
// runtime only and never reaches config.json. Tested by tst_gamemode.qml.

function normalize(value) {
    return value === true || value === "on";
}

function statusText(active) {
    return active === true ? "on" : "off";
}

function wallpaperShown(path, active) {
    return typeof path === "string" && path !== "" && active !== true;
}

function widgetsShown(anyVisible, active) {
    return anyVisible === true && active !== true;
}

function rotationRuns(wanted, active) {
    return wanted === true && active !== true;
}
