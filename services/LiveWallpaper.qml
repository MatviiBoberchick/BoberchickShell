pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.UPower
import Caelestia.Config
import Caelestia.State

// Plays video wallpapers with mpvpaper underneath the shell's background layer.
// The background keeps showing the first frame (with the usual transition) until
// mpvpaper is up, then fades out to reveal it. Much cheaper than decoding in the
// shell: hardware decoding, no copies through the scene graph, and mpvpaper pauses
// itself while the wallpaper is covered or a window is fullscreen.
Singleton {
    id: root

    readonly property list<string> videoExtensions: ["mp4", "mkv", "webm", "mov", "avi", "m4v"]
    readonly property string socketPath: `${Quickshell.env("XDG_RUNTIME_DIR")}/caelestia-mpvpaper.sock`

    property bool available
    readonly property bool enabled: available && GlobalConfig.background.enabled && GlobalConfig.background.wallpaperEnabled && GlobalConfig.background.externalVideoPlayer
    readonly property string video: enabled && isVideo(Wallpapers.actualCurrent) ? Wallpapers.actualCurrent : ""
    readonly property bool active: video !== ""
    // mpvpaper is showing the current video, so the shell's own wallpaper can be hidden
    property bool ready
    // mpvpaper is on screen (possibly still fading out), so the background must stay see-through
    readonly property bool showing: player.running
    readonly property bool playing: PersistentState.wallpaperPlaying
    // Fewer frames on battery leave the iGPU headroom for the shell's animations
    readonly property int maxFps: UPower.onBattery ? GlobalConfig.background.externalVideoBatteryMaxFps : GlobalConfig.background.externalVideoMaxFps

    function applyMaxFps(): void {
        if (maxFps > 0)
            send(["vf", "set", `fps=${maxFps}`]);
        else
            send(["vf", "clr", ""]);
    }

    function isVideo(path: string): bool {
        const dot = path.lastIndexOf(".");
        return dot > 0 && videoExtensions.includes(path.slice(dot + 1).toLowerCase());
    }

    function togglePlaying(): void {
        PersistentState.wallpaperPlaying = !PersistentState.wallpaperPlaying;
    }

    function send(command: var): void {
        if (!ipc.connected)
            return;
        ipc.write(JSON.stringify({
            command
        }) + "\n");
        ipc.flush();
    }

    function mpvOptions(): string {
        const hwdec = GlobalConfig.background.externalVideoHwdec || "auto-safe";
        const opts = [
            // No user config/scripts/UI, no audio, loop forever
            "config=no", "load-scripts=no", "ytdl=no", "osc=no", "osd-level=0", "input-default-bindings=no", "really-quiet", "no-audio", "loop-file=inf",
            // Cheap playback: hw decoding, small demuxer cache, cheapest scalers
            "profile=fast", `hwdec=${hwdec}`, "hwdec-codecs=all", "vd-lavc-dr=yes", "cache=no", "demuxer-max-bytes=16MiB", "demuxer-max-back-bytes=0", "scale=bilinear", "dscale=bilinear", "cscale=bilinear", "dither=no", "deband=no", "interpolation=no",
            // Crop to fill like the shell's wallpaper
            "panscan=1.0", `input-ipc-server=${socketPath}`, `pause=${playing ? "no" : "yes"}`];
        // Only probe the interop for the requested API, so e.g. CUDA isn't loaded
        // (and a sleeping dGPU isn't woken) just to play on the iGPU
        if (hwdec.startsWith("vaapi"))
            opts.push("gpu-hwdec-interop=vaapi");
        // The fps filter only drops frames, so hw frames pass through without copies
        if (maxFps > 0)
            opts.push(`vf=fps=${maxFps}`);
        return opts.join(" ");
    }

    onVideoChanged: {
        ready = false;
        if (video) {
            stopTimer.stop();
            ipc.connected = false;
            player.running = false;
            startTimer.restart();
        } else {
            // Keep playing underneath until the shell's wallpaper has covered it
            stopTimer.restart();
        }
    }

    onPlayingChanged: send(["set_property", "pause", !playing])
    onMaxFpsChanged: applyMaxFps()

    Component.onCompleted: checkProc.running = true

    Process {
        id: checkProc

        command: ["sh", "-c", "command -v mpvpaper"]
        onExited: code => root.available = code === 0
    }

    Process {
        id: player

        command: ["mpvpaper", "-p", "-a", "full", "-o", root.mpvOptions(), "ALL", root.video]
        onRunningChanged: {
            if (running) {
                connectTimer.restart();
            } else {
                root.ready = false;
                ipc.connected = false;
            }
        }
        onExited: {
            // Crashed or killed externally: try again while the video is still wanted
            if (root.active && !startTimer.running && !stopTimer.running)
                restartTimer.restart();
        }
    }

    Socket {
        id: ipc

        path: root.socketPath
        onConnectedChanged: {
            if (!connected)
                return;
            connectTimer.stop();
            root.send(["set_property", "pause", !root.playing]);
            root.send(["observe_property", 1, "vo-configured"]);
        }

        parser: SplitParser {
            onRead: line => {
                let msg;
                try {
                    msg = JSON.parse(line);
                } catch (e) {
                    return;
                }
                if (msg.event === "property-change" && msg.name === "vo-configured" && msg.data)
                    readyTimer.restart();
            }
        }
    }

    Timer {
        id: startTimer

        interval: 50
        onTriggered: player.running = !!root.video
    }

    Timer {
        id: stopTimer

        interval: 500
        onTriggered: player.running = false
    }

    Timer {
        id: restartTimer

        interval: 2000
        onTriggered: player.running = !!root.video
    }

    Timer {
        id: connectTimer

        interval: 100
        repeat: true
        onTriggered: ipc.connected = true
    }

    Timer {
        id: readyTimer

        // Give mpvpaper a moment to actually present the first frame
        interval: 250
        onTriggered: root.ready = player.running
    }

    IpcHandler {
        function toggle(): void {
            root.togglePlaying();
        }

        function play(): void {
            PersistentState.wallpaperPlaying = true;
        }

        function pause(): void {
            PersistentState.wallpaperPlaying = false;
        }

        function isPlaying(): bool {
            return root.playing;
        }

        target: "wallpaperPlayback"
    }
}
