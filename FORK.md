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
- Qt FFmpeg hw encoder probing and hw decoding are off in the shell, so it never wakes a
  sleeping dGPU.

## Install

```sh
cd arch && makepkg -si
```

Replaces `caelestia-shell`. Needs `caelestia-cli-git` (video support in the CLI).

## Syncing with upstream

```sh
git fetch upstream && git merge upstream/main
```
