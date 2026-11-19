# termdrop: Guake-style drop-down terminal for XFCE

Wraps `xfce4-terminal --drop-down` with a helper script that adds global
shortcuts for toggle, full screen, opacity, height, width, screen edge and
alignment, plus an optional tmux config for tabs and split panes.

Requires an X11 session (not Wayland). Opacity additionally needs the xfwm4
compositor (Settings > Window Manager Tweaks > Compositor).

## Install

    git clone https://github.com/esmaeelE/termdrop.git && cd termdrop
    ./install.sh --tmux

Options: `--tmux` (add tmux config), `--no-keys` (skip shortcuts),
`--no-autostart` (skip login autostart), `--systemd` (use systemd user
service instead of the XFCE autostart entry).
Uninstall with `./uninstall.sh`.

## One-time terminal settings

Terminal > Preferences > Drop-down:
- untick "Keep window open when it loses focus" to hide on click-away
- set the drop-down size/position you like (termdrop changes the same
  settings, so its shortcuts will override them)

Optional, for tmux inside the drop-down: Preferences > General >
"Run a custom command instead of my shell": `tmux new-session -A -s guake`
(this applies to every xfce4-terminal window, not just the drop-down).

## Global shortcuts (edit KEYS at top of termdrop, then remove-keys + install-keys)

| Key | Action |
|---|---|
| F12 | Show / hide |
| Super+Alt+Enter | Toggle full screen |
| Super+Alt+Up / Down | Height +/- 5% |
| Super+Alt+Right / Left | Width +/- 5% |
| Ctrl+Shift+Up / Down | Opacity +/- 5% |
| Super+Alt+Home | Reset size and opacity |
| Super+Alt+End | Top / bottom edge |
| Super+Alt+Print | Screenshot the drop-down |
| Super+Shift+Print | Start / stop screen recording |

Both capture commands save to `~/termdrop-screenshot.png` and
`~/termdrop-screenrecord.mp4` by default, pop a notification, and accept an
output path as their first argument.

`align left|center|right` and `width set 60` have no default key; add your
own entry to `KEYS` if you want one.

## Commands

    termdrop toggle       show/hide (F12)
    termdrop show         show (start if needed, re-apply opacity)
    termdrop hide         hide if visible
    termdrop init         start hidden (used by autostart)
    termdrop fullscreen   toggle full-screen (no animation, covers panel)
    termdrop opacity up|down|set N
    termdrop height up|down|set N
    termdrop width  up|down|set N
    termdrop edge top|bottom|toggle
    termdrop align left|center|right
    termdrop ontop        toggle always-on-top (needs wmctrl)
    termdrop reset        restore defaults
    termdrop status       show settings + live window info
    termdrop version      print version
    termdrop doctor       check compositor, dependencies, shortcuts
    termdrop reload       reload config + re-apply opacity while visible
    termdrop screenshot   capture drop-down window (needs import/scrot/xwd)
    termdrop screenrecord record the drop-down window to MP4 (needs ffmpeg, toggle)
    termdrop install-keys / remove-keys

## Configuration

Edit the variables at the top of `termdrop` (STEP, DEF_HEIGHT, DEF_WIDTH,
DEF_OPACITY, WAIT_TIMEOUT, and KEYS). KEYS is a bash array, so it can only
be edited in the script itself (then run `termdrop remove-keys` +
`termdrop install-keys` to rebind).

For everything else you can create `~/.config/termdrop/config` to override
them without modifying the script:

    STEP=10
    DEF_HEIGHT=60
    WAIT_TIMEOUT=100

The config file is parsed with an allowlist: only the numeric settings
listed above are applied (values must be digits). Anything else - other
variable names, `KEYS`, code - is ignored and logged to
`~/.config/termdrop/log`.

## Bash completion

