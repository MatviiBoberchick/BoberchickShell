import QtQuick
import Quickshell
import Quickshell.Io
import Caelestia.State
import qs.services

// Cheaper compositing: makes every window fully opaque (apps that draw their own
// translucency, like a terminal with background alpha, keep it) and drops blur
// behind popups. With an animated wallpaper Hyprland otherwise re-blurs behind
// every translucent window each frame.
Scope {
    id: root

    function apply(): void {
        Hypr.extras.applyOptions({
            "decoration:blur:popups": false,
            "decoration:blur:input_methods": false
        });
        // Added last, so it overrides any opacity rules from the user's config
        if (Hypr.usingLua)
            Hypr.extras.message(`eval hl.window_rule({ match = { fullscreen = false }, opacity = "1 override" })`);
        else
            Hypr.extras.message("keyword windowrule opacity 1 override, match:fullscreen false");
    }

    function syncState(changed: bool): void {
        if (PersistentState.reduceEffects)
            root.apply();
        else if (changed)
            Hypr.extras.message("reload");
    }

    Component.onCompleted: syncState(false)

    Connections {
        function onReduceEffectsChanged(): void {
            root.syncState(true);
        }

        target: PersistentState
    }

    Connections {
        function onConfigReloaded(): void {
            if (PersistentState.reduceEffects)
                root.apply();
        }

        target: Hypr
    }

    IpcHandler {
        function isEnabled(): bool {
            return PersistentState.reduceEffects;
        }

        function toggle(): void {
            PersistentState.reduceEffects = !PersistentState.reduceEffects;
        }

        function enable(): void {
            PersistentState.reduceEffects = true;
        }

        function disable(): void {
            PersistentState.reduceEffects = false;
        }

        target: "reduceEffects"
    }
}
