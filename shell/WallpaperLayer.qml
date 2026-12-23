import QtQuick
import Quickshell
import Quickshell.Wayland
import "lib/gamemode.js" as GameModeLogic
import "lib/wallpaper.js" as WallpaperLogic

// Background wallpaper layer per screen with smooth dual-image cross-fade.
PanelWindow {
  id: root

  required property var modelData

  property bool showingA: true
  property string pendingSource: ""

  readonly property string activeUrl: Wallpaper.currentPath !== "" ? "file://" + Wallpaper.currentPath : ""
  // Decode at the output size in device pixels; PreserveAspectCrop then
  // scales the file to cover it instead of keeping the full resolution.
  readonly property int decodeWidth: modelData ? Math.max(1, Math.round(modelData.width * modelData.devicePixelRatio)) : 0
  readonly property int decodeHeight: modelData ? Math.max(1, Math.round(modelData.height * modelData.devicePixelRatio)) : 0
  readonly property int fadeMs: Motion.speed("panel") === 0 ? 0 : Motion.duration(400, "panel")
  // Wallpaper fit from Config: fill crops, fit letterboxes on Theme.background,
  // center pads and tile repeats. Changes apply without a restart or flash.
  readonly property int layerFillMode: {
    const mode = WallpaperLogic.fillModeFor(Config.wallpaperFit);
    if (mode === "PreserveAspectFit") {
      return Image.PreserveAspectFit;
    }
    if (mode === "Pad") {
      return Image.Pad;
    }
    if (mode === "Tile") {
      return Image.Tile;
    }
    return Image.PreserveAspectCrop;
  }

  screen: modelData
  anchors {
    left: true
    right: true
    top: true
    bottom: true
  }
  WlrLayershell.layer: WlrLayer.Background
  WlrLayershell.namespace: "noir-shell-wallpaper"
  exclusionMode: ExclusionMode.Ignore
  color: Theme.background
  visible: GameModeLogic.wallpaperShown(Wallpaper.currentPath, GameMode.active)

  function loadTarget(url: string): void {
    if (url === "") {
      return;
    }
    if (imageA.source === "" && imageB.source === "") {
      imageA.source = url;
      imageA.opacity = 1;
      imageB.opacity = 0;
      showingA = true;
      return;
    }
    pendingSource = url;
    if (showingA) {
      if (imageB.source === url && imageB.status === Image.Ready) {
        crossFade(false);
      } else {
        imageB.source = url;
      }
    } else {
      if (imageA.source === url && imageA.status === Image.Ready) {
        crossFade(true);
      } else {
        imageA.source = url;
      }
    }
  }

  // The image that is no longer shown drops its texture, so the output keeps
  // one decoded wallpaper instead of two.
  function releaseHidden(): void {
    if (showingA) {
      imageB.source = "";
    } else {
      imageA.source = "";
    }
  }

  function crossFade(toA: bool): void {
    showingA = toA;
    pendingSource = "";
    fadeAnim.stop();
    if (fadeMs === 0) {
      imageA.opacity = toA ? 1 : 0;
      imageB.opacity = toA ? 0 : 1;
      releaseHidden();
      return;
    }
    animA.to = toA ? 1 : 0;
    animB.to = toA ? 0 : 1;
    fadeAnim.restart();
  }

  onActiveUrlChanged: loadTarget(activeUrl)
  Component.onCompleted: {
    if (activeUrl !== "") {
      loadTarget(activeUrl);
    }
  }

  ParallelAnimation {
    id: fadeAnim

    onFinished: root.releaseHidden()

    NumberAnimation {
      id: animA

      target: imageA
      property: "opacity"
      duration: root.fadeMs
      easing.type: Easing.InOutCubic
    }

    NumberAnimation {
      id: animB

      target: imageB
      property: "opacity"
      duration: root.fadeMs
      easing.type: Easing.InOutCubic
    }
  }

  Image {
    id: imageA

    anchors.fill: parent
    fillMode: root.layerFillMode
    sourceSize.width: root.decodeWidth
    sourceSize.height: root.decodeHeight
    asynchronous: true
    smooth: true
    opacity: 1
    onStatusChanged: {
      if (status === Image.Ready && !root.showingA && root.pendingSource === source.toString()) {
        root.crossFade(true);
      }
    }
  }

  Image {
    id: imageB

    anchors.fill: parent
    fillMode: root.layerFillMode
    sourceSize.width: root.decodeWidth
    sourceSize.height: root.decodeHeight
    asynchronous: true
    smooth: true
    opacity: 0
    onStatusChanged: {
      if (status === Image.Ready && root.showingA && root.pendingSource === source.toString()) {
        root.crossFade(false);
      }
    }
  }

  MouseArea {
    anchors.fill: parent
    acceptedButtons: Qt.RightButton
    cursorShape: Qt.ArrowCursor
    onClicked: mouse => {
      if (mouse.button === Qt.RightButton && root.modelData) {
        Desktop.request(root.modelData.name, mouse.x, mouse.y);
      }
    }
  }
}
