#!/bin/bash
# Collects diagnostic info about the termdrop / drop-down setup.
# Run it either way - it shows the live state:
#   ./diagnose.sh > report.txt 2>&1
set -uo pipefail

STATE="${XDG_CONFIG_HOME:-$HOME/.config}/termdrop/state"
LOG="${XDG_CONFIG_HOME:-$HOME/.config}/termdrop/log"
CONF_FILE="${XDG_CONFIG_HOME:-$HOME/.config}/termdrop/config"

echo "== session"
# ${VAR:-} guards: this script runs in broken sessions where these may be unset
echo "XDG_SESSION_TYPE=${XDG_SESSION_TYPE:-}  DESKTOP=${XDG_CURRENT_DESKTOP:-}  DISPLAY=${DISPLAY:-}"
echo "== versions"
# prefer the local script over whatever termdrop happens to be on $PATH
LOCAL_TD="$(dirname "$0")/termdrop"
if [ -x "$LOCAL_TD" ]; then
  echo "termdrop: $( "$LOCAL_TD" version 2>/dev/null || echo 'local script present but errored' )"
else
  echo "termdrop: $(termdrop version 2>/dev/null || echo 'not installed')"
fi
xfce4-terminal --version 2>&1 | head -1
xfwm4 --version 2>&1 | head -1
xdotool version 2>&1
wmctrl -m 2>&1 | head -3
echo "== capture tools (screenshot/screenrecord)"
command -v import >/dev/null && echo "  import (imagemagick) OK" || echo "  import missing (screenshot needs it)"
command -v ffmpeg >/dev/null && echo "  ffmpeg OK" || echo "  ffmpeg missing (screenrecord needs it)"
echo "== compositor (must be on for opacity)"
xfconf-query -c xfwm4 -p /general/use_compositing 2>&1
echo "== workarea / monitors"
xprop -root _NET_WORKAREA 2>&1
xrandr --listmonitors 2>&1
echo "== xfce4-terminal drop-down settings"
xfconf-query -c xfce4-terminal -lv 2>&1 | grep -iE 'drop|background-darkness|background-mode'
echo "== termdrop state"; cat "$STATE" 2>&1
echo "== termdrop config"; cat "$CONF_FILE" 2>&1
echo "== termdrop log (last 20 lines)"; tail -20 "$LOG" 2>&1
echo "== xfce4-terminal windows, labelled"
for w in $(xdotool search --class xfce4-terminal 2>/dev/null); do
  role=$(xprop -id "$w" WM_WINDOW_ROLE 2>/dev/null | sed 's/.*= //')
  case $role in
    *dropdown*) label="DROP-DOWN (this is the window termdrop controls)" ;;
    *)          label="normal/helper window" ;;
  esac
  echo "-- window $w  $label"
  xwininfo -id "$w" 2>&1 | grep -E 'Width|Height|Absolute upper-left|Map State'
  xprop -id "$w" WM_CLASS WM_NAME WM_WINDOW_ROLE _NET_WM_WINDOW_TYPE \
        _NET_WM_STATE _NET_WM_WINDOW_OPACITY _NET_WM_PID 2>&1 | sed 's/^/   /'
done
echo "== active window"
a=$(xdotool getactivewindow 2>&1); echo "$a"; xprop -id "$a" WM_CLASS WM_NAME 2>&1
echo "== registered termdrop shortcuts"
xfconf-query -c xfce4-keyboard-shortcuts -lv 2>&1 | grep -i "termdrop"
echo "== processes"
pgrep -a xfce4-terminal || true
pgrep -a guake || true
echo "== done"
