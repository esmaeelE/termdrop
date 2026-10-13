#!/bin/bash
# Removes term-guake, its shortcuts, autostart entry, tmux block,
# bash completion, man page, and systemd user service.
set -euo pipefail

BIN="$HOME/.local/bin"

# remove keyboard shortcuts first (needs the script)
if [ -x "$BIN/term-guake" ]; then
  "$BIN/term-guake" remove-keys
fi

# remove autostart
rm -f "$HOME/.config/autostart/term-guake.desktop"

# remove systemd user service
if command -v systemctl >/dev/null 2>&1; then
  systemctl --user disable term-guake.service 2>/dev/null || true
  systemctl --user stop term-guake.service 2>/dev/null || true
fi
rm -f "$HOME/.config/systemd/user/term-guake.service"

# remove bash completion
rm -f "$HOME/.local/share/bash-completion/completions/term-guake"

# remove man page
rm -f "$HOME/.local/share/man/man1/term-guake.1"

# remove script
rm -f "$BIN/term-guake"

# remove config dir (state, log, lock, config)
rm -rf "${XDG_CONFIG_HOME:-$HOME/.config}/term-guake"

# remove tmux block
if [ -f "$HOME/.tmux.conf" ]; then
  sed -i '/# >>> term-guake >>>/,/# <<< term-guake <<</d' "$HOME/.tmux.conf"
fi

# reload systemd
if command -v systemctl >/dev/null 2>&1; then
  systemctl --user daemon-reload 2>/dev/null || true
fi

echo "Removed. (Installed apt packages were left in place.)"
