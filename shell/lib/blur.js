.pragma library

var DEFAULT_BLUR_BACKEND = "region";
var BLUR_BACKENDS = ["region", "rule"];

function isBlurBackend(value) {
  return typeof value === "string" && BLUR_BACKENDS.indexOf(value) !== -1;
}

function backendOf(raw) {
  return isBlurBackend(raw) ? raw : DEFAULT_BLUR_BACKEND;
}

function usesRegion(blurOn, backend) {
  return blurOn === true && backendOf(backend) === "region";
}

function namespaceFor(base, blurOn, backend) {
  if (blurOn === true && backendOf(backend) === "rule") {
    return base;
  }
  return base + "-noblur";
}

function clampRadius(radius, width, height) {
  if (typeof radius !== "number" || !isFinite(radius) || radius <= 0) {
    return 0;
  }
  if (typeof width !== "number" || !isFinite(width) || width <= 0) {
    return 0;
  }
  if (typeof height !== "number" || !isFinite(height) || height <= 0) {
    return 0;
  }
  var maxRadius = Math.floor(Math.min(width, height) / 2);
  if (maxRadius <= 0) {
    return 0;
  }
  return Math.max(0, Math.min(Math.floor(radius), maxRadius));
}
