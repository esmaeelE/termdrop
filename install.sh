#!/bin/bash
# Installer for term-guake. Usage: ./install.sh [--tmux] [--no-keys] [--no-autostart] [--systemd] [--no-systemd]
set -euo pipefail

DIR=$(dirname "$(readlink -f "$0")")
BIN="$HOME/.local/bin"
WANT_TMUX=0; KEYS=1; AUTO=1; USE_SYSTEMD=0
for a in "$@"; do
  case $a in
    --tmux) WANT_TMUX=1 ;;
    --no-keys) KEYS=0 ;;
    --no-autostart) AUTO=0 ;;
    --systemd) USE_SYSTEMD=1 ;;
    --no-systemd) USE_SYSTEMD=0 ;;
    *) echo "Unknown option: $a"; exit 1 ;;
  esac
done

if [ "${XDG_SESSION_TYPE:-}" = "wayland" ]; then
  echo "WARNING: Wayland session detected. term-guake needs X11 and will not work here."
fi

# dependencies
#   wmctrl is optional: only the `ontop` command needs it
need=()
for pair in xdotool:xdotool xprop:x11-utils xwininfo:x11-utils \
            xrandr:x11-xserver-utils xfconf-query:xfconf; do
  cmd=${pair%%:*}; pkg=${pair#*:}
  command -v "$cmd" >/dev/null || need+=("$pkg")
done
(( WANT_TMUX )) && ! command -v tmux >/dev/null && need+=(tmux)
if (( ${#need[@]} )); then
  mapfile -t need < <(printf '%s\n' "${need[@]}" | sort -u)
  echo "Installing: ${need[*]}"
  sudo apt-get install -y "${need[@]}" || { echo "apt install failed"; exit 1; }
fi

# script
mkdir -p "$BIN"
install -m 755 "$DIR/term-guake" "$BIN/term-guake"
echo "Installed $BIN/term-guake"
case ":$PATH:" in *":$BIN:"*) ;; *) echo "Note: $BIN is not in your PATH (log out/in, or add it to ~/.profile)." ;; esac

# autostart (XFCE desktop entry or systemd user service)
if (( USE_SYSTEMD )); then
  mkdir -p "$HOME/.config/systemd/user"
  cp "$DIR/term-guake.service" "$HOME/.config/systemd/user/term-guake.service"
  systemctl --user daemon-reload
  systemctl --user enable term-guake.service
  echo "systemd user service installed and enabled"
  AUTO=0  # skip XFCE autostart if systemd is used
fi
if (( AUTO )); then
  mkdir -p "$HOME/.config/autostart"
  sed "s|@BIN@|$BIN|" "$DIR/term-guake.desktop" > "$HOME/.config/autostart/term-guake.desktop"
  echo "Autostart entry created"
fi

# keyboard shortcuts
if (( KEYS )); then
  "$BIN/term-guake" install-keys
fi

# tmux
if (( WANT_TMUX )); then
  CONF="$HOME/.tmux.conf"
  touch "$CONF"
  if grep -q '# >>> term-guake >>>' "$CONF"; then
    echo "tmux config already installed"
  else
    { echo '# >>> term-guake >>>'; cat "$DIR/tmux-guake.conf"; echo '# <<< term-guake <<<'; } >> "$CONF"
    echo "Appended Guake-style config to $CONF"
  fi
  echo "To start tmux automatically in the drop-down: Terminal > Preferences > General >"
  echo "  'Run a custom command instead of my shell' = tmux new-session -A -s guake"
fi

# bash completion
COMPLETION_DIR="$HOME/.local/share/bash-completion/completions"
if [ -d "$COMPLETION_DIR" ] || mkdir -p "$COMPLETION_DIR" 2>/dev/null; then
  cp "$DIR/term-guake-completion.bash" "$COMPLETION_DIR/term-guake"
  echo "Bash completion installed to $COMPLETION_DIR/term-guake"
fi

# man page
MAN_DIR="$HOME/.local/share/man/man1"
if command -v man >/dev/null 2>&1; then
  mkdir -p "$MAN_DIR"
  cp "$DIR/term-guake.1" "$MAN_DIR/term-guake.1"
  echo "Man page installed to $MAN_DIR/term-guake.1"
fi

echo
echo "Done. Press F12 (or run: term-guake toggle) to test."
echo "Run 'term-guake doctor' to verify everything is working."
