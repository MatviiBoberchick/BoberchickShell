# BoberchickShell

Personal fork of [Caelestia shell](https://github.com/caelestia-dots/shell).

## Changes from upstream

- **Video wallpapers via mpvpaper.** The shell starts `mpvpaper` underneath its background
  and only shows the first frame itself (with the usual transitions), then fades out to
  reveal the video. Hardware decoding, mpvpaper auto-pauses while the wallpaper is covered
  or a window is fullscreen. Config: `background.externalVideoPlayer` (default `true`, falls
  back to the built-in player without mpvpaper) and `background.externalVideoHwdec`
  (mpv `hwdec`, default `auto-safe`; `vaapi` keeps hybrid laptops on the iGPU).
- **Wallpaper play/pause in the bar** (`wallpaperPlayback` entry, shown only for video
  wallpapers). Also `qs -c caelestia ipc call wallpaperPlayback toggle|play|pause|isPlaying`.
- **Smooth on AC.** Plugging in the charger switches to the `general.battery.acPowerProfile`
  power profile (default `performance`, `""` to disable); unplugging restores the previous one.
  Optional `amdgpu-perf.path` unit pins AMD GPUs to max clocks on the performance profile
  (`sudo systemctl enable --now amdgpu-perf.path amdgpu-perf.service`).
- **Bar position** (`bar.position`: `left` / `right`, Settings → Taskbar → Position). With the bar
  on the right the whole drawers layer is mirrored (side panels move to the left edge, slide
  animations and input follow; blob backgrounds, which work in scene space, are mirrored
  explicitly) and panel contents are flipped back with
  `components/Unmirror.qml`, so text and layouts read normally.
- **Reduce effects quick toggle** (`reduceEffects`, utilities → quick toggles, persists):
  makes every window fully opaque (apps with their own translucency, e.g. a terminal with
  background alpha, keep it) and turns off blur behind popups. IPC: `reduceEffects`.
- The AC power profile is applied 2 s after plugging in and re-checked twice, since some
  firmware (Lenovo Legion) switches its own power mode right after the charger connects.
- **Video wallpaper fps caps:** `background.externalVideoMaxFps` (default 0 = source) and
  `background.externalVideoBatteryMaxFps` (default 30), so blur behind windows is redrawn less.
- `arch/mpvpaper`: `mpvpaper-native` package, renders at the output's native resolution with
  fractional scaling (wp_viewporter) instead of ceil(scale) + compositor downscale.
- Qt FFmpeg hw encoder probing and hw decoding are off in the shell, so it never wakes a
  sleeping dGPU.

## Install

```sh
(cd arch/mpvpaper && makepkg -si) && (cd arch && makepkg -si)
```

Replaces `caelestia-shell`. Needs `caelestia-cli-git` (video support in the CLI).

## Syncing with upstream

```sh
git fetch upstream && git merge upstream/main
```
