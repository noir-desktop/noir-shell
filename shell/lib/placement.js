.pragma library

var opposite = { top: "bottom", bottom: "top", left: "right", right: "left" };

function barEdge(value) {
  return Object.prototype.hasOwnProperty.call(opposite, value) ? value : "bottom";
}

function panelEdge(edge) {
  return opposite[edge];
}
