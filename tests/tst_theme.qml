import QtQuick
import QtTest
import "../shell/lib/theme.js" as ThemeLogic

TestCase {
  name: "ParseTheme"

  function theme() {
    return {
      schema_version: 1, name: "Example", variant: "light",
      colors: {
        primary: "#112233", secondary: "#112233", tertiary: "#112233",
        neutral: "#112233", background: "#112233", surface: "#112233",
        border: "#112233", foreground: "#112233", "muted-foreground": "#112233",
        success: "#112233", warning: "#112233", destructive: "#112233"
      }
    };
  }

  function test_valid_theme() {
    const input = theme();
    input.extra = true;
    input.colors.extra = "ignored";
    input.colors.primary = "#aAbBcC";
    const result = ThemeLogic.parseTheme(JSON.stringify(input));
    verify(result.valid, result.error);
    compare(result.name, "Example");
    compare(result.variant, "light");
    compare(result.colors.primary, "#aAbBcC");
    compare(Object.keys(result.colors).length, 12);
    compare(ThemeLogic.TOKENS.length, 12);
  }

  function test_missing_token() {
    const input = theme();
    delete input.colors["muted-foreground"];
    const result = ThemeLogic.parseTheme(JSON.stringify(input));
    verify(!result.valid);
    verify(result.error.includes("muted-foreground"));
  }

  function test_invalid_color_data() {
    return [
      { tag: "functional", value: "rgb(1,2,3)" },
      { tag: "short", value: "#FFF" },
      { tag: "invalid hex", value: "#GGGGGG" },
      { tag: "number", value: 42 },
      { tag: "newline", value: "#112233\n" }
    ];
  }

  function test_invalid_color(data) {
    const input = theme();
    input.colors.border = data.value;
    const result = ThemeLogic.parseTheme(JSON.stringify(input));
    verify(!result.valid);
    verify(result.error.includes("border"));
  }

  function test_invalid_metadata() {
    for (const [key, value] of [["name", undefined], ["name", " "],
                                ["variant", "sepia"], ["schema_version", 2],
                                ["colors", []]]) {
      const input = theme();
      input[key] = value;
      const result = ThemeLogic.parseTheme(JSON.stringify(input));
      verify(!result.valid);
      verify(result.error.includes(key));
    }
  }

  function test_invalid_document() {
    for (const text of ["invalid", "[]", "null"]) {
      const result = ThemeLogic.parseTheme(text);
      verify(!result.valid);
      verify(result.error.length > 0);
    }
  }
}
