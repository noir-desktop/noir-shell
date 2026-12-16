.pragma library

var WINDOW_MS = 500;
var OVER16_MS = 17;
var OVER33_MS = 34;

var API_NAMES = [
  "Unknown",
  "Software",
  "OpenVG",
  "OpenGL",
  "Direct3D11",
  "Vulkan",
  "Metal",
  "Null",
  "Direct3D12"
];

function summarize(deltasMs) {
  if (!Array.isArray(deltasMs) || deltasMs.length === 0) {
    return { n: 0, max: 0, over16: 0, over33: 0 };
  }
  var max = 0;
  var over16 = 0;
  var over33 = 0;
  for (var i = 0; i < deltasMs.length; i++) {
    var d = deltasMs[i];
    if (d > max) {
      max = d;
    }
    if (d > OVER16_MS) {
      over16++;
    }
    if (d > OVER33_MS) {
      over33++;
    }
  }
  return { n: deltasMs.length, max: max, over16: over16, over33: over33 };
}

function formatLine(label, summary) {
  return "noir-shell: frames " + label +
    " n=" + summary.n +
    " max=" + summary.max.toFixed(1) +
    " over16=" + summary.over16 +
    " over33=" + summary.over33;
}

function apiName(code) {
  if (typeof code === "number" && code >= 0 && code < API_NAMES.length && Math.floor(code) === code) {
    return API_NAMES[code];
  }
  return "unknown";
}
