import QtQuick
import QtTest
import "../shell/lib/theme.js" as ThemeLogic

TestCase {
  name: "ShippedThemes"

  function test_palette_data() {
    return [
      { tag: "dark", file: "noir", colors: [
        "#F5A623", "#34D399", "#79C0FF", "#121214", "#0B0B0C", "#121214",
        "#222226", "#F4F4F5", "#A1A1AA", "#34D399", "#FACF9E", "#FFB7B0"
      ] },
      { tag: "light", file: "noir-light", colors: [
        "#865700", "#0B7656", "#0663D0", "#F1EFEA", "#FBFAF7", "#F1EFEA",
        "#DCD8CF", "#1C1A17", "#5E5A53", "#0B7656", "#8A5300", "#B42318"
      ] }
    ];
  }

  function test_palette(data) {
    const request = new XMLHttpRequest();
    request.open("GET", Qt.resolvedUrl("../shell/themes/" + data.file + ".json"));
    request.send();
    tryCompare(request, "readyState", XMLHttpRequest.DONE);
    verify(request.responseText.length > 0, data.file + ".json is missing or empty");

    const result = ThemeLogic.parseTheme(request.responseText);
    verify(result.valid, result.error);
    compare(result.variant, data.tag);
    const rawColors = JSON.parse(request.responseText).colors;
    compare(Object.keys(rawColors).sort(), ThemeLogic.TOKENS.slice().sort());
    for (let index = 0; index < ThemeLogic.TOKENS.length; index++) {
      compare(result.colors[ThemeLogic.TOKENS[index]], data.colors[index]);
    }
  }
}
