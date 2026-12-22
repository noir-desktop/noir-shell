pragma Singleton

import QtQuick
import Quickshell
import "lib/weather.js" as WeatherLogic

// Fetches the Open-Meteo forecast at shell start and every refresh interval
// while bar.weather is true and a location is set, and while a weather panel
// is open.
Singleton {
  id: root

  property int openPanels: 0
  property string state: "unconfigured"
  property var data: null
  property string dataUnits: Config.weatherUnits
  property var lastUpdateMs: null
  property bool refreshFailed: false
  property bool inFlight: false
  property var activeXhr: null
  property string lastLocationKey: ""
  property bool started: false
  property int generation: 0
  readonly property bool pluginEnabled: PluginHost.effectiveWeather
  readonly property bool backgroundRefresh: Config.barWeather && root.pluginEnabled && Config.weatherLocation !== null && Config.weatherLocation !== undefined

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
    if (root.pluginEnabled && WeatherLogic.shouldFetchAtStart(Config.barWeather, configured)) {
      refresh();
    }
  }

  function shutdownForDisable(): void {
    generation++;
    if (inFlight) {
      const xhr = activeXhr;
      activeXhr = null;
      inFlight = false;
      timeoutTimer.stop();
      if (xhr) {
        try {
          xhr.abort();
        } catch (e) {
        }
      }
    }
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
    }
  }

  function refresh(): void {
    const loc = Config.weatherLocation;
    if (!loc) {
      state = "unconfigured";
      return;
    }
    if (!root.pluginEnabled) {
      return;
    }
    if (inFlight) {
      return;
    }
    const requestUnits = Config.weatherUnits;
    const url = WeatherLogic.forecastUrl({latitude: loc.latitude, longitude: loc.longitude}, requestUnits);
    if (url === null) {
      state = "error";
      return;
    }
    inFlight = true;
    if (!data) {
      state = "loading";
    }
    console.log("noir-shell: weather fetch start");
    const gen = generation;
    const xhr = new XMLHttpRequest();
    activeXhr = xhr;
    timeoutTimer.restart();
    xhr.onreadystatechange = function () {
      if (xhr.readyState !== XMLHttpRequest.DONE) {
        return;
      }
      if (gen !== root.generation || !root.pluginEnabled) {
        return;
      }
      if (!root.inFlight || root.activeXhr !== xhr) {
        return;
      }
      timeoutTimer.stop();
      root.activeXhr = null;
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
      root.dataUnits = requestUnits;
      root.data = parsed;
      root.lastUpdateMs = Date.now();
      root.refreshFailed = false;
      root.state = "ready";
      console.log("noir-shell: weather ready");
    };
    xhr.onerror = function () {
      if (gen !== root.generation || !root.pluginEnabled) {
        return;
      }
      if (root.inFlight && root.activeXhr === xhr) {
        timeoutTimer.stop();
        root.activeXhr = null;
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
    id: timeoutTimer
    interval: 10000
    repeat: false
    onTriggered: {
      if (root.inFlight) {
        const xhr = root.activeXhr;
        root.activeXhr = null;
        root.inFlight = false;
        if (xhr) {
          xhr.abort();
        }
        console.warn("noir-shell: weather fetch failed status=0");
        if (!root.data) {
          root.state = "error";
        } else {
          root.refreshFailed = true;
        }
      }
    }
  }

  Timer {
    id: refreshTimer
    interval: 60000
    repeat: true
    running: root.openPanels > 0 || root.backgroundRefresh
    onTriggered: {
      if (root.openPanels > 0 || root.backgroundRefresh) {
        if (WeatherLogic.isStale(root.lastUpdateMs, Date.now(), Config.weatherRefreshMinutes)) {
          root.refresh();
        }
      }
    }
  }

  Connections {
    target: PluginHost
    function onEffectiveWeatherChanged(): void {
      if (!PluginHost.effectiveWeather) {
        root.shutdownForDisable();
      } else if (root.started) {
        const loc = Config.weatherLocation;
        if (loc && WeatherLogic.shouldFetchAtStart(Config.barWeather, true)) {
          root.refresh();
        }
      }
    }
  }
}
