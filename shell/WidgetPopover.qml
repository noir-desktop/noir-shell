pragma ComponentBehavior: Bound

import QtQuick
import "lib/widgets.js" as WidgetsLogic
import "lib/widgetlimits.js" as WidgetLimits
import "ui" as Ui

// Per-card settings popover in edit mode: background switch, opacity and
// scale sliders with a live draft that commits on release, width and
// height steppers that save per click, and Reset card. Sliders map their
// 0..1 range onto the real config ranges; the value texts and the
// accessible descriptions always show the real value. Escape closes only
// the popover; a second Escape reaches the surface and ends edit mode.
FocusScope {
  id: root

  required property string cardId
  required property real liveW
  required property real liveH
  required property real savedX
  required property real savedY
  required property real areaW
  required property real areaH

  readonly property var service: PluginHost.nativeFor(root.cardId)
  readonly property bool hasCustomSettings: root.service !== null && root.service !== undefined
    && root.service.widgetSettingsComponent !== undefined && root.service.widgetSettingsComponent !== null
  readonly property bool hasManifestSettings: (PluginSettings.fieldsById[root.cardId] || []).length > 0
  readonly property bool hasPluginSettings: root.hasCustomSettings || root.hasManifestSettings
  readonly property real maxBodyHeight: Math.max(240, root.areaH - 48)

  width: 264
  height: Math.min(popColumn.implicitHeight + 32, root.maxBodyHeight)

  readonly property var cfg: Config.widgetStyle[root.cardId]
  readonly property string bg: root.cfg && root.cfg.background ? root.cfg.background : "solid"
  readonly property var draft: (WidgetEditor.styleDraft !== null && WidgetEditor.styleDraft.id === root.cardId)
    ? WidgetEditor.styleDraft : null
  readonly property real liveOpacity: root.draft !== null ? root.draft.opacity
    : (root.cfg && typeof root.cfg.opacity === "number" ? root.cfg.opacity : WidgetLimits.STYLE_DEFAULTS.opacity)
  readonly property real liveScale: root.draft !== null ? root.draft.scale
    : (root.cfg && typeof root.cfg.scale === "number" ? root.cfg.scale : WidgetLimits.STYLE_DEFAULTS.scale)

  property bool opacityDirty: false
  property bool scaleDirty: false

  function toOpacity(real: real): real {
    return (real - WidgetLimits.OPACITY_MIN) / (WidgetLimits.OPACITY_MAX - WidgetLimits.OPACITY_MIN);
  }

  function fromOpacity(v: real): real {
    return Math.round((WidgetLimits.OPACITY_MIN + v * (WidgetLimits.OPACITY_MAX - WidgetLimits.OPACITY_MIN)) * 100) / 100;
  }

  function toScale(real: real): real {
    return (real - WidgetLimits.SCALE_MIN) / (WidgetLimits.SCALE_MAX - WidgetLimits.SCALE_MIN);
  }

  function fromScale(v: real): real {
    return Math.round((WidgetLimits.SCALE_MIN + v * (WidgetLimits.SCALE_MAX - WidgetLimits.SCALE_MIN)) * 100) / 100;
  }

  function defaultSize(): var {
    const sized = WidgetsLogic.DEFAULT_LAYOUT[root.cardId];
    if (sized !== undefined) {
      return { width: sized.width, height: sized.height };
    }
    const plugin = WidgetEditor.pluginDefaults[root.cardId];
    if (plugin !== undefined) {
      return { width: plugin.width, height: plugin.height };
    }
    return { width: 320, height: 200 };
  }

  function syncSliders(): void {
    if (!opacitySlider.pressed && !root.opacityDirty) {
      opacitySlider.value = root.toOpacity(root.liveOpacity);
    }
    if (!scaleSlider.pressed && !root.scaleDirty) {
      scaleSlider.value = root.toScale(root.liveScale);
    }
  }

  Component.onCompleted: root.syncSliders()
  onCardIdChanged: {
    root.opacityDirty = false;
    root.scaleDirty = false;
    root.syncSliders();
  }
  onLiveOpacityChanged: root.syncSliders()
  onLiveScaleChanged: root.syncSliders()

  Connections {
    target: Config

    function onWidgetStyleChanged(): void {
      // The release commit landed: drop the draft so the card keeps
      // showing the saved value with no jump.
      const cfg = Config.widgetStyle[root.cardId];
      const draft = (WidgetEditor.styleDraft !== null && WidgetEditor.styleDraft.id === root.cardId)
        ? WidgetEditor.styleDraft : null;
      if (draft !== null && cfg !== undefined && cfg !== null
          && Math.abs(cfg.opacity - draft.opacity) < 0.001
          && Math.abs(cfg.scale - draft.scale) < 0.001) {
        WidgetEditor.styleDraft = null;
      }
      root.syncSliders();
    }

    function onSaveFailed(): void {
      root.opacityDirty = false;
      root.scaleDirty = false;
      WidgetEditor.styleDraft = null;
      root.syncSliders();
    }
  }

  Connections {
    target: WidgetEditor

    function onStyleDraftChanged(): void {
      root.syncSliders();
    }
  }

  Keys.onEscapePressed: event => {
    WidgetEditor.closePopover();
    event.accepted = true;
  }

  // Sliders preview through the shared draft and commit one batch each
  // on release; the frame renders the draft while it lasts.
  function pushDraft(): void {
    WidgetEditor.styleDraft = {
      id: root.cardId,
      opacity: root.fromOpacity(opacitySlider.value),
      scale: root.fromScale(scaleSlider.value)
    };
  }

  function commitLeaf(leaf: string, sliderValue: real): void {
    if (leaf === "opacity") {
      if (!root.opacityDirty) {
        return;
      }
      root.opacityDirty = false;
    } else if (leaf === "scale") {
      if (!root.scaleDirty) {
        return;
      }
      root.scaleDirty = false;
    }
    const real = leaf === "opacity" ? root.fromOpacity(sliderValue) : root.fromScale(sliderValue);
    const cfg = Config.widgetStyle[root.cardId];
    const saved = cfg !== undefined && cfg !== null && typeof cfg[leaf] === "number" ? cfg[leaf] : null;
    if (saved !== null && Math.abs(real - saved) < 0.0005) {
      if (root.draft !== null) {
        WidgetEditor.styleDraft = null;
      }
      return;
    }
    Config.setKeys([{ path: ["widgets", "style", root.cardId, leaf], value: real }]);
  }

  function stepSize(edge: string, dir: int): void {
    const size = WidgetsLogic.resizeCard(
      { id: root.cardId, x: root.savedX, y: root.savedY, width: root.liveW, height: root.liveH },
      edge, edge === "right" ? dir * 8 : 0, edge === "bottom" ? dir * 8 : 0,
      { width: root.areaW, height: root.areaH });
    const next = edge === "right" ? size.width : size.height;
    const live = edge === "right" ? root.liveW : root.liveH;
    if (next === live) {
      return;
    }
    Config.setKeys([{ path: ["widgets", "layout", root.cardId, edge === "right" ? "width" : "height"], value: next }]);
  }

  Rectangle {
    anchors.fill: parent
    radius: Ui.Tokens.radiusCard
    color: Theme.elevated
    border.width: 1
    border.color: Theme.border
  }

  Flickable {
    anchors.fill: parent
    anchors.margins: 16
    clip: true
    contentWidth: width
    contentHeight: popColumn.implicitHeight
    boundsBehavior: Flickable.StopAtBounds

    Column {
      id: popColumn

      width: parent.width
      spacing: 10

    Text {
      color: Theme.mutedForeground
      font.family: "Inter"
      font.pixelSize: 12
      font.weight: Font.Medium
      text: qsTr("Background")
    }

    Row {
      spacing: 4

      Ui.Button {
        label: qsTr("Solid")
        variant: (root.bg === "solid") ? "selected" : "default"
        onClicked: {
          if (root.bg !== "solid") {
            Config.setKeys([{ path: ["widgets", "style", root.cardId, "background"], value: "solid" }]);
          }
        }
      }

      Ui.Button {
        label: qsTr("Translucent")
        variant: (root.bg === "translucent") ? "selected" : "default"
        onClicked: {
          if (root.bg !== "translucent") {
            Config.setKeys([{ path: ["widgets", "style", root.cardId, "background"], value: "translucent" }]);
          }
        }
      }

      Ui.Button {
        label: qsTr("None")
        variant: (root.bg === "none") ? "selected" : "default"
        onClicked: {
          if (root.bg !== "none") {
            Config.setKeys([{ path: ["widgets", "style", root.cardId, "background"], value: "none" }]);
          }
        }
      }
    }

    Text {
      color: Theme.mutedForeground
      font.family: "Inter"
      font.pixelSize: 12
      font.weight: Font.Medium
      text: qsTr("Opacity")
    }

    Ui.Slider {
      id: opacitySlider

      width: parent.width
      enabled: root.bg === "translucent"
      accessibleName: qsTr("Opacity")
      accessibleDescription: Math.round(root.fromOpacity(value) * 100) + " %"
      onMoved: {
        root.opacityDirty = true;
        root.pushDraft();
      }
      onPressedChanged: {
        if (!pressed) {
          root.commitLeaf("opacity", value);
        }
      }
      // Keyboard moves never press: commit when focus leaves instead.
      onActiveFocusChanged: {
        if (!activeFocus) {
          root.commitLeaf("opacity", value);
        }
      }
    }

    Text {
      color: Theme.mutedForeground
      font.family: "Inter"
      font.pixelSize: 12
      font.weight: Font.Medium
      text: qsTr("Scale")
    }

    Ui.Slider {
      id: scaleSlider

      width: parent.width
      accessibleName: qsTr("Scale")
      accessibleDescription: (Math.round(root.fromScale(value) * 100) / 100) + " x"
      onMoved: {
        root.scaleDirty = true;
        root.pushDraft();
      }
      onPressedChanged: {
        if (!pressed) {
          root.commitLeaf("scale", value);
        }
      }
      // Keyboard moves never press: commit when focus leaves instead.
      onActiveFocusChanged: {
        if (!activeFocus) {
          root.commitLeaf("scale", value);
        }
      }
    }

    Text {
      color: Theme.mutedForeground
      font.family: "Inter"
      font.pixelSize: 12
      font.weight: Font.Medium
      text: qsTr("Width")
    }

    Row {
      width: parent.width
      spacing: 8

      Ui.Button {
        label: "-"
        Accessible.name: qsTr("Decrease width")
        onClicked: root.stepSize("right", -1)
      }

      Text {
        width: parent.width - 120
        anchors.verticalCenter: parent.verticalCenter
        horizontalAlignment: Text.AlignHCenter
        color: Theme.foreground
        font.family: "JetBrains Mono"
        font.pixelSize: 13
        text: Math.round(root.liveW)
      }

      Ui.Button {
        label: "+"
        Accessible.name: qsTr("Increase width")
        onClicked: root.stepSize("right", 1)
      }
    }

    Text {
      color: Theme.mutedForeground
      font.family: "Inter"
      font.pixelSize: 12
      font.weight: Font.Medium
      text: qsTr("Height")
    }

    Row {
      width: parent.width
      spacing: 8

      Ui.Button {
        label: "-"
        Accessible.name: qsTr("Decrease height")
        onClicked: root.stepSize("bottom", -1)
      }

      Text {
        width: parent.width - 120
        anchors.verticalCenter: parent.verticalCenter
        horizontalAlignment: Text.AlignHCenter
        color: Theme.foreground
        font.family: "JetBrains Mono"
        font.pixelSize: 13
        text: Math.round(root.liveH)
      }

      Ui.Button {
        label: "+"
        Accessible.name: qsTr("Increase height")
        onClicked: root.stepSize("bottom", 1)
      }
    }

      Ui.Button {
        iconName: "refresh-cw"
        label: qsTr("Reset card")
        Accessible.name: qsTr("Reset card")
        onClicked: {
          const d = root.defaultSize();
          WidgetEditor.resetCard(root.cardId, d.width, d.height);
        }
      }

      Rectangle {
        visible: builtinSettings.active || systemSettings.active
        width: parent.width
        height: 1
        color: Theme.border
      }

      Loader {
        id: builtinSettings

        width: parent.width
        active: root.cardId === "clock" || root.cardId === "weather"
        visible: active
        sourceComponent: Component {
          BuiltinWidgetSettings {
            cardId: root.cardId
          }
        }
      }

      Loader {
        id: systemSettings

        width: parent.width
        active: root.cardId === "system"
        visible: active
        sourceComponent: Component {
          SystemDisplaySettings {}
        }
      }

      Rectangle {
        visible: root.hasPluginSettings
        width: parent.width
        height: 1
        color: Theme.border
      }

      Loader {
        visible: root.hasCustomSettings
        width: parent.width
        sourceComponent: root.hasCustomSettings ? root.service.widgetSettingsComponent : null
      }

      PluginSettingsFields {
        visible: !root.hasCustomSettings && root.hasManifestSettings
        width: parent.width
        pluginId: root.cardId
        compact: true
      }
    }
  }
}
