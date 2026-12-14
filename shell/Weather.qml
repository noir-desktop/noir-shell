pragma Singleton

import QtQuick
import Quickshell
import "lib/weather.js" as WeatherLogic

// Fetches the Open-Meteo forecast only while the popover is open.
Singleton {
  id: root

  property int openPanels: 0
  property string state: "unconfigured"
  property var data: null
  property var lastUpdateMs: null
  property bool refreshFailed: false
  property bool inFlight: false
  property string lastLocationKey: ""
  property bool started: false

  function start(): void {
    if (started) {
      return;
    }
    started = true;
    const loc = Config.weatherLocation;
    const configured = loc !== null && loc !== undefined;
    console.log("noir-shell: weather configured=" + configured);
    lastLocationKey = locationKey();
    state = configured ? "error" : "unconfigured";
  }

  function locationKey(): string {
    const loc = Config.weatherLocation;
    if (!loc) {
      return "";
    }
    return loc.latitude + "," + loc.longitude + "|" + (loc.name || "") + "|" + Config.weatherUnits;
  }

  function setPanelOpen(open: bool): void {
    if (open) {
      openPanels++;
      if (openPanels === 1) {
        refreshTimer.start();
      }
      const key = locationKey();
      if (key !== lastLocationKey) {
        lastLocationKey = key;
        data = null;
        lastUpdateMs = null;
        refreshFailed = false;
        inFlight = false;
      }
      const loc = Config.weatherLocation;
      if (!loc) {
        state = "unconfigured";
        return;
      }
      if (WeatherLogic.isStale(lastUpdateMs, Date.now(), Config.weatherRefreshMinutes)) {
        refresh();
      } else if (data) {
        state = "ready";
      }
    } else if (openPanels > 0) {
      openPanels--;
      if (openPanels === 0) {
        refreshTimer.stop();
      }
    }
  }

  function refresh(): void {
    const loc = Config.weatherLocation;
    if (!loc) {
      state = "unconfigured";
      return;
    }
    if (inFlight) {
      return;
    }
    const url = WeatherLogic.forecastUrl({latitude: loc.latitude, longitude: loc.longitude}, Config.weatherUnits);
    if (url === null) {
      state = "error";
      return;
    }
    inFlight = true;
    if (!data) {
      state = "loading";
    }
    console.log("noir-shell: weather fetch start");
    const xhr = new XMLHttpRequest();
    xhr.timeout = 10000;
    xhr.onreadystatechange = function () {
      if (xhr.readyState !== XMLHttpRequest.DONE) {
        return;
      }
      if (!root.inFlight) {
        return;
      }
      root.inFlight = false;
      if (xhr.status !== 200) {
        console.warn("noir-shell: weather fetch failed status=" + xhr.status);
        if (!root.data) {
          root.state = "error";
        } else {
          root.refreshFailed = true;
        }
        return;
      }
      if (xhr.responseText.length > 200000) {
        console.warn("noir-shell: weather fetch failed status=" + xhr.status);
        if (!root.data) {
          root.state = "error";
        } else {
          root.refreshFailed = true;
        }
        return;
      }
      const parsed = WeatherLogic.parseForecast(xhr.responseText);
      if (parsed === null) {
        console.warn("noir-shell: weather fetch failed status=" + xhr.status);
        if (!root.data) {
          root.state = "error";
        } else {
          root.refreshFailed = true;
        }
        return;
      }
      root.data = parsed;
      root.lastUpdateMs = Date.now();
      root.refreshFailed = false;
      root.state = "ready";
      console.log("noir-shell: weather ready");
    };
    xhr.ontimeout = function () {
      if (root.inFlight) {
        root.inFlight = false;
        console.warn("noir-shell: weather fetch failed status=0");
        if (!root.data) {
          root.state = "error";
        } else {
          root.refreshFailed = true;
        }
      }
    };
    xhr.onerror = function () {
      if (root.inFlight) {
        root.inFlight = false;
        console.warn("noir-shell: weather fetch failed status=0");
        if (!root.data) {
          root.state = "error";
        } else {
          root.refreshFailed = true;
        }
      }
    };
    xhr.open("GET", url);
    xhr.send();
  }

  function retry(): void {
    const loc = Config.weatherLocation;
    if (!loc) {
      state = "unconfigured";
      return;
    }
    inFlight = false;
    refresh();
  }

  Timer {
    id: refreshTimer
    interval: 60000
    repeat: true
    running: false
    onTriggered: {
      if (root.openPanels > 0 && root.data) {
        if (WeatherLogic.isStale(root.lastUpdateMs, Date.now(), Config.weatherRefreshMinutes)) {
          root.refresh();
        }
      }
    }
  }
}
