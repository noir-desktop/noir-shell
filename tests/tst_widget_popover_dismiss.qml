import QtQuick
import QtTest
import "../shell" as Shell

TestCase {
  id: test
  name: "WidgetPopoverDismiss"
  visible: true
  width: 600
  height: 400
  when: windowShown

  Component {
    id: surface
    Item {
      width: 600
      height: 400
      property alias dismissArea: dismissArea
      property alias popup: popup
      property int controlClicks: 0
      Shell.WidgetPopoverDismissArea {
        id: dismissArea
        anchors.fill: parent
        excludedItem: popup
      }
      Rectangle {
        id: popup
        x: 100
        y: 80
        width: 264
        height: 220
        MouseArea {
          width: 50
          height: 50
          onClicked: parent.parent.controlClicks++
        }
      }
    }
  }

  function test_clicks() {
    const item = createTemporaryObject(surface, test);
    const spy = signalSpy.createObject(item, { target: item.dismissArea, signalName: "dismissed" });
    mouseClick(item, 20, 20);
    compare(spy.count, 1);
    mouseClick(item, 110, 90);
    compare(item.controlClicks, 1);
    compare(spy.count, 1);
    mouseClick(item, 200, 200);
    compare(spy.count, 1);
    mouseClick(item, 500, 350, Qt.RightButton);
    compare(spy.count, 2);
    item.popup.visible = false;
    mouseClick(item, 200, 200);
    compare(spy.count, 3);
  }

  Component {
    id: signalSpy
    SignalSpy {}
  }
}
