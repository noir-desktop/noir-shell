pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Wayland
import "lib/carousel.js" as Carousel
import "lib/frame.js" as FrameLogic
import "lib/wallpaper.js" as WallpaperLogic
import "lib/widgets.js" as WidgetsLogic
import "ui" as Ui

// Full-screen wallpaper carousel (variant B): one shared selection across
// every output, an opaque backdrop of the highlighted wallpaper, flat 16:9
// cards on the controls output, Enter to apply, Escape to discard.
Scope {
  id: root

  property bool daemonActive: false
  property int currentIndex: 0
  property string previewFit: "fill"

  readonly property var files: Wallpaper.files || []
  readonly property int count: files.length
  readonly property string currentFile: (currentIndex >= 0 && currentIndex < count) ? files[currentIndex] : ""
  readonly property var slotIndexes: Carousel.slots(count, currentIndex)
  readonly property var controlsScreen: WidgetsLogic.widgetScreen(Quickshell.screens, Config.barMonitor)
  readonly property string controlsScreenName: controlsScreen !== null && controlsScreen !== undefined ? controlsScreen.name : ""
  readonly property bool animate: Motion.speed("panel") !== 0
  readonly property int backdropFillMode: {
    const mode = WallpaperLogic.fillModeFor(root.previewFit);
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

  function fullPath(file: string): string {
    const resolved = WallpaperLogic.resolvePath(Config.wallpaperDirectory, file, Wallpaper.home);
    return resolved !== "" ? "file://" + resolved : "";
  }

  function step(delta: int): void {
    if (root.count === 0) {
      return;
    }
    root.currentIndex = Carousel.wrapIndex(root.currentIndex, delta, root.count);
  }

  function applyCurrent(): void {
    if (root.currentFile === "") {
      return;
    }
    Wallpaper.select(root.currentFile);
    if (root.previewFit !== Config.wallpaperFit) {
      Config.setKey(["wallpaper", "fit"], root.previewFit);
    }
    Wallpaper.closePicker();
  }

  function discard(): void {
    Wallpaper.closePicker();
  }

  function resetOnOpen(): void {
    root.previewFit = Config.wallpaperFit;
    const list = Wallpaper.files || [];
    const idx = list.indexOf(Wallpaper.currentFile);
    root.currentIndex = idx >= 0 ? idx : 0;
  }

  Connections {
    target: Wallpaper
    function onPickerOpenChanged(): void {
      if (Wallpaper.pickerOpen) {
        root.resetOnOpen();
      }
    }
    function onFilesChanged(): void {
      if (!Wallpaper.pickerOpen) {
        return;
      }
      const list = Wallpaper.files || [];
      if (list.length === 0) {
        root.currentIndex = 0;
        return;
      }
      if (root.currentIndex < 0 || root.currentIndex >= list.length) {
        root.currentIndex = 0;
      }
    }
  }

  Component.onCompleted: {
    if (Wallpaper.pickerOpen) {
      root.resetOnOpen();
    }
  }

  Variants {
    model: Quickshell.screens

    PanelWindow {
      id: win

      required property ShellScreen modelData

      readonly property bool isControls: win.modelData !== null && win.modelData !== undefined && win.modelData.name === root.controlsScreenName
      readonly property var frameGeom: FrameLogic.computeInsets({
        screenWidth: win.modelData ? win.modelData.width : 0,
        screenHeight: win.modelData ? win.modelData.height : 0,
        style: Config.frameStyle,
        layout: Config.barLayout,
        singleEdge: FrameLogic.EDGES.indexOf(Quickshell.env("NOIR_SHELL_BAR_EDGE")) !== -1
          ? Quickshell.env("NOIR_SHELL_BAR_EDGE")
          : "bottom",
        barHeight: Config.barHeight,
        barHeightExplicit: Config.barHeightExplicit,
        frameBorder: Config.frameBorder,
        frameRadius: Config.frameRadius
      })
      readonly property int areaWidth: win.modelData.width - win.frameGeom.insets.left - win.frameGeom.insets.right
      readonly property int areaHeight: win.modelData.height - win.frameGeom.insets.top - win.frameGeom.insets.bottom
      readonly property real uiScale: Math.min(win.areaWidth / 1832, win.areaHeight / 1008)
      readonly property int decodeWidth: win.modelData ? Math.max(1, Math.round(win.modelData.width * win.modelData.devicePixelRatio)) : 0
      readonly property int decodeHeight: win.modelData ? Math.max(1, Math.round(win.modelData.height * win.modelData.devicePixelRatio)) : 0
      readonly property int fadeMs: root.animate ? 200 : 0
      readonly property string targetUrl: root.currentFile !== "" ? root.fullPath(root.currentFile) : ""
      property bool showingA: true
      property string pendingSource: ""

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

      onTargetUrlChanged: win.loadTarget(win.targetUrl)
      Component.onCompleted: {
        if (win.targetUrl !== "") {
          win.loadTarget(win.targetUrl);
        }
        if (win.isControls) {
          keyScope.forceActiveFocus(Qt.PopupFocusReason);
        }
      }
      onVisibleChanged: {
        if (visible && win.isControls) {
          keyScope.forceActiveFocus(Qt.PopupFocusReason);
        }
      }

      screen: win.modelData
      anchors {
        top: true
        left: true
      }
      margins {
        top: win.frameGeom.insets.top
        left: win.frameGeom.insets.left
      }
      implicitWidth: win.areaWidth
      implicitHeight: win.areaHeight
      exclusionMode: ExclusionMode.Ignore
      color: Theme.background
      visible: Wallpaper.pickerOpen
      WlrLayershell.layer: WlrLayer.Top
      WlrLayershell.namespace: "noir-shell-wallpaper-carousel"
      WlrLayershell.keyboardFocus: win.isControls ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

      ParallelAnimation {
        id: fadeAnim

        onFinished: win.releaseHidden()

        NumberAnimation {
          id: animA

          target: imageA
          property: "opacity"
          duration: win.fadeMs
          easing.type: Easing.InOutCubic
        }

        NumberAnimation {
          id: animB

          target: imageB
          property: "opacity"
          duration: win.fadeMs
          easing.type: Easing.InOutCubic
        }
      }

      Item {
        id: backdrop

        anchors.fill: parent

        Image {
          id: imageA

          anchors.fill: parent
          fillMode: root.backdropFillMode
          sourceSize.width: win.decodeWidth
          sourceSize.height: win.decodeHeight
          asynchronous: true
          smooth: true
          cache: false
          opacity: 1
          onStatusChanged: {
            if (status === Image.Ready && !win.showingA && win.pendingSource === source.toString()) {
              win.crossFade(true);
            } else if (status === Image.Error && source.toString() !== "") {
              source = "";
            }
          }
        }

        Image {
          id: imageB

          anchors.fill: parent
          fillMode: root.backdropFillMode
          sourceSize.width: win.decodeWidth
          sourceSize.height: win.decodeHeight
          asynchronous: true
          smooth: true
          cache: false
          opacity: 0
          onStatusChanged: {
            if (status === Image.Ready && win.showingA && win.pendingSource === source.toString()) {
              win.crossFade(false);
            } else if (status === Image.Error && source.toString() !== "") {
              source = "";
            }
          }
        }

        Rectangle {
          anchors.fill: parent
          radius: Config.frameRadius
          color: Qt.alpha(Theme.background, 0.45)
        }
      }

      MouseArea {
        anchors.fill: parent
        onClicked: root.discard()
      }

      Text {
        visible: win.isControls && root.count === 0
        anchors.centerIn: parent
        color: Theme.mutedForeground
        font.family: "Inter"
        font.pixelSize: 14
        text: qsTr("No wallpapers in this folder")
      }

      Item {
        id: keyScope

        anchors.fill: parent
        focus: win.isControls
        visible: false

        Keys.onPressed: event => {
          if (event.key === Qt.Key_Escape) {
            root.discard();
            event.accepted = true;
          } else if (event.key === Qt.Key_Left) {
            root.step(-1);
            event.accepted = true;
          } else if (event.key === Qt.Key_Right) {
            root.step(1);
            event.accepted = true;
          } else if (event.key === Qt.Key_Home) {
            root.currentIndex = 0;
            event.accepted = true;
          } else if (event.key === Qt.Key_End) {
            root.currentIndex = Math.max(0, root.count - 1);
            event.accepted = true;
          } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
            root.applyCurrent();
            event.accepted = true;
          }
        }
      }

      Item {
        visible: win.isControls && root.count > 0
        anchors.fill: parent

        MouseArea {
          anchors.fill: parent
        }

        Item {
          id: cardsViewport

          anchors.centerIn: parent
          width: parent.width
          height: Math.round(495 * win.uiScale)
          clip: true

          Row {
            anchors.centerIn: parent
            spacing: Math.round(28 * win.uiScale)

            Repeater {
              model: 5

              Item {
                id: slotWrap

                required property int index

                readonly property int slotFile: root.slotIndexes[slotWrap.index]
                readonly property bool valid: slotWrap.slotFile >= 0 && slotWrap.slotFile < root.count
                readonly property string file: slotWrap.valid ? root.files[slotWrap.slotFile] : ""
                readonly property bool isSelected: slotWrap.valid && slotWrap.slotFile === root.currentIndex
                readonly property bool isSaved: slotWrap.valid && slotWrap.file === Wallpaper.currentFile

                width: Math.round((slotWrap.isSelected ? 880 : 360) * win.uiScale)
                height: Math.round((slotWrap.isSelected ? 495 : 203) * win.uiScale)
                opacity: slotWrap.valid ? 1 : 0

                Behavior on x {
                  enabled: root.animate
                  NumberAnimation {
                    duration: 220
                    easing.type: Easing.OutCubic
                  }
                }
                Behavior on opacity {
                  enabled: root.animate
                  NumberAnimation {
                    duration: 200
                  }
                }

                Accessible.role: Accessible.Button
                Accessible.name: slotWrap.file

                Rectangle {
                  visible: slotWrap.valid
                  anchors.fill: parent
                  radius: Math.round((slotWrap.isSelected ? 24 : 20) * win.uiScale)
                  color: slotWrap.isSelected ? Theme.elevated : Qt.tint(Theme.elevated, Qt.alpha(Theme.background, 0.3))
                  border.width: slotWrap.isSelected ? 2 : 1
                  border.color: slotWrap.isSelected ? Theme.primary : Theme.border
                  clip: true

                  Image {
                    id: cardImage

                    anchors.fill: parent
                    source: slotWrap.valid ? root.fullPath(slotWrap.file) : ""
                    sourceSize.width: 880
                    sourceSize.height: 495
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                    smooth: true
                    onStatusChanged: {
                      if (status === Image.Error) {
                        source = "";
                      }
                    }
                  }

                  Rectangle {
                    visible: cardFallbackIcon.visible
                    anchors.fill: parent
                    color: Theme.elevated
                  }

                  Ui.Icon {
                    id: cardFallbackIcon

                    visible: slotWrap.valid && cardImage.status === Image.Error
                    anchors.centerIn: parent
                    width: 24
                    height: 24
                    name: "image"
                    tint: Theme.mutedForeground
                  }

                  Rectangle {
                    id: savedBadge

                    visible: slotWrap.isSaved
                    anchors.top: parent.top
                    anchors.right: parent.right
                    anchors.topMargin: Math.round(16 * win.uiScale)
                    anchors.rightMargin: Math.round(16 * win.uiScale)
                    width: Math.round(32 * win.uiScale)
                    height: Math.round(32 * win.uiScale)
                    radius: width / 2
                    color: Theme.primary

                    Ui.Icon {
                      anchors.centerIn: parent
                      width: Math.round(16 * win.uiScale)
                      height: Math.round(16 * win.uiScale)
                      name: "check"
                      tint: Theme.primaryForeground
                    }
                  }

                  HoverHandler {
                    cursorShape: Qt.PointingHandCursor
                  }

                  MouseArea {
                    anchors.fill: parent
                    onClicked: {
                      if (slotWrap.isSelected) {
                        root.applyCurrent();
                      } else if (slotWrap.valid) {
                        root.currentIndex = slotWrap.slotFile;
                      }
                    }
                  }
                }
              }
            }
          }
        }
      }
    }
  }
}
