#!/bin/bash
# Removes termdrop, its shortcuts, autostart entry, tmux block,
# bash completion, man page, and systemd user service.
set -euo pipefail

BIN="$HOME/.local/bin"
KEEP_CONFIG=0
for a in "$@"; do
  case $a in
    --keep-config) KEEP_CONFIG=1 ;;
    -h|--help)
      echo "Usage: ./uninstall.sh [--keep-config]"
      exit 0 ;;
    *) echo "Unknown option: $a"; exit 1 ;;
  esac
done

# remove keyboard shortcuts first (needs the script)
if [ -x "$BIN/termdrop" ]; then
  "$BIN/termdrop" remove-keys
fi

# remove autostart
rm -f "$HOME/.config/autostart/termdrop.desktop"

# remove systemd user service
if command -v systemctl >/dev/null 2>&1; then
  systemctl --user disable termdrop.service 2>/dev/null || true
  systemctl --user stop termdrop.service 2>/dev/null || true
fi
rm -f "$HOME/.config/systemd/user/termdrop.service"

# remove bash completion
rm -f "$HOME/.local/share/bash-completion/completions/termdrop"

# remove man page
rm -f "$HOME/.local/share/man/man1/termdrop.1"

# remove script
rm -f "$BIN/termdrop"

# remove config dir (state, log, lock, config)
CONF_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/termdrop"
if (( KEEP_CONFIG )); then
  rm -f "$CONF_DIR/lock" "$CONF_DIR/recorder.pid"
  echo "Kept config in $CONF_DIR"
else
  rm -rf "$CONF_DIR"
fi

# remove tmux block (both current and previous marker)
if [ -f "$HOME/.tmux.conf" ]; then
  sed -i '/# >>> termdrop >>>/,/# <<< termdrop <<</d; /# >>> term-guake >>>/,/# <<< term-guake <<</d' "$HOME/.tmux.conf"
fi

# reload systemd
if command -v systemctl >/dev/null 2>&1; then
  systemctl --user daemon-reload 2>/dev/null || true
fi

echo "Removed. (Installed apt packages were left in place.)"
