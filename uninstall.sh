#!/bin/bash
# Removes termdrop, its shortcuts, autostart entry, tmux block,
# bash completion, man page, and systemd user service.
set -euo pipefail

BIN="$HOME/.local/bin"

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
rm -rf "${XDG_CONFIG_HOME:-$HOME/.config}/termdrop"

# remove tmux block (both current and previous marker)
if [ -f "$HOME/.tmux.conf" ]; then
  sed -i '/# >>> termdrop >>>/,/# <<< termdrop <<</d; /# >>> term-guake >>>/,/# <<< term-guake <<</d' "$HOME/.tmux.conf"
fi

# reload systemd
if command -v systemctl >/dev/null 2>&1; then
  systemctl --user daemon-reload 2>/dev/null || true
fi

echo "Removed. (Installed apt packages were left in place.)"
