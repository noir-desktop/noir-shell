.pragma library

var TOKENS = [
  "primary", "secondary", "tertiary", "neutral", "background", "surface",
  "border", "foreground", "muted-foreground", "success", "warning", "destructive"
];

function invalidTheme(error) {
  return { valid: false, error: error, name: "", variant: "", colors: {} };
}

function parseTheme(text) {
  let theme;
  try {
    theme = JSON.parse(text);
  } catch (error) {
    return invalidTheme("expected JSON");
  }
  if (!theme || typeof theme !== "object" || Array.isArray(theme)) {
    return invalidTheme("expected a theme object");
  }
  if (theme.schema_version !== 1) {
    return invalidTheme("schema_version must be 1");
  }
  if (typeof theme.name !== "string" || !theme.name.trim()) {
    return invalidTheme("name must be a non-empty string");
  }
  if (theme.variant !== "dark" && theme.variant !== "light") {
    return invalidTheme("variant must be dark or light");
  }
  if (!theme.colors || typeof theme.colors !== "object" || Array.isArray(theme.colors)) {
    return invalidTheme("colors must be an object");
  }

  const colors = {};
  for (const token of TOKENS) {
    const color = theme.colors[token];
    if (typeof color !== "string" || !/^#[0-9a-fA-F]{6}$/.test(color) || color.length !== 7) {
      return invalidTheme(token + " must be #RRGGBB");
    }
    colors[token] = color;
  }
  return { valid: true, error: "", name: theme.name, variant: theme.variant, colors: colors };
}
