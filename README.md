<p align="center">
  <picture>
    <source media="(prefers-color-scheme: light)" srcset="assets/logo-light.svg">
    <img src="assets/logo.svg" width="180" alt="termdrop logo">
  </picture>
</p>

<h1 align="center">termdrop</h1>
<p align="center">A Guake-style drop-down terminal for XFCE, built on <code>xfce4-terminal --drop-down</code>.</p>

<p align="center">
  <sub>X11 only · XFCE · global shortcuts · tmux-ready</sub>
</p>

---

## Highlights

- **One-key toggle** — F12, with reliable drop-down window detection
- **Live controls** — fullscreen, opacity, size, edge, and alignment
- **Native behavior** — uses xfce4-terminal settings (correct monitor/work area, no resize jitter)
- **Optional tmux preset** — tabs and splits, ready to use
- **Safe by default** — allowlisted config parsing, lockfile, and diagnostic logs

> Opacity requires the xfwm4 compositor. Wayland is not supported.

## Install

```bash
git clone https://github.com/esmaeelE/termdrop.git && cd termdrop
./install.sh --tmux
```

| Option | Effect |
|---|---|
| `--tmux` | Append the Guake-style tmux config to `~/.tmux.conf` |
| `--no-keys` | Skip global shortcut registration |
| `--no-autostart` | Skip login autostart entry |
| `--systemd` | Use a systemd user service instead of XFCE autostart |
| `--no-deps` | Skip dependency installation |

Installs to `~/.local/bin` (binary, completion, man page) and migrates older `term-guake` installs.  
Uninstall: `./uninstall.sh` (add `--keep-config` to preserve settings).

## Quick Start

1. Press **F12** (or run `termdrop toggle`).
2. In **Terminal > Preferences > Drop-down**:
   - untick *Keep window open when it loses focus* to hide on click-away
   - set your preferred size/position (termdrop manages the same settings)
3. Run `termdrop doctor` to verify setup.

**Optional tmux auto-start:** set *Preferences > General > Run a custom command* to  
`tmux new-session -A -s termdrop`

## Shortcuts

| Key | Action |
|---|---|
| `F12` | Show / hide |
| `Super+Alt+Enter` | Toggle fullscreen |
| `Super+Alt+Up/Down` | Height +/- step |
| `Super+Alt+Left/Right` | Width +/- step |
| `Ctrl+Shift+Up/Down` | Opacity +/- step |
| `Super+Alt+Home` | Reset size & opacity |
| `Super+Alt+End` | Toggle top/bottom edge |
| `Super+Alt+Print` | Screenshot drop-down |
| `Super+Shift+Print` | Start/stop screen recording |

To rebind, edit `KEYS` in `termdrop`, then run `termdrop remove-keys && termdrop install-keys`.

## Commands

```text
toggle | show | hide | init
fullscreen
opacity  up|down|set N      (20..100)
height   up|down|set N      (10..100)
width    up|down|set N      (20..100)
edge     top|bottom|toggle
align    left|center|right
ontop | reset | status | version | reload | doctor
screenshot [file] | screenrecord [file]
install-keys | remove-keys
```

Full reference: `man termdrop`

## Config

Defaults live at the top of `termdrop` (`STEP`, `DEF_HEIGHT`, `DEF_WIDTH`, `DEF_OPACITY`, `WAIT_TIMEOUT`, `KEYS`).

Optional overrides (`~/.config/termdrop/config`):

```sh
STEP=10
DEF_HEIGHT=60
```

Only allowlisted numeric termdrop settings are applied; invalid keys are ignored and logged.

Runtime files in `~/.config/termdrop/`: `config`, `state`, `log`, `lock`, `recorder.pid`.

## How It Works

- Targets the real drop-down window by X role `xfce4-terminal-dropdown` (not WM_CLASS).
- Updates xfce4-terminal xfconf (`/dropdown-*`) so geometry is applied natively on the active monitor/work area.
- Reapplies opacity via `_NET_WM_WINDOW_OPACITY` when shown (compositor required).
- Uses xdotool only where needed (true fullscreen/panel coverage).
- Guards with `flock` and parses config/state via `safe_source()` (no code execution).

## Tmux (Optional)

Install with `--tmux`. Common keys: `Alt+T` new tab, `Alt+W` close pane, `Alt+Left/Right` switch tabs, `Alt+V/S` split, `Alt+H/J/K/L` move panes, `Alt+Z` zoom, `Ctrl+B r` reload config.

Runs as `tmux new-session -A -s termdrop`, so all drop-down windows share one session.

## Troubleshooting

| Issue | Check |
|---|---|
| Shortcut does nothing | `~/.config/termdrop/log` and `xfconf-query -c xfce4-keyboard-shortcuts -lv \| grep termdrop` |
| No window appears | Confirm X11 (`echo $XDG_SESSION_TYPE`) and `xfce4-terminal --drop-down` works manually |
| Opacity unchanged | Enable compositor: `xfconf-query -c xfwm4 -p /general/use_compositing` |
| Fullscreen misses panel | Expected natively; use `termdrop fullscreen` |

Diagnostics: `termdrop doctor` or `./diagnose.sh > report.txt 2>&1`

## Development

```bash
make test
```

Runs syntax checks, shellcheck (if installed), and headless suites (`tests/run.sh`, `tests/run-install.sh`) with stubbed tools — no X session required.
