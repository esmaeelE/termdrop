# Changelog

All notable changes to term-guake are documented in this file.

## [v2.2] - 2026-10-13

### Security
- `safe_source()` — state and config files are now parsed with a safe function that only allows `KEY=VALUE` lines, preventing code execution from tampered files

### Bug fixes
- Removed duplicate `fullscreen)` case in the case statement (was unreachable)
- Removed unused `fullscreen_height()` function (superseded by xdotool approach)
- Removed unused `XFCE_TERM_PROPS` array
- `install_keys` now validates key format before binding
- `remove_keys` now reports success/failure per key
- `cmd_doctor` no longer uses `eval` — uses direct `if` statements

### Improvements
- Added `trap` for lock file cleanup on exit
- README bash completion path updated to `~/.local/share/bash-completion/completions/`
- README bash completion examples now include `reload` and `doctor`
- README "How it works" section updated to document xdotool fullscreen approach
- Makefile `install`/`uninstall` targets now call the scripts
- Added `.gitignore`
- Added `CONTRIBUTING.md`

## [v2.1] - 2026-10-13

### Added
- `show` command — show without toggling (start if needed, re-apply opacity)
- `hide` command — hide without toggling
- `version` command — print installed version
- `doctor` command — built-in diagnostics (compositor, dependencies, session type)
- `reload` command — reload config from `~/.config/term-guake/config`
- Config file support (`~/.config/term-guake/config`) for overrides without editing the script
- `WAIT_TIMEOUT` — configurable timeout for window appearance (default 5s)
- Compositor check in `apply_opacity` — logs helpful message if compositing is off
- Bash completion (`term-guake-completion.bash`)
- Makefile (`make test`, `make clean`)
- Man page (`term-guake.1`)
- systemd user service (`term-guake.service`)
- `set -euo pipefail` in all scripts
- `clamp` guards against empty/non-numeric input
- `flock` lock file prevents concurrent instances (double-F12 safe)
- `install_keys` refreshes stale bindings (dropped `-n` flag)
- `cmd_toggle` caches window lookup (no double `xdotool search`)
- `cmd_status` shows `STEP` and monitor geometry
- `diagnose.sh` shows `term-guake version` and config file
- Desktop file: added `Icon` and `Categories`
- GPL-3.0-or-later license

### Fixed
- `cmd_edge` and `cmd_align` now call `save()` — no more lost fullscreen state
- `install_keys` without `-n` — re-installing now refreshes stale bindings
- `cmd_toggle` hide path — no more double `dd_win` call
- `monitor_geom` regex handles optional `/scaling` suffixes in xrandr output
- `apply_opacity` checks compositor before attempting, logs helpful message

## [v2.0] - 2026-10-13

### Added
- Initial release
- Wraps `xfce4-terminal --drop-down` with global shortcuts
- Window identified by X window role (not class) — fixes v1 opacity bug
- Size/position written to xfce4-terminal's own xfconf settings
- Opacity via `_NET_WM_WINDOW_OPACITY` X property
- Optional tmux config for tabs and splits
- Autostart entry for login
- Install/uninstall scripts
- Diagnostic script (`diagnose.sh`)
