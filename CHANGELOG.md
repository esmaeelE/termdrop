# Changelog

All notable changes to termdrop are documented in this file.

## [v2.4] - 2026-11-19

### Fixed
- `log()` returned 1 whenever the log file was 64 KB or smaller (the common case), so any bare `log ...` statement aborted the script under `set -e`. This silently killed `install-keys`/`remove-keys` mid-loop when a binding failed (reintroducing the v2.3 "made failures non-fatal" fix), aborted `safe_source` when skipping a readonly key, and turned `apply_opacity`'s "compositor is off" path into a hard exit
- `log()`/`die()` were defined *after* the first `safe_source()` call, so logging a skipped key died with `log: command not found`
- `diagnose.sh` aborted under `set -u` when `XDG_SESSION_TYPE` / `XDG_CURRENT_DESKTOP` / `DISPLAY` were unset — exactly the broken sessions it exists to diagnose
- `safe_source` now rejects non-numeric values for numeric settings (a hand-edited `OPACITY=abc` used to pass through and silently clamp opacity to the low bound, with stderr noise)
- `screenshot`: the `xwd` fallback now also requires `convert`; the `scrot -u` fallback activates the drop-down first so it captures the drop-down rather than whatever had focus
- `termdrop --version` / `-V` now work (bash completion already offered `--version`)
- Config-file `DEF_OPACITY` now applies on first run: `OPACITY` was seeded from the script default *before* the config file was read, so only `reset` ever saw it
- `apply_opacity` failures (compositor off, window gone) are logged instead of exiting 1 from `show`/`toggle`/`opacity`/`reset`
- `monitor_geom`'s `xdotool getdisplaygeometry` fallback now tolerates an empty read: `read` returns 1 on empty input, which aborted `status` and `fullscreen` under `set -e`
- `screenrecord`: window geometry now defaults to 0 if `xdotool getwindowgeometry` returns nothing - a drop-down vanishing between calls used to abort the command under `set -u`; the size check now reports "capture area too small" instead
- README install instructions referenced a `termdrop-pkg.tar.gz` that nothing builds; now a `git clone` line
- Dead `PREFIX`/`BINDIR` variables removed from the Makefile
- CHANGELOG v2.3: removed the duplicated `### Fixed` header; capture-shortcut text now matches the actual `Super+Shift+Print` binding
- The script's header usage block now lists `screenshot`/`screenrecord`, matching `usage()`, the man page and bash completion

### Changed
- `remove-keys` now scans `xfce4-keyboard-shortcuts` for every binding whose command references termdrop (falling back to the KEYS list if the scan cannot run), so editing `KEYS` no longer leaves orphaned bindings behind
- `reload` re-reads config, re-derives the defaults, and re-applies opacity while the drop-down is visible (it used to do nothing but print a message)
- `doctor`: missing optional tools (wmctrl, ffmpeg) are reported as `[SKIP]` and no longer fail the exit code
- `install.sh --systemd`: a failing `systemctl --user` now warns instead of aborting the rest of the install, and any XFCE autostart entry is removed so exactly one autostart method is active
- **Headless test suites** - `make test` now runs shellcheck (style) plus two suites: `tests/run.sh` (~50 assertions on termdrop's own commands) and `tests/run-install.sh` (~80 assertions on `install.sh`/`uninstall.sh`: every flag, idempotent re-runs, the term-guake migration, the Wayland warning and a full uninstall). Both drive real commands against stubbed `xdotool`/`xprop`/`xwininfo`/`xrandr`/`xfconf-query`/`xfce4-terminal`/`ffmpeg`/`import`/`notify-send`/`sudo`/`systemctl` tools with a temp `$HOME`, so no X session, XFCE desktop, package manager or user session is needed
- **`screenrecord` pidfile now holds ffmpeg's own pid** — the child writes it and then execs ffmpeg, removing the racy post-spawn `pgrep` and the setsid-wrapper ambiguity (`$!` could be stale the moment it was written)
- **`screenrecord` stop verifies `/proc/<pid>/cmdline` still says `ffmpeg`** before sending SIGINT, so a stale pidfile whose PID was recycled can no longer signal an unrelated process
- Lock file: documented why unlink-on-exit is part of the design (the terminal child inherits the flock fd)

## [v2.3] - 2026-10-13

### Changed
- **Renamed the project from term-guake to termdrop** (command, config dir, all files)
- Existing installs migrate automatically: `~/.config/term-guake` is moved to `~/.config/termdrop` on first run; `install.sh` also renames the tmux.conf marker and removes the old binary
- Version is now a single `VERSION` variable in the script
- **`screenrecord` command** — record the drop-down window to MP4 with ffmpeg x11grab + libx264 (toggle: run again to stop, SIGINT for clean finalize); `screenshot` now pops a notification too
- **Capture shortcuts** — Super+Alt+Print screenshots, Super+Shift+Print toggles recording

### Fixed
- `install_keys` could not create new bindings: the `-n` flag had been dropped, so keys not already present (e.g. the new capture keys) failed — and under `set -e` the script died silently. Added `-n` and made failures non-fatal (`|| rc=$?`)
- `remove_keys` had the same `set -e` silent-exit on failure
- `screenrecord` used a hardcoded `:0.0` display instead of `$DISPLAY`, so it crashed on any display other than `:0.0`
- `screenrecord` could fail when the drop-down extends past the screen edge (e.g. fullscreen); the capture area is now clamped to the screen size
- Typo in the screenshot shortcut: the command was `creenshot`, missing the leading `s`
- The screenrecord shortcut used a 3-modifier combo (`Super+Shift+Alt+Print`) that XFCE does not recognize; changed to `Super+Shift+Print`
- Config file was sourced before the state file, so it could never override `OPACITY`; it is now sourced last so it wins
- `doctor` exited early with code 1: `((ok++))` under `set -e` fails when the counter is 0; pre-increment (`((++ok))`) fixes it
- `dd_win` cached `local now=$(date)` which masks `date`'s exit code (shellcheck SC2155); declared separately
- `diagnose.sh` now also reports whether the capture tools (import, ffmpeg) are installed
- `install.sh` now removes the old `term-guake.desktop` autostart entry on upgrade
- `doctor`: replaced the `A && B || C` idiom (shellcheck SC2015) with proper if-then-else in all 10 places; shellcheck now reports zero findings at all severities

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
- `reload` command — reload config from `~/.config/termdrop/config`
- Config file support (`~/.config/termdrop/config`) for overrides without editing the script
- `WAIT_TIMEOUT` — configurable timeout for window appearance (default 5s)
- Compositor check in `apply_opacity` — logs helpful message if compositing is off
- Bash completion (`termdrop-completion.bash`)
- Makefile (`make test`, `make clean`)
- Man page (`termdrop.1`)
- systemd user service (`termdrop.service`)
- `set -euo pipefail` in all scripts
- `clamp` guards against empty/non-numeric input
- `flock` lock file prevents concurrent instances (double-F12 safe)
- `install_keys` refreshes stale bindings (dropped `-n` flag)
- `cmd_toggle` caches window lookup (no double `xdotool search`)
- `cmd_status` shows `STEP` and monitor geometry
- `diagnose.sh` shows `termdrop version` and config file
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
