import QtQuick
import QtTest
import "../shell/lib/weather.js" as Weather

TestCase {
  name: "WeatherLogic"
  function test_widget_temperature_units() {
    compare(Weather.convertTemperature(25, "metric", "imperial"), 77);
    compare(Weather.convertTemperature(77, "imperial", "metric"), 25);
    compare(Weather.convertTemperature(-40, "imperial", "metric"), -40);
    compare(Weather.convertTemperature(23, "metric", "auto"), 23);
    compare(Weather.convertTemperature(null, "metric", "imperial"), null);
  }

  function test_forecast_url() {
    compare(Weather.forecastUrl({latitude: -23.55, longitude: -46.63}, "metric"), "https://api.open-meteo.com/v1/forecast?latitude=-23.55&longitude=-46.63&current=temperature_2m,apparent_temperature,relative_humidity_2m,pressure_msl,wind_speed_10m,weather_code,is_day,uv_index&hourly=temperature_2m,weather_code,is_day&timezone=auto&forecast_days=2");
    compare(Weather.forecastUrl({latitude: -23.55, longitude: -46.63}, "imperial"), "https://api.open-meteo.com/v1/forecast?latitude=-23.55&longitude=-46.63&current=temperature_2m,apparent_temperature,relative_humidity_2m,pressure_msl,wind_speed_10m,weather_code,is_day,uv_index&hourly=temperature_2m,weather_code,is_day&timezone=auto&forecast_days=2&temperature_unit=fahrenheit&wind_speed_unit=mph");
    compare(Weather.forecastUrl({latitude: "x", longitude: 1}, "metric"), null);
  }
  function test_parse_forecast() {
    var hourly_times = [];
    var hourly_temp = [];
    var hourly_code = [];
    var hourly_day = [];
    var base = ["2026-12-12T14:00", "2026-12-12T15:00", "2026-12-12T16:00", "2026-12-12T17:00", "2026-12-12T18:00", "2026-12-12T19:00", "2026-12-12T20:00", "2026-12-12T21:00", "2026-12-12T22:00", "2026-12-12T23:00", "2026-12-13T00:00", "2026-12-13T01:00", "2026-12-13T02:00"];
    for (var i = 0; i < base.length; i++) {
      hourly_times.push(base[i]);
      hourly_temp.push(20 + i);
      hourly_code.push(0);
      hourly_day.push(1);
    }
    var obj = {current: {time: "2026-12-12T15:42", temperature_2m: 19.2, apparent_temperature: 18.1, relative_humidity_2m: 62, pressure_msl: 1014, wind_speed_10m: 12.4, weather_code: 0, is_day: 1, uv_index: 3.2}, hourly: {time: hourly_times, temperature_2m: hourly_temp, weather_code: hourly_code, is_day: hourly_day}};
    var out = Weather.parseForecast(JSON.stringify(obj));
    verify(out !== null);
    compare(out.current.temperature, 19);
    compare(out.hours.length, 4);
    compare(out.hours[0].time, "16:00");
    compare(out.hours[3].time, "19:00");
    compare(Weather.parseForecast(""), null);
    compare(Weather.parseForecast("not json"), null);
    compare(Weather.parseForecast('{"hourly":{}}'), null);
  }
  function test_condition_text() {
    compare(Weather.conditionText(0), "Clear sky");
    compare(Weather.conditionText(999), "Unknown");
    compare(Weather.conditionText("x"), "Unknown");
  }
  function test_condition_short() {
    compare(Weather.conditionShort(0), "Clear");
    compare(Weather.conditionShort(95), "Storm");
  }
  function test_icon_name() {
    compare(Weather.iconName(0, true), "sun");
    compare(Weather.iconName(0, false), "moon");
    compare(Weather.iconName(2, false), "cloud-moon");
    compare(Weather.iconName(61, false), "cloud-rain");
    compare(Weather.iconName(95, true), "cloud-lightning");
    compare(Weather.iconName(999, true), "cloud");
  }
  function test_unit_labels() {
    var m = Weather.unitLabels("metric");
    compare(m.temperature, "°C");
    compare(m.wind, "km/h");
    var im = Weather.unitLabels("imperial");
    compare(im.temperature, "°F");
    compare(im.wind, "mph");
  }
  function test_format_temperature() {
    compare(Weather.formatTemperature(18.6), "19°");
    compare(Weather.formatTemperature(-0.4), "0°");
    compare(Weather.formatTemperature(null), "--");
  }
  function test_format_degrees() {
    compare(Weather.formatDegrees(18.6), "19");
    compare(Weather.formatDegrees(-0.4), "0");
    compare(Weather.formatDegrees(null), "--");
  }
  function test_location_label() {
    compare(Weather.locationLabel({latitude: -23.55, longitude: -46.63, name: ""}), "-23.55, -46.63");
    compare(Weather.locationLabel({latitude: -23.55, longitude: -46.63, name: "São Paulo"}), "São Paulo");
  }
  function test_is_stale() {
    verify(Weather.isStale(null, 1000, 30));
    verify(!Weather.isStale(1000, 1000 + 29 * 60000, 30));
    verify(Weather.isStale(1000, 1000 + 30 * 60000, 30));
  }
  function test_age_text() {
    compare(Weather.ageText(null, 1000), "");
    compare(Weather.ageText(1000, 1000 + 30000), "Updated just now");
    compare(Weather.ageText(1000, 1000 + 12 * 60000), "Updated 12 min ago");
    compare(Weather.ageText(1000, 1000 + 2 * 3600000), "Updated 2 h ago");
  }
  function test_should_fetch_at_start() {
    verify(Weather.shouldFetchAtStart(true, true));
    verify(!Weather.shouldFetchAtStart(true, false));
    verify(!Weather.shouldFetchAtStart(false, true));
    verify(!Weather.shouldFetchAtStart(false, false));
    verify(!Weather.shouldFetchAtStart(undefined, true));
    verify(!Weather.shouldFetchAtStart(true, null));
    verify(!Weather.shouldFetchAtStart("true", true));
  }
  function test_view_state() {
    compare(Weather.viewState(false, false, false), "unconfigured");
    compare(Weather.viewState(true, true, true), "ready");
    compare(Weather.viewState(true, true, false), "loading");
    compare(Weather.viewState(true, false, false), "error");
    compare(Weather.viewState(true, false, true), "ready");
  }
}
