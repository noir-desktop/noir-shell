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

  Ui.Row {
    width: parent.width
    label: qsTr("Background")
    description: qsTr("Solid, translucent glass or none")

    Row {
      spacing: 6

      Ui.Button {
        label: qsTr("Solid")
        variant: (root.bg === "solid") ? "selected" : "default"
        accessibleName: qsTr("Solid background")
        onClicked: {
          if (root.bg !== "solid") {
            Config.setKeys([{ path: ["widgets", "style", root.cardId, "background"], value: "solid" }]);
          }
        }
      }

      Ui.Button {
        label: qsTr("Translucent")
        variant: (root.bg === "translucent") ? "selected" : "default"
        accessibleName: qsTr("Translucent background")
        onClicked: {
          if (root.bg !== "translucent") {
            Config.setKeys([{ path: ["widgets", "style", root.cardId, "background"], value: "translucent" }]);
          }
        }
      }

      Ui.Button {
        label: qsTr("None")
        variant: (root.bg === "none") ? "selected" : "default"
        accessibleName: qsTr("No background")
        onClicked: {
          if (root.bg !== "none") {
            Config.setKeys([{ path: ["widgets", "style", root.cardId, "background"], value: "none" }]);
          }
        }
      }
    }
  }

  Ui.Row {
    width: parent.width
    label: qsTr("Opacity")
    description: qsTr("How much of the wallpaper shows through")
    opacity: root.bg === "translucent" ? 1 : 0.45

    Row {
      spacing: 8

      Ui.Slider {
        id: opacitySlider

        anchors.verticalCenter: parent.verticalCenter
        width: 200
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
  }

  Ui.Row {
    width: parent.width
    label: qsTr("Scale")
    description: qsTr("Text and icon size inside the card")

    Row {
      spacing: 8

      Ui.Slider {
        id: scaleSlider

        anchors.verticalCenter: parent.verticalCenter
        width: 200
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
  }

  Ui.Row {
    width: parent.width
    label: qsTr("Size")
    description: qsTr("%1 x %2 px").arg(root.liveWidth).arg(root.liveHeight)
    descriptionMono: true

    Ui.Button {
      label: qsTr("Reset size")
      accessibleName: qsTr("Reset card size")
      onClicked: {
        Config.setKeys([
          { path: ["widgets", "layout", root.cardId, "width"], value: null },
          { path: ["widgets", "layout", root.cardId, "height"], value: null }
        ]);
      }
    }
  }
}
