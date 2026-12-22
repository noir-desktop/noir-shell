.pragma library

var CURRENT_FIELDS = "current=temperature_2m,apparent_temperature,relative_humidity_2m,pressure_msl,wind_speed_10m,weather_code,is_day,uv_index";
var HOURLY_FIELDS = "hourly=temperature_2m,weather_code,is_day";

function isFiniteNumber(value) {
  return typeof value === "number" && isFinite(value);
}

function forecastUrl(location, units) {
  if (!location || !isFiniteNumber(location.latitude) || !isFiniteNumber(location.longitude)) {
    return null;
  }
  var url = "https://api.open-meteo.com/v1/forecast?latitude=" + location.latitude + "&longitude=" + location.longitude + "&" + CURRENT_FIELDS + "&" + HOURLY_FIELDS + "&timezone=auto&forecast_days=2";
  if (units === "imperial") {
    url += "&temperature_unit=fahrenheit&wind_speed_unit=mph";
  }
  return url;
}

function conditionText(code) {
  if (typeof code !== "number" || !isFinite(code)) {
    return "Unknown";
  }
  if (code === 0) {
    return "Clear sky";
  }
  if (code === 1) {
    return "Mainly clear";
  }
  if (code === 2) {
    return "Partly cloudy";
  }
  if (code === 3) {
    return "Overcast";
  }
  if (code === 45 || code === 48) {
    return "Fog";
  }
  if (code >= 51 && code <= 57) {
    return "Drizzle";
  }
  if ((code >= 61 && code <= 67) || (code >= 80 && code <= 82)) {
    if (code >= 80) {
      return "Rain showers";
    }
    return "Rain";
  }
  if ((code >= 71 && code <= 77) || code === 85 || code === 86) {
    if (code === 85 || code === 86) {
      return "Snow showers";
    }
    return "Snow";
  }
  if (code >= 95 && code <= 99) {
    return "Thunderstorm";
  }
  return "Unknown";
}

function conditionShort(code) {
  if (typeof code !== "number" || !isFinite(code)) {
    return "Unknown";
  }
  if (code === 0) {
    return "Clear";
  }
  if (code === 1) {
    return "Mostly clear";
  }
  if (code === 2) {
    return "Partly cloudy";
  }
  if (code === 3) {
    return "Cloudy";
  }
  if (code === 45 || code === 48) {
    return "Fog";
  }
  if (code >= 51 && code <= 57) {
    return "Drizzle";
  }
  if (code >= 61 && code <= 67) {
    return "Rain";
  }
  if (code >= 71 && code <= 77) {
    return "Snow";
  }
  if (code >= 80 && code <= 82) {
    return "Showers";
  }
  if (code === 85 || code === 86) {
    return "Snow showers";
  }
  if (code >= 95 && code <= 99) {
    return "Storm";
  }
  return "Unknown";
}

function iconName(code, isDay) {
  if (typeof code !== "number" || !isFinite(code)) {
    return "cloud";
  }
  var day = isDay === true;
  if (code === 0) {
    return day ? "sun" : "moon";
  }
  if (code === 1 || code === 2) {
    return day ? "cloud-sun" : "cloud-moon";
  }
  if (code === 3) {
    return "cloud";
  }
  if (code === 45 || code === 48) {
    return "cloud-fog";
  }
  if (code >= 51 && code <= 57) {
    return "cloud-drizzle";
  }
  if ((code >= 61 && code <= 67) || (code >= 80 && code <= 82)) {
    return "cloud-rain";
  }
  if ((code >= 71 && code <= 77) || code === 85 || code === 86) {
    return "cloud-snow";
  }
  if (code >= 95 && code <= 99) {
    return "cloud-lightning";
  }
  return "cloud";
}

function convertTemperature(value, sourceUnits, targetUnits) {
  if (!isFiniteNumber(value)) {
    return null;
  }
  if (targetUnits === "auto" || sourceUnits === targetUnits) {
    return value;
  }
  return targetUnits === "imperial" ? value * 9 / 5 + 32 : (value - 32) * 5 / 9;
}

function unitLabels(units) {
  if (units === "imperial") {
    return {temperature: "°F", wind: "mph", pressure: "hPa"};
  }
  return {temperature: "°C", wind: "km/h", pressure: "hPa"};
}

