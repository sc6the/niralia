pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.UPower
import Quickshell.Wayland

// Dims, locks, turns the screen off and suspends after the times in the settings.
Scope {
    id: idle
    readonly property bool onBattery: UPower.onBattery && Settings.get("power.separateBattery") === true
    readonly property bool respect: Settings.get("power.respectInhibitors") !== false
    property bool dimmed: false
    // Once each time the battery gets low, so another profile can still be chosen.
    readonly property bool batteryLow: Theme.batteryLow
    onBatteryLowChanged: if (batteryLow) PowerProfiles.profile = PowerProfile.PowerSaver
    Component.onCompleted: if (batteryLow) PowerProfiles.profile = PowerProfile.PowerSaver
    function minutes(key: string): real {
        return Settings.get("power." + (onBattery ? "battery" + key[0].toUpperCase() + key.slice(1) : key)) ?? 0;
    }

    component Step: IdleMonitor {
        required property string key
        enabled: idle.minutes(key) > 0
        timeout: Math.max(1, idle.minutes(key) * 60)
        respectInhibitors: idle.respect
    }
    Step {
        key: "dim"
        onIsIdleChanged: {
            // The first call remembers the brightness, the second one brings it back.
            if (isIdle && !idle.dimmed) Quickshell.execDetached(["brightnessctl", "-c", "backlight", "--save", "set", "10%"]);
            else if (!isIdle && idle.dimmed) Quickshell.execDetached(["brightnessctl", "-c", "backlight", "--restore"]);
            idle.dimmed = isIdle;
        }
    }
    Step { key: "lock"; onIsIdleChanged: if (isIdle) Quickshell.execDetached([Theme.home + "/.local/bin/niralia-lock"]) }
    // niri turns the screens on again by itself.
    Step { key: "screenOff"; onIsIdleChanged: if (isIdle) Quickshell.execDetached(["niri", "msg", "action", "power-off-monitors"]) }
    Step { key: "suspend"; onIsIdleChanged: if (isIdle) Quickshell.execDetached(["systemctl", "suspend"]) }

    // Holds sleep back for the moment that the lock screen needs.
    Process {
        id: sleepLock
        running: Settings.get("power.lockBeforeSleep") !== false
        command: [Theme.home + "/.local/bin/niralia-lock", "before-sleep"]
        onExited: if (Settings.get("power.lockBeforeSleep") !== false) again.restart()
    }
    Timer { id: again; interval: 5000; onTriggered: sleepLock.running = Qt.binding(() => Settings.get("power.lockBeforeSleep") !== false) }
}
