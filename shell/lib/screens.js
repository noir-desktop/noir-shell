.pragma library

function select(screens, monitor) {
  return monitor ? screens.filter(screen => screen.name === monitor) : screens;
}
