import QtQuick
import Quickshell
import Quickshell.Io
import qs.Commons
import qs.Ui
import "Model.js" as Model

BarWidget {
  id: root
  moduleName: "io.github.bprendie.weazlback"
  readonly property var feed: bar && bar.shell && typeof bar.shell.serviceFor === "function"
      ? bar.shell.serviceFor(moduleName) : null
  readonly property var status: feed ? feed.status : Model.emptyStatus()
  function connectFeed() { if (feed) feed.binary = binary }
  onFeedChanged: connectFeed()
  onBinaryChanged: connectFeed()
  onStatusChanged: inject()
  onBarChanged: inject()
  Component.onCompleted: { connectFeed(); inject() }
  property int frame: 0
  readonly property bool active: Model.active(status)
  readonly property var rings: ["◴", "◷", "◶", "◵"]
  readonly property string home: Quickshell.env("HOME") || ""
  readonly property string binary: settings && String(settings.binaryPath || "") !== "" ? String(settings.binaryPath) : home + "/.weazlback/bin/weazlback"
  readonly property bool opened: panelLoader.item ? panelLoader.item.opened : false
  readonly property bool popoutSwitchClosing: panelLoader.item ? panelLoader.item.popoutSwitchClosing : false
  function open() { if (panelLoader.item) panelLoader.item.open() }
  function close() { if (panelLoader.item) panelLoader.item.close() }
  function toggle() { if (panelLoader.item) panelLoader.item.toggleMain() }
  function toggleTravel() { if (panelLoader.item) panelLoader.item.toggleTravel() }
  function closeForPopoutSwitch() { if (panelLoader.item) panelLoader.item.closeForPopoutSwitch() }
  function refresh() { if (feed) feed.refresh() }
  function inject() { if (panelLoader.item) { panelLoader.item.bar = bar; panelLoader.item.anchorItem = button; panelLoader.item.hostWidget = root; panelLoader.item.binary = binary; panelLoader.item.status = status } }
  implicitWidth: button.implicitWidth
  implicitHeight: button.implicitHeight
  Timer { interval: 250; running: root.active && root.visible && !root.underFullscreen; repeat: true; onTriggered: root.frame = (root.frame + 1) % 4 }
  Loader { id: panelLoader; active: true; visible: false; source: Qt.resolvedUrl("Panel.qml"); onLoaded: root.inject() }
  WidgetButton {
    id: button; bar: root.bar
    text: root.active ? " " + root.rings[root.frame] + " " + (Model.hasTotal(root.status) ? Model.percent(root.status) + "%" : "…") : "" + Model.resultMark(root.status)
    fontFamily: "CaskaydiaMono Nerd Font"
    onPressed: function(b) {
      if (b === Qt.LeftButton) root.toggle()
      else if (b === Qt.RightButton) root.toggleTravel()
    }
  }
}
