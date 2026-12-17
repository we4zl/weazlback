#!/usr/bin/env bash
# Exercise atomic replacement, two consumers and quiet idle in a private cache.
set -euo pipefail
cd "$(dirname "$0")"
dir=$(mktemp -d)
trap 'rm -rf "$dir"' EXIT
cp StatusFeed.qml Model.js "$dir"
cd "$dir"
cat > shell.qml <<'QML'
import QtQuick
import Quickshell
ShellRoot {
  StatusFeed { id: feed; binary: Quickshell.env("WEAZLBACK_HOME") + "/unexpected" }
  readonly property var left: feed.status
  readonly property var right: feed.status
  onLeftChanged: if (left) console.log("LEFT", left.state)
  onRightChanged: if (right) console.log("RIGHT", right.state)
  Timer { interval: 3200; running: true; onTriggered: Qt.quit() }
}
QML
printf '%s\n' '#!/bin/sh' 'touch "$WEAZLBACK_HOME/ran"' >unexpected
chmod +x unexpected
publish() {
  printf '{"state":"%s","last_healthy":"%s"}\n' "$1" "$(date -u +%FT%TZ)" > new
  mv new status.json
}
publish ok
WEAZLBACK_HOME="$dir" timeout 8 qs -p "$dir" > test.log 2>&1 &
pid=$!
sleep 1
publish backing-up
sleep 0.5
publish failed
wait "$pid" || { cat test.log; exit 1; }
for side in LEFT RIGHT; do
  for state in ok backing-up failed; do
    grep -Fq "$side $state" test.log || { cat test.log; exit 1; }
  done
done
test ! -e ran
