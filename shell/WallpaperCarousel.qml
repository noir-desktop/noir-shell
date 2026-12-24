pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Widgets
import "lib/carousel.js" as Carousel
import "lib/frame.js" as FrameLogic
import "lib/wallpaper.js" as WallpaperLogic
import "lib/screens.js" as Screens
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
  property string query: ""
  property string preferredFile: ""

  readonly property var files: Wallpaper.files || []
  readonly property var filteredFiles: Carousel.filterFiles(root.files, root.query)
  readonly property int count: filteredFiles.length
  readonly property string currentFile: (currentIndex >= 0 && currentIndex < count) ? filteredFiles[currentIndex] : ""
  readonly property var slotIndexes: Carousel.slots(count, currentIndex)
  readonly property bool currentBlocked: root.count > 0 && !WallpaperLogic.selectable(root.currentFile, root.daemonActive)
  // Cards and bar go to the output that has the focus when the carousel opens;
  // the bar monitor (or the leftmost output) is the fallback. The choice is
  // locked for the whole session so the bar does not jump while browsing.
  property string focusedOutput: ""
  property bool outputResolved: false
  readonly property var fallbackScreen: WidgetsLogic.widgetScreen(Quickshell.screens, Config.barMonitor)
  readonly property string controlsScreenName: {
    const names = Quickshell.screens.map(screen => screen.name);
    const fallback = fallbackScreen !== null && fallbackScreen !== undefined ? fallbackScreen.name : "";
    return Carousel.controlsOutput(root.focusedOutput, names, fallback);
  }
  property string dimensions: "..."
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

  function goTo(idx: int): void {
    if (root.count === 0) {
      return;
    }
    const clamped = Math.max(0, Math.min(root.count - 1, idx));
    root.currentIndex = clamped;
    root.preferredFile = root.currentFile;
  }

  function step(delta: int): void {
    if (root.count === 0) {
      return;
    }
    root.goTo(Carousel.wrapIndex(root.currentIndex, delta, root.count));
  }

  function setQuery(text: string): void {
    const old = root.currentFile;
    root.query = text;
    root.currentIndex = Carousel.keepSelection(root.filteredFiles, old);
    root.preferredFile = root.currentFile;
  }

  function fitLabel(fit: string): string {
    if (fit === "fit") {
      return qsTr("Fit");
    }
    if (fit === "center") {
      return qsTr("Center");
    }
    if (fit === "tile") {
      return qsTr("Tile");
    }
    return qsTr("Fill");
  }

  function cycleFit(): void {
    root.previewFit = Carousel.nextFit(root.previewFit);
  }

  function refreshDimensions(): void {
    root.dimensions = "...";
    dimensionsTimer.restart();
  }

  function chooseFolder(): void {
    Wallpaper.closePicker();
    Wallpaper.browseDirectory();
  }

  function applyCurrent(): void {
    if (root.currentFile === "" || !WallpaperLogic.selectable(root.currentFile, root.daemonActive)) {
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
    root.focusedOutput = "";
    root.outputResolved = false;
    if (CompatClient.lastWorkspacesLine !== "") {
      root.trackFocusedOutput(CompatClient.lastWorkspacesLine);
    }
    resolveTimer.restart();
    root.previewFit = Config.wallpaperFit;
    root.query = "";
    const list = Carousel.filterFiles(Wallpaper.files || [], "");
    const idx = list.indexOf(Wallpaper.currentFile);
    root.currentIndex = idx >= 0 ? idx : 0;
    root.preferredFile = root.currentFile;
    root.refreshDimensions();
  }

  onCurrentFileChanged: {
    if (Wallpaper.pickerOpen) {
      root.refreshDimensions();
    }
  }

  // Reads the focused output once per picker session from the one
  // `noir-compat` client, falling back to the cached line when it
  // arrived before the picker opened.
  function trackFocusedOutput(line: string): void {
    if (!Wallpaper.pickerOpen || root.outputResolved) {
      return;
    }
    const output = Screens.focusedOutput(line);
    if (output !== "") {
      root.focusedOutput = output;
      root.outputResolved = true;
    }
  }

  Connections {
    target: CompatClient

    function onWorkspacesLine(line: string): void {
      root.trackFocusedOutput(line);
    }
  }

  // The compositor did not answer in time: use the fallback output.
  Timer {
    id: resolveTimer

    interval: 400
    onTriggered: root.outputResolved = true
  }

  // Native size of the highlighted file. The backdrop Image decodes at the
  // output size, so its implicit size is not the file's size.
  Timer {
    id: dimensionsTimer

    interval: 150
    onTriggered: {
      const path = WallpaperLogic.resolvePath(Config.wallpaperDirectory, root.currentFile, Wallpaper.home);
      if (path === "") {
        root.dimensions = "";
        return;
      }
      dimensionsProbe.command = ["file", "-b", "--", path];
      dimensionsProbe.running = true;
    }
  }

  Process {
    id: dimensionsProbe

    stdout: StdioCollector {
      id: dimensionsOut
    }

    onExited: root.dimensions = Carousel.parseDimensions(dimensionsOut.text) || ""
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
      const anchor = root.preferredFile !== "" ? root.preferredFile : root.currentFile;
      root.currentIndex = Carousel.keepSelection(root.filteredFiles, anchor);
      root.preferredFile = root.currentFile;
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

      readonly property bool isControls: root.outputResolved && win.modelData !== null && win.modelData !== undefined && win.modelData.name === root.controlsScreenName
      readonly property var frameGeom: FrameLogic.computeInsets({
        screenWidth: win.modelData ? win.modelData.width : 0,
        screenHeight: win.modelData ? win.modelData.height : 0,
        style: Config.frameStyle,
        edgeModes: Config.barEdges,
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
      onIsControlsChanged: {
        if (win.isControls && win.visible) {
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
      // Overlay, so a fullscreen window on one output cannot hide the carousel.
      WlrLayershell.layer: WlrLayer.Overlay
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

      Item {
        id: keyScope

        anchors.fill: parent
        focus: win.isControls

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
            root.goTo(0);
            event.accepted = true;
          } else if (event.key === Qt.Key_End) {
            root.goTo(root.count - 1);
            event.accepted = true;
          } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
            root.applyCurrent();
            event.accepted = true;
          } else if (event.key === Qt.Key_F) {
            root.cycleFit();
            event.accepted = true;
          } else if (event.key === Qt.Key_Tab || event.key === Qt.Key_Slash) {
            searchField.forceActiveFocus(Qt.TabFocusReason);
            event.accepted = true;
          }
        }
      }

      Item {
        visible: win.isControls
        anchors.fill: parent

        MouseArea {
          anchors.fill: parent
        }

        Column {
          anchors.centerIn: parent
          width: parent.width
          spacing: Math.round(48 * win.uiScale)

          Item {
            id: cardsViewport

            visible: root.count > 0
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
                readonly property string file: slotWrap.valid ? root.filteredFiles[slotWrap.slotFile] : ""
                readonly property bool isSelected: slotWrap.valid && slotWrap.slotFile === root.currentIndex
                readonly property bool isSaved: slotWrap.valid && slotWrap.file === Wallpaper.currentFile
                readonly property bool blocked: slotWrap.valid && !WallpaperLogic.selectable(slotWrap.file, root.daemonActive)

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

                // Side cards sit on the vertical center of the selected card.
                y: Math.round((parent.height - height) / 2)

                ClippingRectangle {
                  visible: slotWrap.valid
                  anchors.fill: parent
                  radius: Math.round((slotWrap.isSelected ? 24 : 20) * win.uiScale)
                  color: Theme.surface

                  Image {
                    id: cardImage

                    anchors.fill: parent
                    source: (slotWrap.valid && !slotWrap.blocked) ? root.fullPath(slotWrap.file) : ""
                    sourceSize.width: 880
                    sourceSize.height: 495
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                    smooth: true
                  }

                  Ui.Icon {
                    id: cardFallbackIcon

                    visible: slotWrap.blocked || (slotWrap.valid && cardImage.status === Image.Error)
                    anchors.centerIn: parent
                    width: 24
                    height: 24
                    name: "image"
                    tint: Theme.mutedForeground
                  }

                  Rectangle {
                    visible: !slotWrap.isSelected
                    anchors.fill: parent
                    color: Qt.alpha(Theme.background, 0.3)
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
                }

                // The outline is a sibling above the clipped picture, so the
                // amber ring and the hairline stay visible.
                Rectangle {
                  visible: slotWrap.valid
                  anchors.fill: parent
                  radius: Math.round((slotWrap.isSelected ? 24 : 20) * win.uiScale)
                  color: "transparent"
                  border.width: slotWrap.isSelected ? 2 : 1
                  border.color: slotWrap.isSelected ? Theme.primary : Theme.border
                }

                HoverHandler {
                  enabled: slotWrap.valid
                  cursorShape: Qt.PointingHandCursor
                }

                MouseArea {
                  anchors.fill: parent
                  enabled: slotWrap.valid
                  onClicked: {
                    if (slotWrap.isSelected) {
                      root.applyCurrent();
                    } else if (slotWrap.valid) {
                      root.goTo(slotWrap.slotFile);
                    }
                  }
                }
              }
            }
          }
          }

          Rectangle {
            id: controlBar

            anchors.horizontalCenter: parent.horizontalCenter
            width: Math.round(840 * win.uiScale)
            height: Math.round(52 * win.uiScale)
            radius: Math.round(16 * win.uiScale)
            color: Theme.surface
            border.width: 1
            border.color: Theme.border

            RowLayout {
              anchors.fill: parent
              anchors.leftMargin: Math.round(16 * win.uiScale)
              anchors.rightMargin: Math.round(8 * win.uiScale)
              spacing: Math.round(12 * win.uiScale)

              Ui.TextField {
                id: searchField

                Layout.fillWidth: true
                Layout.alignment: Qt.AlignVCenter
                variant: "embedded"
                iconName: "search"
                placeholderText: qsTr("Type to filter")
                text: root.query
                enabled: root.files.length > 0
                onTextChanged: {
                  if (text !== root.query) {
                    root.setQuery(text);
                  }
                }

                Keys.onPressed: event => {
                  if (event.key === Qt.Key_Left) {
                    root.step(-1);
                    event.accepted = true;
                  } else if (event.key === Qt.Key_Right) {
                    root.step(1);
                    event.accepted = true;
                  } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                    root.applyCurrent();
                    event.accepted = true;
                  } else if (event.key === Qt.Key_Escape) {
                    if (text !== "") {
                      root.setQuery("");
                    } else {
                      root.discard();
                    }
                    event.accepted = true;
                  }
                }
              }

              Rectangle {
                Layout.preferredWidth: 1
                Layout.preferredHeight: 24
                Layout.alignment: Qt.AlignVCenter
                color: Theme.border
              }

              RowLayout {
                Layout.alignment: Qt.AlignVCenter
                Layout.fillWidth: true
                spacing: Math.round(12 * win.uiScale)

                Text {
                  Layout.fillWidth: true
                  Layout.maximumWidth: Math.round(340 * win.uiScale)
                  color: (root.currentBlocked || Wallpaper.errorText !== "") ? Theme.warning : (root.count > 0 ? Theme.foreground : Theme.mutedForeground)
                  font.family: "Inter"
                  font.pixelSize: 14
                  font.weight: Font.DemiBold
                  text: root.currentBlocked ? qsTr("SVG wallpapers need wallpaper.engine = \"qt\"") : (Wallpaper.errorText !== "" ? Wallpaper.errorText : (root.count > 0 ? Carousel.displayName(root.currentFile) : (root.files.length > 0 ? qsTr("No wallpaper matches") : qsTr("No wallpapers in this folder"))))
                  elide: Text.ElideRight
                  maximumLineCount: 1
                  textFormat: Text.PlainText
                }

                Text {
                  visible: root.count > 0 && root.dimensions !== ""
                  color: Theme.mutedForeground
                  font.family: "JetBrains Mono"
                  font.pixelSize: 12
                  text: root.dimensions
                  textFormat: Text.PlainText
                }

                Text {
                  visible: root.count > 0
                  color: Theme.mutedForeground
                  font.family: "JetBrains Mono"
                  font.pixelSize: 12
                  text: Carousel.counterText(root.currentIndex, root.count)
                  textFormat: Text.PlainText
                }
              }

              Rectangle {
                Layout.preferredWidth: 1
                Layout.preferredHeight: 24
                Layout.alignment: Qt.AlignVCenter
                color: Theme.border
              }

              Ui.Button {
                Layout.alignment: Qt.AlignVCenter
                iconName: "monitor"
                label: root.fitLabel(root.previewFit)
                accessibleName: qsTr("Fit mode")
                onClicked: root.cycleFit()
              }

              Ui.IconButton {
                Layout.alignment: Qt.AlignVCenter
                iconName: "refresh-cw"
                accessibleName: qsTr("Rescan wallpaper folder")
                onClicked: Wallpaper.refresh()
              }

              Ui.IconButton {
                Layout.alignment: Qt.AlignVCenter
                iconName: "x"
                accessibleName: qsTr("Close")
                onClicked: root.discard()
              }
            }
          }

          Row {
            id: keyHints

            visible: root.files.length > 0
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: Math.round(24 * win.uiScale)

            Row {
              anchors.verticalCenter: parent.verticalCenter
              spacing: 6

              Rectangle {
                anchors.verticalCenter: parent.verticalCenter
                width: Math.max(24, chipArrowLeft.implicitWidth + 12)
                height: Math.round(20 * win.uiScale)
                radius: 4
                color: "transparent"
                border.width: 1
                border.color: Theme.outline

                Text {
                  id: chipArrowLeft

                  anchors.centerIn: parent
                  color: Theme.foreground
                  font.family: "JetBrains Mono"
                  font.pixelSize: 12
                  text: "←"
                }
              }

              Rectangle {
                anchors.verticalCenter: parent.verticalCenter
                width: Math.max(24, chipArrowRight.implicitWidth + 12)
                height: Math.round(20 * win.uiScale)
                radius: 4
                color: "transparent"
                border.width: 1
                border.color: Theme.outline

                Text {
                  id: chipArrowRight

                  anchors.centerIn: parent
                  color: Theme.foreground
                  font.family: "JetBrains Mono"
                  font.pixelSize: 12
                  text: "→"
                }
              }

              Text {
                anchors.verticalCenter: parent.verticalCenter
                color: Theme.mutedForeground
                font.family: "Inter"
                font.pixelSize: 13
                text: qsTr("Browse")
              }
            }

            Row {
              anchors.verticalCenter: parent.verticalCenter
              spacing: 6

              Rectangle {
                anchors.verticalCenter: parent.verticalCenter
                width: Math.max(24, chipEnter.implicitWidth + 12)
                height: Math.round(20 * win.uiScale)
                radius: 4
                color: "transparent"
                border.width: 1
                border.color: Theme.outline

                Text {
                  id: chipEnter

                  anchors.centerIn: parent
                  color: Theme.foreground
                  font.family: "JetBrains Mono"
                  font.pixelSize: 12
                  text: "Enter"
                }
              }

              Text {
                anchors.verticalCenter: parent.verticalCenter
                color: Theme.mutedForeground
                font.family: "Inter"
                font.pixelSize: 13
                text: qsTr("Keep this one")
              }
            }

            Row {
              anchors.verticalCenter: parent.verticalCenter
              spacing: 6

              Rectangle {
                anchors.verticalCenter: parent.verticalCenter
                width: Math.max(24, chipFit.implicitWidth + 12)
                height: Math.round(20 * win.uiScale)
                radius: 4
                color: "transparent"
                border.width: 1
                border.color: Theme.outline

                Text {
                  id: chipFit

                  anchors.centerIn: parent
                  color: Theme.foreground
                  font.family: "JetBrains Mono"
                  font.pixelSize: 12
                  text: "F"
                }
              }

              Text {
                anchors.verticalCenter: parent.verticalCenter
                color: Theme.mutedForeground
                font.family: "Inter"
                font.pixelSize: 13
                text: qsTr("Fit mode")
              }
            }

            Row {
              anchors.verticalCenter: parent.verticalCenter
              spacing: 6

              Rectangle {
                anchors.verticalCenter: parent.verticalCenter
                width: Math.max(24, chipEsc.implicitWidth + 12)
                height: Math.round(20 * win.uiScale)
                radius: 4
                color: "transparent"
                border.width: 1
                border.color: Theme.outline

                Text {
                  id: chipEsc

                  anchors.centerIn: parent
                  color: Theme.foreground
                  font.family: "JetBrains Mono"
                  font.pixelSize: 12
                  text: "Esc"
                }
              }

              Text {
                anchors.verticalCenter: parent.verticalCenter
                color: Theme.mutedForeground
                font.family: "Inter"
                font.pixelSize: 13
                text: qsTr("Restore the previous wallpaper")
              }
            }
          }

          Column {
            visible: root.files.length === 0
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: Math.round(12 * win.uiScale)

            Text {
              anchors.horizontalCenter: parent.horizontalCenter
              color: Theme.foreground
              font.family: "Inter"
              font.pixelSize: 16
              text: qsTr("No wallpapers in this folder")
            }

            Text {
              anchors.horizontalCenter: parent.horizontalCenter
              color: Theme.mutedForeground
              font.family: "JetBrains Mono"
              font.pixelSize: 12
              text: Carousel.basename(Wallpaper.expandedDirectory)
              textFormat: Text.PlainText
            }

            Ui.Button {
              anchors.horizontalCenter: parent.horizontalCenter
              iconName: "folder"
              label: qsTr("Choose folder")
              accessibleName: qsTr("Choose wallpaper folder")
              onClicked: root.chooseFolder()
            }
          }
        }
      }
    }
  }
}
