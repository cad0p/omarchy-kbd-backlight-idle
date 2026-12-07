# Keyboard backlight idle

An Omarchy shell service that handles the keyboard backlight the way macOS does: **on while you type or move the pointer, off after 5 seconds without input.**

Omarchy only turns the keyboard backlight off when the screen locks. On a laptop that means the backlight stays on, using power, the whole time you read or watch something. This plugin turns it off after a few seconds without input and back on at the next key press or pointer move.

## Install

```bash
omarchy plugin add https://github.com/cad0p/omarchy-kbd-backlight-idle --enable
```

Update with `omarchy plugin update cad0p.kbd-backlight-idle`. Remove with `omarchy plugin remove cad0p.kbd-backlight-idle`.

Requirements: Omarchy 4 (Quattro shell plugins), a keyboard backlight that `brightnessctl` can drive, and Omarchy's `omarchy-brightness-keyboard`. Tested on a MacBook Pro M1 Pro under Asahi Linux (`kbd_backlight`).

## How it works

- A Quickshell `IdleMonitor` with a 5 s timeout (`idleTimeoutSeconds` in `Service.qml`; macOS uses 5 s too).
- On idle it runs `omarchy-brightness-keyboard --no-osd off`, which saves the current level and sets 0. On input it runs `restore`, which puts the saved level back. Omarchy owns the level, so your brightness keys and the lock screen work as before.
- Commands go through one `Process` with a pending flag, so a fast idle/resume flip cannot run off and restore out of order.
- A state file (`~/.local/state/omarchy/kbd-backlight-idle/off`) records that this plugin turned the backlight off. If the shell restarts while the keyboard is dark, the plugin restores it only when that file exists, so it never overrides a 0 you set by hand.
- `respectInhibitors: false` is deliberate. Stay-awake and playing video don't keep the keyboard lit, just as on macOS.

After editing `Service.qml`, run `omarchy restart shell`. Plugin hot-reload reuses the cached component, so edits don't take effect until the shell restarts.

## Upstream

A built-in, opt-in version is proposed in [omacom/omarchy#12558](https://github.com/omacom/omarchy/pull/12558) (`idle.keyboardBacklight` in `shell.json`). When that ships, remove this plugin and set that option instead.

## License

MIT