function formatTemperature(value) {
  if (!isFiniteNumber(value)) {
    return "--";
  }
  var rounded = Math.round(value);
  if (rounded === 0) {
    rounded = 0;
  }
  return rounded + "°";
}

function formatDegrees(value) {
  if (!isFiniteNumber(value)) {
    return "--";
  }
  var rounded = Math.round(value);
  if (rounded === 0) {
    rounded = 0;
  }
  return String(rounded);
}

function locationLabel(location) {
  if (location && typeof location.name === "string" && location.name !== "") {
    return location.name;
  }
  if (location && isFiniteNumber(location.latitude) && isFiniteNumber(location.longitude)) {
    return location.latitude.toFixed(2) + ", " + location.longitude.toFixed(2);
  }
  return "";
}

function shouldFetchAtStart(barWeather, locationConfigured) {
  return barWeather === true && locationConfigured === true;
}

function isStale(lastUpdateMs, nowMs, refreshMinutes) {
  if (lastUpdateMs === null || lastUpdateMs === undefined) {
    return true;
  }
  if (!isFiniteNumber(lastUpdateMs) || !isFiniteNumber(nowMs) || !isFiniteNumber(refreshMinutes)) {
    return true;
  }
  return (nowMs - lastUpdateMs) >= refreshMinutes * 60000;
}

function ageText(lastMs, nowMs) {
  if (lastMs === null || lastMs === undefined) {
    return "";
  }
  var diff = nowMs - lastMs;
  if (diff < 60000) {
    return "Updated just now";
  }
  if (diff < 3600000) {
    return "Updated " + Math.floor(diff / 60000) + " min ago";
  }
  return "Updated " + Math.floor(diff / 3600000) + " h ago";
}

function viewState(configured, inFlight, hasData) {
  if (!configured) {
    return "unconfigured";
  }
  if (hasData) {
    return "ready";
  }
  if (inFlight) {
    return "loading";
  }
  return "error";
}

function parseForecast(text) {
  if (typeof text !== "string" || text === "" || text.length > 200000) {
    return null;
  }
  var parsed;
  try {
    parsed = JSON.parse(text);
  } catch (error) {
    return null;
  }
  if (!parsed || typeof parsed !== "object" || !parsed.current || typeof parsed.current !== "object") {
    return null;
  }
  var current = parsed.current;
  if (!isFiniteNumber(current.temperature_2m)) {
    return null;
  }
  var hourly = parsed.hourly || {};
  var times = Array.isArray(hourly.time) ? hourly.time : [];
  var temps = Array.isArray(hourly.temperature_2m) ? hourly.temperature_2m : [];
  var codes = Array.isArray(hourly.weather_code) ? hourly.weather_code : [];
  var days = Array.isArray(hourly.is_day) ? hourly.is_day : [];
  var currentTime = typeof current.time === "string" ? current.time : "";
  var start = 0;
  while (start < times.length && times[start] <= currentTime) {
    start++;
  }
  var hours = [];
  for (var i = start; i < times.length && hours.length < 4; i += 1) {
    var label = typeof times[i] === "string" && times[i].length >= 16 ? times[i].substring(11, 16) : "--:--";
    hours.push({
      time: label,
      temperature: isFiniteNumber(temps[i]) ? Math.round(temps[i]) : null,
      code: isFiniteNumber(codes[i]) ? codes[i] : null,
      isDay: days[i] === 1
    });
  }
  return {
    current: {
      temperature: Math.round(current.temperature_2m),
      feelsLike: isFiniteNumber(current.apparent_temperature) ? Math.round(current.apparent_temperature) : null,
      humidity: isFiniteNumber(current.relative_humidity_2m) ? Math.round(current.relative_humidity_2m) : null,
      windSpeed: isFiniteNumber(current.wind_speed_10m) ? Math.round(current.wind_speed_10m * 10) / 10 : null,
      pressure: isFiniteNumber(current.pressure_msl) ? Math.round(current.pressure_msl) : null,
      uvIndex: isFiniteNumber(current.uv_index) ? Math.round(current.uv_index * 10) / 10 : null,
      code: isFiniteNumber(current.weather_code) ? current.weather_code : null,
      isDay: current.is_day === 1
    },
    hours: hours
  };
}
