pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

import "lib/pluginsettings.js" as PluginSettingsLogic
import "lib/plugins.js" as Plugins

Singleton {
  id: root

  property var fieldsById: ({})
  property var valuesById: ({})
  property var validById: ({})
  property var viewById: ({})

  signal saveFailed(string id)

  function settingsPath(id: string): string {
    const slug = Plugins.slugFromId(id) || id;
    return PluginSettingsLogic.settingsPath(Config.configDir, slug);
  }

  function syncPlugin(id: string, fields: var): void {
    if (!Plugins.isPluginId(id) || !Array.isArray(fields) || fields.length === 0) {
      root.unregister(id);
      return;
    }
    const fieldsNext = Object.assign({}, root.fieldsById);
    fieldsNext[id] = fields;
    root.fieldsById = fieldsNext;
  }

  function unregister(id: string): void {
    const fields = Object.assign({}, root.fieldsById);
    delete fields[id];
    root.fieldsById = fields;
    const values = Object.assign({}, root.valuesById);
    delete values[id];
    root.valuesById = values;
    const valid = Object.assign({}, root.validById);
    delete valid[id];
    root.validById = valid;
    const views = Object.assign({}, root.viewById);
    delete views[id];
    root.viewById = views;
  }

  function loadText(id: string, view: var): void {
    if (!Object.prototype.hasOwnProperty.call(root.fieldsById, id)) {
      return;
    }
    const views = Object.assign({}, root.viewById);
    views[id] = view;
    root.viewById = views;
    const resolved = PluginSettingsLogic.resolveValues(root.fieldsById[id], view.text());
    const values = Object.assign({}, root.valuesById);
    values[id] = resolved.values;
    root.valuesById = values;
    const valid = Object.assign({}, root.validById);
    valid[id] = resolved.valid;
    root.validById = valid;
    const nativeService = PluginHost.nativeFor(id);
    if (nativeService && typeof nativeService === "object") {
      nativeService.settings = resolved.values;
    }
  }

  function values(id: string): var {
    const fields = root.fieldsById[id];
    if (!fields) {
      return {};
    }
    if (root.valuesById[id]) {
      return root.valuesById[id];
    }
    return PluginSettingsLogic.resolveValues(fields, "").values;
  }

  function isValid(id: string): bool {
    return root.validById[id] !== false;
  }

  function set(id: string, key: string, value: var): void {
    const fields = root.fieldsById[id];
    const view = root.viewById[id];
    if (!fields || !view) {
      root.saveFailed(id);
      return;
    }
    if (!root.isValid(id)) {
      root.saveFailed(id);
      return;
    }
    const result = PluginSettingsLogic.setValue(view.text(), fields, key, value);
    if (!result.ok) {
      root.saveFailed(id);
      return;
    }
    view.setText(result.text);
  }

  function reset(id: string): void {
    const fields = root.fieldsById[id];
    const view = root.viewById[id];
    if (!fields || !view || !root.isValid(id)) {
      root.saveFailed(id);
      return;
    }
    const result = PluginSettingsLogic.defaultsText(view.text(), fields);
    if (!result.ok) {
      root.saveFailed(id);
      return;
    }
    view.setText(result.text);
  }

  Instantiator {
    model: Object.keys(root.fieldsById)

    delegate: FileView {
      required property string modelData

      path: root.settingsPath(modelData)
      watchChanges: true
      blockAllReads: true
      printErrors: false

      Component.onCompleted: Qt.callLater(() => root.loadText(modelData, this))
      onFileChanged: {
        reload();
        Qt.callLater(() => root.loadText(modelData, this));
      }
      onSaved: Qt.callLater(() => root.loadText(modelData, this))
      onSaveFailed: root.saveFailed(modelData)
    }
  }
}
