import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.UPower
import Caelestia
import Caelestia.Config
import Caelestia.I18n
import Caelestia.Services
import qs.utils

Scope {
    id: root

    readonly property list<var> warnLevels: [...GlobalConfig.general.battery.warnLevels.values].sort((a, b) => a.level - b.level)
    property real lastPercentage: 100

    function handleBatteryWarnings(): void {
        const p = UPower.displayDevice.percentage * 100;

        if (!UPower.onBattery) {
            root.lastPercentage = p;
            return;
        }

        if (root.lastPercentage >= 0) {
            for (const level of root.warnLevels) {
                if (p <= level.level && root.lastPercentage > level.level) {
                    Toaster.toast(Tr.trMarked(level.title ?? Tr.tr("Battery warning")), Tr.trMarked(level.message ?? Tr.tr("Battery level is low")), level.icon ?? "battery_android_alert", level.critical ? Toast.Error : Toast.Warning);
                    break;
                }
            }
        }

        if (!hibernateTimer.running && p <= GlobalConfig.general.battery.criticalLevel) {
            Toaster.toast(Tr.tr("Hibernating in 5 seconds"), Tr.tr("Hibernating to prevent data loss"), "battery_android_alert", Toast.Error);
            hibernateTimer.start();
        }

        root.lastPercentage = p;
    }

    function profileFromString(name: string): int {
        if (name === "power-saver")
            return PowerProfile.PowerSaver;
        if (name === "balanced")
            return PowerProfile.Balanced;
        if (name === "performance" && PowerProfiles.hasPerformanceProfile)
            return PowerProfile.Performance;
        return -1;
    }

    // Switch to the AC profile while charging and restore the previous one on battery.
    // The previous profile is kept in a state file so shell restarts don't lose it.
    function syncPowerProfile(): void {
        const acProfile = profileFromString(GlobalConfig.general.battery.acPowerProfile);
        if (acProfile < 0 || !UPower.displayDevice.isLaptopBattery)
            return;

        if (!UPower.onBattery) {
            if (profileBeforeAc.text() === "" && PowerProfiles.profile !== acProfile)
                profileBeforeAc.setText(String(PowerProfiles.profile));
            acProfileTimer.attempts = 0;
            acProfileTimer.restart();
        } else {
            acProfileTimer.stop();
            const before = parseInt(profileBeforeAc.text());
            if (!isNaN(before) && before !== acProfile)
                PowerProfiles.profile = before;
            profileBeforeAc.setText("");
        }
    }

    // Some firmware (e.g. Lenovo Legion) switches its own power mode a few seconds
    // after the charger is plugged in, which power-profiles-daemon then follows.
    // Apply the AC profile after that and re-check a couple of times.
    Timer {
        id: acProfileTimer

        property int attempts

        interval: 2000
        onTriggered: {
            const acProfile = root.profileFromString(GlobalConfig.general.battery.acPowerProfile);
            if (UPower.onBattery || acProfile < 0)
                return;
            if (PowerProfiles.profile !== acProfile)
                PowerProfiles.profile = acProfile;
            if (++attempts < 3)
                restart();
        }
    }

    FileView {
        id: profileBeforeAc

        path: `${Paths.state}/power-profile-before-ac`
        printErrors: false
        onLoaded: root.syncPowerProfile()
        onLoadFailed: root.syncPowerProfile()
    }

    Connections {
        function onOnBatteryChanged(): void {
            if (!UPower.displayDevice.ready)
                return;

            root.syncPowerProfile();

            if (UPower.onBattery) {
                if (GlobalConfig.utilities.toasts.chargingChanged)
                    Toaster.toast(Tr.tr("Charger unplugged"), Tr.tr("Battery is discharging"), "power_off");
                root.handleBatteryWarnings();
            } else {
                if (GlobalConfig.utilities.toasts.chargingChanged)
                    Toaster.toast(Tr.tr("Charger plugged in"), Tr.tr("Battery is charging"), "power");
                root.lastPercentage = 100;
            }
        }

        target: UPower
    }

    Connections {
        function onReadyChanged(): void {
            if (!UPower.displayDevice.ready)
                return;
            root.syncPowerProfile();
            root.handleBatteryWarnings();
        }

        target: UPower.displayDevice
    }

    Connections {
        function onPercentageChanged(): void {
            if (!UPower.displayDevice.ready)
                return;
            root.handleBatteryWarnings();
        }

        target: UPower.displayDevice
    }

    Timer {
        id: hibernateTimer

        interval: 5000
        onTriggered: SessionManager.hibernate()
    }
}
