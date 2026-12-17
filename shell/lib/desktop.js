.pragma library

// Desktop context menu helpers. The overlay menu in DesktopMenu.qml
// positions itself with clampMenuPosition and only answers requests for
// its own output. Tested without a compositor by tst_desktop.
function isFiniteNumber(value) {
  return typeof value === "number" && isFinite(value);
}

function clampMenuPosition(x, y, cardWidth, cardHeight, screenWidth, screenHeight) {
  if (!isFiniteNumber(x) || !isFiniteNumber(y) || !isFiniteNumber(cardWidth)
    || !isFiniteNumber(cardHeight) || !isFiniteNumber(screenWidth) || !isFiniteNumber(screenHeight)) {
    return {x: 0, y: 0};
  }
  var maxX = Math.max(0, screenWidth - cardWidth);
  var maxY = Math.max(0, screenHeight - cardHeight);
  var nextX = Math.round(x);
  var nextY = Math.round(y);
  if (nextX < 0) {
    nextX = 0;
  }
  if (nextY < 0) {
    nextY = 0;
  }
  if (nextX > maxX) {
    nextX = maxX;
  }
  if (nextY > maxY) {
    nextY = maxY;
  }
  return {x: nextX, y: nextY};
}

function isMenuOutput(requested, own) {
  return typeof requested === "string" && requested !== "" && requested === own;
}
