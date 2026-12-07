import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Io

// macOS-style keyboard backlight: lit while you type or move the pointer,
// dark after a few seconds without input.
//
// The backlight level itself is owned by `omarchy-brightness-keyboard`:
//   off     -> saves the current level, sets the LED to 0
//   restore -> puts the saved level back
// The state marker records that *we* turned it off, so a shell restart while
// dark can restore it without ever overriding a user who set 0 by hand.

Item {
  id: root

  // Seconds without input before the backlight goes dark (macOS defaults to 5).
  readonly property int idleTimeoutSeconds: 5

  readonly property string stateDir: Quickshell.env("HOME") + "/.local/state/omarchy/kbd-backlight-idle"
  readonly property string stateMarker: stateDir + "/off"

  // Desired state, reconciled through a single Process so a fast idle/resume
  // flip cannot interleave the off/restore commands.
  property bool lit: true
  property bool applyPending: false

  function reconcile() {
    if (applyProcess.running) {
      root.applyPending = true
      return
    }
    var command = root.lit
      ? "omarchy-brightness-keyboard --no-osd restore; rm -f \"" + stateMarker + "\""
      : "omarchy-brightness-keyboard --no-osd off && mkdir -p \"" + stateDir + "\" && touch \"" + stateMarker + "\""
    console.log("kbd-backlight-idle: " + (root.lit ? "restore" : "off"))
    applyProcess.command = ["bash", "-lc", command]
    applyProcess.running = true
  }

  function restoreIfMarked() {
    if (!startupProbe.running) startupProbe.running = true
  }

  IdleMonitor {
    id: idleMonitor
    enabled: true
    timeout: root.idleTimeoutSeconds
    // Any input lights the keyboard and no inhibitor holds it lit, same as
    // macOS, where a playing video does not keep the keyboard backlight on.
    respectInhibitors: false
    onIsIdleChanged: {
      root.lit = !idleMonitor.isIdle
      root.reconcile()
    }
  }

  Process {
    id: applyProcess
    onExited: function(exitCode, exitStatus) {
      if (root.applyPending) {
        root.applyPending = false
        root.reconcile()
      }
    }
  }

  Process {
    id: startupProbe
    command: ["bash", "-lc", "if [[ -f \"" + root.stateMarker + "\" ]]; then omarchy-brightness-keyboard --no-osd restore; rm -f \"" + root.stateMarker + "\"; fi"]
  }

  Component.onCompleted: {
    console.log("kbd-backlight-idle: ready")
    restoreIfMarked()
  }
}
