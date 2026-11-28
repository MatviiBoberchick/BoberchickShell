//@ pragma Env QS_CRASHREPORT_URL=https://github.com/caelestia-dots/shell/issues/new?template=crash.yml
//@ pragma DefaultEnv QS_NO_RELOAD_POPUP=1
//@ pragma DefaultEnv QS_DROP_EXPENSIVE_FONTS=1
//@ pragma DefaultEnv QSG_RENDER_LOOP=threaded
//@ pragma DefaultEnv QT_QUICK_FLICKABLE_WHEEL_DECELERATION=10000
//@ pragma DefaultEnv QT_FFMPEG_DISABLE_ENCODER_PROBE=1
//@ pragma DefaultEnv QT_FFMPEG_ENCODING_HW_DEVICE_TYPES=
//@ pragma DefaultEnv QT_FFMPEG_DECODING_HW_DEVICE_TYPES=

// QT_FFMPEG_*: the shell never encodes video, and Qt's encoder probe otherwise opens every
// GPU (waking sleeping dGPUs). Video wallpapers play in mpvpaper, so the shell only decodes
// first frames and small previews, where a hw decoder isn't worth it (and on hybrid laptops
// picks the dGPU's render node).

import QtQuick
import Quickshell
import Caelestia.Config
import qs.services
import qs.modules.areapicker
import qs.modules.background
import qs.modules.drawers
import qs.modules.lock
import qs.daemons

ShellRoot {
    id: root

    settings.watchFiles: true

    Component.onCompleted: {
        // Force certain singletons to load on shell init instead of lazily
        Notifs;
        Players;
        Brightness;
        Weather.reload();

        if (GlobalConfig.utilities.vpn.enabled)
            VPN;
    }

    FontLoader {
        source: Quickshell.shellPath("assets/google-sans-flex/GoogleSansFlex-VariableFont_GRAD,ROND,opsz,slnt,wdth,wght.ttf")
    }

    Binding {
        target: ShellState
        property: "shellRoot"
        value: root
    }

    // Modules
    Background {}
    Drawers {}
    AreaPicker {}
    Lock {
        id: lock
    }

    // Daemons
    Shortcuts {}
    BatteryMonitor {}
    GameMode {}
    ReduceEffects {}
    IdleInhibit {}
    IdleMonitors {
        lock: lock
    }
}