Copy `termdrop-completion.bash` to `~/.local/share/bash-completion/completions/termdrop`
(or source it from `~/.bashrc`) to enable tab-completion for all commands
and subcommands:

    $ termdrop <Tab>
    toggle  show  hide  init  fullscreen  opacity  height  width  edge  align  ontop  reset  status  version  reload  doctor  screenshot  screenrecord  install-keys  remove-keys

    $ termdrop edge <Tab>
    top  bottom  toggle

    $ termdrop align <Tab>
    left  center  right

    $ termdrop opacity <Tab>
    up  down  set

## How it works (and why it is reliable)

- The drop-down window is found by its X window role
  `xfce4-terminal-dropdown`, which xfce4-terminal sets only on that window.
  The tray status-icon window and the hidden helper window have the same
  WM_CLASS, so any script that searches by class alone grabs the wrong
  window (that is what made v1's opacity shortcut do nothing).
- Size and position are written to xfce4-terminal's own settings
  (`/dropdown-height`, `/dropdown-width`, `/dropdown-position`,
  `/dropdown-position-vertical`). The terminal applies them live, on the
  monitor under the mouse, inside the work area (a docked panel is never
  covered), with its own animation, on every show. No xdotool
  resize/move, so nothing jumps and there is no window id to go stale.
- Only opacity needs an X property: `_NET_WM_WINDOW_OPACITY`, re-applied
  every time the drop-down appears. It needs the compositor.
- Fullscreen mode uses xdotool to resize/move the window to cover the
  entire screen (including under the panel), because xfce4-terminal's
  drop-down inherently respects the work area.
- A lock file (`flock`) prevents concurrent instances (e.g. double-press F12).
- `set -euo pipefail` catches undefined variables and silent pipeline failures.
- State and config files are parsed with `safe_source()` which only allows
  `KEY=VALUE` lines, preventing code execution from tampered files.

## New in v2.4

- **Security** — config/state files are parsed with an allowlist: only termdrop's own settings are applied; `PATH`, `LD_PRELOAD`, `IFS` and friends from a tampered file are ignored and logged
- **`log()` no longer aborts the script** — it returned failure for every log file under 64 KB, which killed `install-keys`/`remove-keys` mid-loop when a binding failed, and killed `safe_source` when skipping a bad key
- **`diagnose.sh` works in broken sessions** — no longer aborts when `XDG_SESSION_TYPE`/`DISPLAY` are unset (`set -u`)
- **`DEF_OPACITY` in the config file is honored on first run** (was only applied by `reset`)
- **`remove-keys` scans** for every shortcut pointing at termdrop, so edited/older `KEYS` entries are not left orphaned
- **`doctor`** reports missing optional tools (wmctrl, ffmpeg) as `SKIP`, not `FAIL`
- **`screenshot`** activates the drop-down before `scrot -u`; the `xwd` fallback now checks for `convert` too
- `--version` / `-V` accepted; `reload` re-applies opacity while visible; `install.sh --systemd` no longer leaves a duplicate XFCE autostart entry

## New in v2.3

- **Renamed to `termdrop`** — the command, config dir, and all files are now `termdrop` instead of `term-guake`
- **Migration** — existing installs are migrated automatically: `~/.config/term-guake` becomes `~/.config/termdrop`, and the tmux.conf marker is renamed
- **Fixed `doctor` crash** — `((ok++))` under `set -e` returned failure when the counter was 0; now uses `((++ok))`

## New in v2.2

- **Bug fixes** — removed duplicate `fullscreen)` case, removed unused `fullscreen_height()` and `XFCE_TERM_PROPS`
- **Security** — `safe_source()` prevents code execution from state/config files
- **Signal handling** — `trap` cleans up lock file on exit
- **Key validation** — `install_keys` validates key format before binding
- **`remove_keys` verification** — reports success/failure per key
- **`cmd_doctor` without `eval`** — uses direct `if` statements instead of `eval`
- **README fixes** — updated bash completion path, added `reload`/`doctor` to examples
- **Makefile** — `make install`/`make uninstall` now call the scripts
- **`.gitignore`** — ignores `*.tar.gz`, `report.txt`, etc.
- **`CONTRIBUTING.md`** — guidelines for contributors

## New in v2.1

- **`show` / `hide` commands** — show without toggling, hide without toggling
- **`version` command** — print installed version
- **`doctor` command** — built-in diagnostics (compositor, dependencies, shortcuts)
- **Config file** — `~/.config/termdrop/config` for overrides without editing the script
- **`WAIT_TIMEOUT`** — configurable timeout for window appearance (default 5s)
- **Compositor check** — `apply_opacity` detects if compositor is off and logs a helpful message
- **Bash completion** — tab-completion for all commands and subcommands
- **Man page** — `man termdrop` for full documentation
- **systemd user service** — alternative to XFCE autostart (`./install.sh --systemd`)
- **Makefile** — `make test` for syntax checking, `make clean` for cleanup
- **Improved error handling** — `set -euo pipefail` in all scripts, `clamp` guards against invalid input
- **Fixed bugs** — `cmd_edge`/`cmd_align` now save state, `install_keys` refreshes stale bindings, `cmd_toggle` caches window lookup

## Inside xfce4-terminal (native, no tmux)

Ctrl+Shift+T new tab, Ctrl+Shift+W close, Ctrl+PgUp/PgDn switch,
Ctrl+Shift+PgUp/PgDn move tab, Alt+1..9 jump, Ctrl+Shift+C/V copy/paste,
Ctrl+Shift+F find, Ctrl +/-/0 zoom. Verify in Preferences > Shortcuts.

## tmux keys (if installed with --tmux)

| Key | Action |
|---|---|
| Alt+T | New tab |
| Alt+W | Close pane |
| Alt+Q | Close window |
| Alt+Left / Right | Previous / next tab |
| Alt+Shift+Left / Right | Move tab |
| Alt+V / Alt+S | Split side-by-side / stacked |
| Alt+H/J/K/L | Move between panes |
| Alt+Shift+Arrow | Resize pane |
| Alt+Z | Zoom pane |
| Ctrl+B then R | Reload tmux.conf |

The drop-down runs tmux through xfce4-terminal's "Run a custom command
instead of my shell" (`tmux new-session -A -s guake`), so every drop-down
you open attaches to the same session. Note that this setting applies to
newly opened xfce4-terminal windows, not only the drop-down - and that
opening Terminal > Preferences and saving will reset it to whatever the
dialog last showed, so if tmux suddenly stops starting, re-enable it with:

    xfconf-query -c xfce4-terminal -p /run-custom-command -s true

Alt+1..9 are taken by xfce4-terminal's own tab switching. Use tmux's
Ctrl+B then 1..9 instead, or disable that shortcut in terminal preferences.
Pick either native tabs or tmux tabs to avoid confusion; tmux is better if
you want splits.

## Troubleshooting

- Nothing happens when a key is pressed: check
  `~/.config/termdrop/log` - the script logs failures there, because a
  keyboard shortcut has nowhere to print an error.
- "Drop-down window did not appear": check `echo $XDG_SESSION_TYPE` is
  `x11`, and that `xfce4-terminal --drop-down` works when run by hand.
- Opacity does not change: the compositor is off
  (`xfconf-query -c xfwm4 -p /general/use_compositing` should print `true`).
- Fullscreen doesn't cover the panel: this is expected with xfce4-terminal's
  drop-down (it respects the work area). Use `termdrop fullscreen` which
  uses xdotool to force true fullscreen.
- A key does nothing: another shortcut owns it; check xfce4-keyboard-settings
  or `xfconf-query -c xfce4-keyboard-shortcuts -lv | grep termdrop`.
- Run `./diagnose.sh > report.txt 2>&1` and look at the window labelled
  DROP-DOWN to see the live values.
- Run `termdrop doctor` for built-in diagnostics.
- F12 is global and no longer reaches other apps; change it in `KEYS`.
