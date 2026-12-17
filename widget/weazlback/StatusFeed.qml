import QtQuick
import Quickshell
import Quickshell.Io
import "Model.js" as Model

// One file observer for the whole session. The Go store publishes by rename.
Item {
  id: root
  property var host: null
  property string binary: host ? host.binary : ""
  property var status: Model.emptyStatus()
  readonly property string cache: Quickshell.env("XDG_CACHE_HOME") || Quickshell.env("HOME") + "/.cache"
  readonly property string directory: Quickshell.env("WEAZLBACK_HOME") || cache + "/weazlback"
  property double nextAttempt: 0
  function refresh() { file.reload() }
  function publish() {
    const value = Model.parse(file.text())
    root.status = value
    deadline.stop()
    if (!binary) return
    const now = Date.now()
    const day = 86400000
    const healthy = (Date.parse(value.last_healthy || "") || 0) + 7 * day
    const due = Math.max(healthy, (Date.parse(value.last_reminder || "") || 0) + day,
                         Date.parse(value.travel_until || "") || 0, nextAttempt)
    // Keep reminder decisions in Go. A failed notification cannot spin.
    if (due <= now && !Model.active(value) && !reminder.running) {
      nextAttempt = now + 3600000
      reminder.running = true
    }
    let wake = Math.max(due, nextAttempt)
    for (const at of [healthy, Date.parse(value.success_until || ""), Date.parse(value.travel_until || "")])
      if (at > now) wake = Math.min(wake, at)
    if (wake > now) {
      deadline.interval = Math.min(2000000000, wake - now + 100)
      deadline.start()
    }
  }
  onBinaryChanged: if (binary) refresh()
  FileView {
    id: file
    path: root.directory + "/status.json"
    watchChanges: true
    printErrors: false
    onFileChanged: reload()
    onLoaded: root.publish()
    onLoadFailed: {
      root.status = Model.emptyStatus()
      deadline.stop()
      if (root.binary && Date.now() >= root.nextAttempt) {
        root.nextAttempt = Date.now() + 3600000
        reminder.running = true
      }
    }
  }
  Timer { id: deadline; onTriggered: root.publish() }
  Process { id: reminder; command: [root.binary, "widget", "remind"] }
  // Preserve the CLI's interrupted-backup recovery if progress stops.
  Timer {
    id: stale
    interval: 301000
    onTriggered: if (root.binary && !reconcile.running) reconcile.running = true
  }
  onStatusChanged: {
    stale.stop()
    if (status.state === "backing-up") stale.start()
  }
  Process {
    id: reconcile
    command: [root.binary, "status", "--json"]
    onExited: if (root.status.state === "backing-up") stale.restart()
  }
}
