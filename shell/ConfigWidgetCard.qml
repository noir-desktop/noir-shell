import QtQuick
import "lib/widgetlimits.js" as WidgetLimits
import "lib/widgets.js" as WidgetsLogic
import "ui" as Ui

// Widget card tab of the config window: background, opacity, scale and
// the read-only size. Writes go through Config like the edit-mode
// popover and land live; the dead Size row resets width and height.
Column {
  id: root

  required property string cardId

  width: parent ? parent.width : 488
  spacing: 10

  readonly property var style: Config.widgetStyle[root.cardId]
  readonly property string bg: root.style && root.style.background ? root.style.background : "solid"
  readonly property real liveOpacity: root.style && typeof root.style.opacity === "number"
    ? root.style.opacity : WidgetLimits.STYLE_DEFAULTS.opacity
  readonly property real liveScale: root.style && typeof root.style.scale === "number"
    ? root.style.scale : WidgetLimits.STYLE_DEFAULTS.scale

  readonly property var layout: Config.widgetLayout[root.cardId]
  readonly property var defaults: {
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
  readonly property int liveWidth: root.layout && typeof root.layout.width === "number"
    ? root.layout.width : root.defaults.width
  readonly property int liveHeight: root.layout && typeof root.layout.height === "number"
    ? root.layout.height : root.defaults.height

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

  function commitLeaf(leaf: string, sliderValue: real): void {
    const limits = leaf === "opacity"
      ? { min: WidgetLimits.OPACITY_MIN, max: WidgetLimits.OPACITY_MAX }
      : { min: WidgetLimits.SCALE_MIN, max: WidgetLimits.SCALE_MAX };
    const span = limits.max - limits.min;
    const real = Math.round((limits.min + sliderValue * span) * 100) / 100;
    const saved = root.style && typeof root.style[leaf] === "number" ? root.style[leaf] : null;
    if (saved !== null && Math.abs(real - saved) < 0.0005) {
      return;
    }
    Config.setKeys([{ path: ["widgets", "style", root.cardId, leaf], value: real }]);
  }

  function syncSliders(): void {
    if (!opacitySlider.pressed) {
      opacitySlider.value = root.toOpacity(root.liveOpacity);
    }
    if (!scaleSlider.pressed) {
      scaleSlider.value = root.toScale(root.liveScale);
    }
  }

  Component.onCompleted: root.syncSliders()
  onLiveOpacityChanged: root.syncSliders()
  onLiveScaleChanged: root.syncSliders()

  Connections {
    target: Config

    function onWidgetStyleChanged(): void {
      root.syncSliders();
    }
  }

  Text {
    width: parent.width
    color: Theme.mutedForeground
    font.family: "Inter"
    font.pixelSize: 12
    font.weight: Font.Medium
    text: qsTr("Background")
  }

  Row {
    spacing: 4

    Ui.PanelPill {
      label: qsTr("Solid")
      accentBorder: root.bg === "solid"
      Accessible.name: qsTr("Solid background")
      onClicked: {
        if (root.bg !== "solid") {
          Config.setKeys([{ path: ["widgets", "style", root.cardId, "background"], value: "solid" }]);
        }
      }
    }

    Ui.PanelPill {
      label: qsTr("Translucent")
      accentBorder: root.bg === "translucent"
      Accessible.name: qsTr("Translucent background")
      onClicked: {
        if (root.bg !== "translucent") {
          Config.setKeys([{ path: ["widgets", "style", root.cardId, "background"], value: "translucent" }]);
        }
      }
    }

    Ui.PanelPill {
      label: qsTr("None")
      accentBorder: root.bg === "none"
      Accessible.name: qsTr("No background")
      onClicked: {
        if (root.bg !== "none") {
          Config.setKeys([{ path: ["widgets", "style", root.cardId, "background"], value: "none" }]);
        }
      }
    }
  }

  Text {
    width: parent.width
    color: root.bg === "translucent" ? Theme.mutedForeground : Qt.alpha(Theme.mutedForeground, 0.5)
    font.family: "Inter"
    font.pixelSize: 12
    font.weight: Font.Medium
    text: qsTr("Opacity")
  }

  Row {
    width: parent.width
    spacing: 8

    Ui.Slider {
      id: opacitySlider

      anchors.verticalCenter: parent.verticalCenter
      width: parent.width - valueLabel.width - parent.spacing
      enabled: root.bg === "translucent"
      accessibleName: qsTr("Opacity")
      onPressedChanged: {
        if (!pressed) {
          root.commitLeaf("opacity", value);
        }
      }
      onActiveFocusChanged: {
        if (!activeFocus) {
          root.commitLeaf("opacity", value);
        }
      }
    }

    Text {
      id: valueLabel

      anchors.verticalCenter: parent.verticalCenter
      width: 44
      horizontalAlignment: Text.AlignRight
      color: Theme.foreground
      font.family: "JetBrains Mono"
      font.pixelSize: 12
      text: Math.round(root.fromOpacity(opacitySlider.value) * 100) + "%"
    }
  }

  Text {
    width: parent.width
    color: Theme.mutedForeground
    font.family: "Inter"
    font.pixelSize: 12
    font.weight: Font.Medium
    text: qsTr("Scale")
  }

  Row {
    width: parent.width
    spacing: 8

    Ui.Slider {
      id: scaleSlider

      anchors.verticalCenter: parent.verticalCenter
      width: parent.width - scaleLabel.width - parent.spacing
      accessibleName: qsTr("Scale")
      onPressedChanged: {
        if (!pressed) {
          root.commitLeaf("scale", value);
        }
      }
      onActiveFocusChanged: {
        if (!activeFocus) {
          root.commitLeaf("scale", value);
        }
      }
    }

    Text {
      id: scaleLabel

      anchors.verticalCenter: parent.verticalCenter
      width: 44
      horizontalAlignment: Text.AlignRight
      color: Theme.foreground
      font.family: "JetBrains Mono"
      font.pixelSize: 12
      text: (Math.round(root.fromScale(scaleSlider.value) * 100) / 100) + "x"
    }
  }

  SettingsRow {
    width: parent.width
    label: qsTr("Size")
    description: qsTr("%1 by %2").arg(root.liveWidth).arg(root.liveHeight)
    descriptionMono: true

    Ui.PanelPill {
      label: qsTr("Reset size")
      Accessible.name: qsTr("Reset card size")
      onClicked: {
        Config.setKeys([
          { path: ["widgets", "layout", root.cardId, "width"], value: null },
          { path: ["widgets", "layout", root.cardId, "height"], value: null }
        ]);
      }
    }
  }
}
