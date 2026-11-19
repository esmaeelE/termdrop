#!/bin/bash
# Installer for termdrop. Usage: ./install.sh [--tmux] [--no-keys] [--no-autostart] [--systemd] [--no-systemd]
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
  echo "WARNING: Wayland session detected. termdrop needs X11 and will not work here."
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

# migrate config from the previous name (term-guake)
NEW_CONF="${XDG_CONFIG_HOME:-$HOME/.config}/termdrop"
OLD_CONF="${XDG_CONFIG_HOME:-$HOME/.config}/term-guake"
if [[ -d "$OLD_CONF" && ! -e "$NEW_CONF" ]]; then
  mv "$OLD_CONF" "$NEW_CONF"
  echo "Migrated config from ~/.config/term-guake"
fi

# migrate tmux.conf marker from the previous name
if [ -f "$HOME/.tmux.conf" ] && grep -q '# >>> term-guake >>>' "$HOME/.tmux.conf"; then
  sed -i 's/# >>> term-guake >>>/# >>> termdrop >>>/; s/# <<< term-guake <<</# <<< termdrop <<</' "$HOME/.tmux.conf"
fi

# remove old autostart entry from the previous name
rm -f "$HOME/.config/autostart/term-guake.desktop"

# remove old binary if present
rm -f "$BIN/term-guake"

# script
mkdir -p "$BIN"
install -m 755 "$DIR/termdrop" "$BIN/termdrop"
echo "Installed $BIN/termdrop"
case ":$PATH:" in *":$BIN:"*) ;; *) echo "Note: $BIN is not in your PATH (log out/in, or add it to ~/.profile)." ;; esac

# autostart (XFCE desktop entry or systemd user service)
if (( USE_SYSTEMD )); then
  mkdir -p "$HOME/.config/systemd/user"
  cp "$DIR/termdrop.service" "$HOME/.config/systemd/user/termdrop.service"
  if systemctl --user daemon-reload && systemctl --user enable termdrop.service; then
    echo "systemd user service installed and enabled"
  else
    # do not abort: keys/completion/man installation must still run
    echo "WARNING: could not enable termdrop.service (no user session?)." >&2
    echo "         Enable it later with: systemctl --user enable termdrop" >&2
  fi
  # exactly one autostart method: drop any XFCE entry from an earlier install
  rm -f "$HOME/.config/autostart/termdrop.desktop"
  AUTO=0
fi
if (( AUTO )); then
  mkdir -p "$HOME/.config/autostart"
  sed "s|@BIN@|$BIN|" "$DIR/termdrop.desktop" > "$HOME/.config/autostart/termdrop.desktop"
  echo "Autostart entry created"
fi

# keyboard shortcuts
if (( KEYS )); then
  "$BIN/termdrop" install-keys
fi

# tmux
if (( WANT_TMUX )); then
  CONF="$HOME/.tmux.conf"
  touch "$CONF"
  if grep -q '# >>> termdrop >>>' "$CONF"; then
    echo "tmux config already installed"
  else
    if [ -f "$DIR/termdrop-tmux.conf" ]; then
      { echo '# >>> termdrop >>>'; cat "$DIR/termdrop-tmux.conf"; echo '# <<< termdrop <<<'; } >> "$CONF"
      echo "Appended Guake-style config to $CONF"
    else
      echo "WARNING: $DIR/termdrop-tmux.conf not found; skipping tmux config" >&2
    fi
  fi
  echo "To start tmux automatically in the drop-down: Terminal > Preferences > General >"
  echo "  'Run a custom command instead of my shell' = tmux new-session -A -s guake"
fi

# bash completion
COMPLETION_DIR="$HOME/.local/share/bash-completion/completions"
if [ -d "$COMPLETION_DIR" ] || mkdir -p "$COMPLETION_DIR" 2>/dev/null; then
  cp "$DIR/termdrop-completion.bash" "$COMPLETION_DIR/termdrop"
  echo "Bash completion installed to $COMPLETION_DIR/termdrop"
fi

# man page
MAN_DIR="$HOME/.local/share/man/man1"
if command -v man >/dev/null 2>&1; then
  mkdir -p "$MAN_DIR"
  cp "$DIR/termdrop.1" "$MAN_DIR/termdrop.1"
  echo "Man page installed to $MAN_DIR/termdrop.1"
fi

echo
echo "Done. Press F12 (or run: termdrop toggle) to test."
echo "Run 'termdrop doctor' to verify everything is working."
