# termdrop: Guake-style drop-down terminal for XFCE

Wraps `xfce4-terminal --drop-down` with a helper script that adds global
shortcuts for toggle, full screen, opacity, height, width, screen edge and
alignment, plus an optional tmux config for tabs and split panes.

Requires an X11 session (not Wayland). Opacity additionally needs the xfwm4
compositor (Settings > Window Manager Tweaks > Compositor).

## Install

    git clone https://github.com/esmaeelE/termdrop.git && cd termdrop
    ./install.sh --tmux

Options:

| Flag | Effect |
|---|---|
| `--tmux` | append the Guake-style tmux config to `~/.tmux.conf` |
| `--no-keys` | do not register the global shortcuts |
| `--no-autostart` | do not create the login autostart entry |
| `--systemd` | start via a systemd user service instead of XFCE autostart |

The installer puts `termdrop` in `~/.local/bin`, registers the shortcuts,
installs bash completion and the man page, and migrates an older
`term-guake` install automatically. Uninstall with `./uninstall.sh`.

## First run

Press **F12** (or run `termdrop toggle`). Then, once:

1. **Terminal > Preferences > Drop-down:**
   - untick "Keep window open when it loses focus" to hide on click-away
   - set the size/position you like - termdrop writes the same settings,
     so its shortcuts will override them
2. Run `termdrop doctor` to verify dependencies, compositor and shortcuts.

Optional, for tmux inside the drop-down: Preferences > General >
"Run a custom command instead of my shell": `tmux new-session -A -s guake`
(this applies to every xfce4-terminal window, not just the drop-down).

## Global shortcuts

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

To rebind: edit `KEYS` at the top of the `termdrop` script, then run
`termdrop remove-keys` followed by `termdrop install-keys`. `remove-keys`
scans `xfconf-query -c xfce4-keyboard-shortcuts -lv` and removes every
shortcut whose command points at termdrop, so bindings from an older `KEYS`
are not left behind.

`align left|center|right` and `width set 60` have no default key; add your
own entry to `KEYS` if you want one.

## Commands

    termdrop toggle         show/hide (F12)
    termdrop show           show (start if needed, re-apply opacity)
    termdrop hide           hide if visible
    termdrop init           start hidden (used by autostart)
    termdrop fullscreen     toggle full-screen (no animation, covers panel)
    termdrop opacity up|down|set N      N = 20..100
    termdrop height up|down|set N       N = 10..100 (% of screen height)
    termdrop width  up|down|set N       N = 20..100 (% of screen width)
    termdrop edge top|bottom|toggle
    termdrop align left|center|right
    termdrop ontop          toggle always-on-top (needs wmctrl)
    termdrop reset          restore defaults
    termdrop status         show settings + live window info
    termdrop version        print version (--version, -V also work)
    termdrop reload         reload config + re-apply opacity while visible
    termdrop doctor         check compositor, dependencies, shortcuts
    termdrop screenshot [file]     capture drop-down (imagemagick or scrot)
    termdrop screenrecord [file]   record drop-down to MP4 (ffmpeg, toggle)
    termdrop install-keys / remove-keys

`man termdrop` documents everything in detail.

## Configuration

Edit the variables at the top of `termdrop` (STEP, DEF_HEIGHT, DEF_WIDTH,
DEF_OPACITY, WAIT_TIMEOUT, and KEYS). KEYS is a bash array, so it can only
be edited in the script itself (then rebind as described above).

For everything else you can create `~/.config/termdrop/config` to override
them without modifying the script:

    STEP=10
    DEF_HEIGHT=60
    WAIT_TIMEOUT=100

The config file is parsed with an allowlist: only termdrop's own settings
are applied (values must be digits). Anything else - other variable
names, `KEYS`, code - is ignored and logged to `~/.config/termdrop/log`.

Files used at runtime (all under `~/.config/termdrop/`):

| File | Purpose |
|---|---|
| `config` | optional overrides (see above) |
| `state` | persisted opacity and fullscreen-restore values |
| `log` | failures - keyboard shortcuts have nowhere to print errors |
| `lock` | prevents concurrent instances (double-press F12) |
| `recorder.pid` | running `screenrecord` toggle state |

## Bash completion

`install.sh` copies `termdrop-completion.bash` to
`~/.local/share/bash-completion/completions/termdrop` (or source it from
`~/.bashrc`):

    $ termdrop <Tab>
    toggle  show  hide  init  fullscreen  opacity  height  width  edge  align  ontop  reset  status  version  reload  doctor  screenshot  screenrecord  install-keys  remove-keys

    $ termdrop edge <Tab>
    top  bottom  toggle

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
- State and config files are parsed with `safe_source()`: an allowlist of
  termdrop's own settings, so a tampered file cannot inject code or
  redirect commands (`PATH`, `LD_PRELOAD`, ... are ignored and logged).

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

## Development

    make test

runs syntax checks, shellcheck, and two headless test suites - real
commands executed against stubbed tools, so no X session, XFCE desktop or
package manager access is needed:

- `tests/run.sh` - termdrop's own commands (stubbed
  `xdotool`/`xfconf-query`/`ffmpeg`/...)
- `tests/run-install.sh` - `install.sh`/`uninstall.sh` against a temp
  `$HOME` with stubbed `sudo`/`systemctl`

See `CONTRIBUTING.md`. Release history lives in `CHANGELOG.md`; this
project is GPL-3.0-or-later.
