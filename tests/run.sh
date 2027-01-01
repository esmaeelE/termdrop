#!/bin/bash
# Headless test suite for termdrop: stubs the X/xfconf tools (tests/stubs)
# and runs real termdrop commands against them. No X session or XFCE
# desktop is required; a temp dir keeps the real ~/.config untouched.
set -uo pipefail

ROOT=$(cd "$(dirname "$0")/.." && pwd)
TD="$ROOT/termdrop"
STUBS="$ROOT/tests/stubs"

WORK=$(mktemp -d -t termdrop-tests.XXXXXX)
trap 'rm -rf "$WORK"' EXIT

export STUB_STATE="$WORK/stub-state"
export XDG_CONFIG_HOME="$WORK/xdg"
export DISPLAY=":99"
export XDG_SESSION_TYPE=x11
mkdir -p "$STUB_STATE" "$XDG_CONFIG_HOME/termdrop"
export PATH="$STUBS:$PATH"

CONF="$XDG_CONFIG_HOME/termdrop/config"
STATEF="$XDG_CONFIG_HOME/termdrop/state"
LOGF="$XDG_CONFIG_HOME/termdrop/log"
SETLOG="$STUB_STATE/set"
REMOVED="$STUB_STATE/removed"
PIDF="$XDG_CONFIG_HOME/termdrop/recorder.pid"

pass=0; fail=0
ok()  { printf '  ok   %s\n' "$1"; pass=$((pass + 1)); }
bad() { printf '  FAIL %s\n' "$1"; fail=$((fail + 1)); }

assert_rc0() { # <desc> <cmd...>
  local desc=$1; shift
  if "$@" >/dev/null 2>&1; then ok "$desc"; else bad "$desc"; fi
}
assert_eq() { # <desc> <got> <want>
  if [ "$2" = "$3" ]; then ok "$1"; else bad "$1 [got: $2, want: $3]"; fi
}
assert_contains() { # <desc> <needle> <haystack>
  case "$3" in *"$2"*) ok "$1" ;; *) bad "$1 [wanted: $2]" ;; esac
}
assert_grep() { # <desc> <ERE> <file>
  if grep -Eq "$2" "$3" 2>/dev/null; then ok "$1"; else bad "$1 [ERE: $2]"; fi
}
assert_not_grep() { # <desc> <ERE> <file>
  if grep -Eq "$2" "$3" 2>/dev/null; then bad "$1 [unexpected: $2]"; else ok "$1"; fi
}
assert_count() { # <desc> <want-n> <fixed-string> <file>
  local n
  n=$(grep -Fc "$3" "$4" 2>/dev/null || true)
  assert_eq "$1" "${n:-0}" "$2"
}

echo "== termdrop headless test suite"

# --- usage / version ------------------------------------------------
echo "-- usage"
out=$("$TD" version 2>&1)
assert_contains "version"              "termdrop v2.4" "$out"
out=$("$TD" --version 2>&1)
assert_contains "--version accepted"   "termdrop v2.4" "$out"
out=$("$TD" -V 2>&1)
assert_contains "-V accepted"          "termdrop v2.4" "$out"
assert_rc0 "help exits 0" "$TD" help
if "$TD" >/dev/null 2>&1; then bad "no-args exits 1"; else ok "no-args exits 1"; fi
if "$TD" bogus >/dev/null 2>&1; then bad "unknown command exits 1"; else ok "unknown command exits 1"; fi

# --- safe_source allowlist + validation -----------------------------
echo "-- config parsing"
printf 'PATH=/evil/bin\nLD_PRELOAD=/tmp/evil.so\nIFS=,\nKEYS=F12|toggle\nSTEP=10\n' > "$CONF"
assert_rc0 "hostile config still runs" "$TD" version
assert_grep "PATH skipped"      "non-whitelisted key 'PATH'"     "$LOGF"
assert_grep "LD_PRELOAD skipped" "non-whitelisted key 'LD_PRELOAD'" "$LOGF"
assert_grep "IFS skipped"       "non-whitelisted key 'IFS'"      "$LOGF"
assert_grep "KEYS skipped"      "non-whitelisted key 'KEYS'"     "$LOGF"
out=$("$TD" status 2>/dev/null)
assert_contains "STEP=10 applied from config" "step             10%" "$out"

printf 'OPACITY=abc\n' > "$CONF"
assert_rc0 "non-numeric value: script still runs" "$TD" version
assert_grep "OPACITY=abc skipped" "non-numeric OPACITY='abc'" "$LOGF"

printf 'DEF_OPACITY=90\n' > "$CONF"
out=$("$TD" status 2>/dev/null)
assert_contains "DEF_OPACITY applies on first run" "opacity          90%" "$out"

# --- clamping -------------------------------------------------------
echo "-- clamping"
assert_rc0 "opacity set 150" "$TD" opacity set 150
assert_grep "opacity clamped to 100" '^OPACITY=100$' "$STATEF"
assert_rc0 "opacity set 5" "$TD" opacity set 5
assert_grep "opacity clamped to 20" '^OPACITY=20$' "$STATEF"
assert_rc0 "height up" "$TD" height up
assert_grep "height 50 -> 55" '^/dropdown-height=55$' "$SETLOG"

# --- window commands (stubs report a visible drop-down) -------------
echo "-- window commands"
assert_rc0 "show"   "$TD" show
assert_rc0 "hide"   "$TD" hide
assert_rc0 "init"   "$TD" init
assert_rc0 "toggle" "$TD" toggle
sleep 0.3   # toggle_native is backgrounded; let the stub record it
assert_grep "toggle asked the terminal to toggle" '^--drop-down$' "$STUB_STATE/xfce4-terminal.log"

# --- keyboard shortcuts --------------------------------------------
echo "-- shortcuts"
: > "$SETLOG"
assert_rc0 "install-keys" "$TD" install-keys
assert_count "12 bindings written" 12 "$TD" "$SETLOG"
assert_grep "F12 bound to toggle" 'custom/F12=.* toggle$' "$SETLOG"

: > "$REMOVED"
assert_rc0 "remove-keys (scan)" "$TD" remove-keys
assert_count "scan removed only the termdrop binding" 1 "custom/F12" "$REMOVED"
assert_not_grep "unrelated binding untouched" '<Super>p' "$REMOVED"

: > "$REMOVED"
assert_rc0 "remove-keys (fallback)" env STUB_LV_FAIL=1 "$TD" remove-keys
assert_count "fallback removed all 12 KEYS" 12 "custom/" "$REMOVED"

# --- screenshot / screenrecord -------------------------------------
echo "-- capture"
out=$("$TD" screenshot "$WORK/shot.png" 2>&1)
assert_contains "screenshot saved message" "Saved $WORK/shot.png" "$out"
assert_rc0 "screenshot file exists" test -f "$WORK/shot.png"

if command -v setsid >/dev/null 2>&1; then
  out=$("$TD" screenrecord "$WORK/rec.mp4" 2>&1)
  assert_contains "screenrecord start message" "Recording the drop-down to $WORK/rec.mp4" "$out"
  assert_rc0 "recorder pidfile written" test -s "$PIDF"
  sleep 0.3
  assert_grep "ffmpeg invoked with x11grab" 'x11grab' "$STUB_STATE/ffmpeg.log"
  assert_grep "ffmpeg got the output path" "$WORK/rec.mp4" "$STUB_STATE/ffmpeg.log"
  assert_rc0 "screenrecord stop" "$TD" screenrecord
  assert_rc0 "recorder pidfile removed" test ! -e "$PIDF"
  assert_grep "stop notified" 'Recording stopped' "$STUB_STATE/notify.log"
else
  echo "  skip screenrecord tests (setsid not installed)"
fi

# --- geometry / modes ----------------------------------------------
echo "-- geometry / modes"
: > "$SETLOG"
assert_rc0 "edge top" "$TD" edge top
assert_grep "edge top sets 0" '^/dropdown-position-vertical=0$' "$SETLOG"
assert_rc0 "edge bottom" "$TD" edge bottom
assert_grep "edge bottom sets 100" '^/dropdown-position-vertical=100$' "$SETLOG"
assert_rc0 "align left" "$TD" align left
assert_grep "align left sets 0" '^/dropdown-position=0$' "$SETLOG"
assert_rc0 "align center" "$TD" align center
assert_grep "align center sets 50" '^/dropdown-position=50$' "$SETLOG"

: > "$SETLOG"; rm -f "$STATEF"
assert_rc0 "fullscreen enter" "$TD" fullscreen
assert_grep "fullscreen sets height 100" '^/dropdown-height=100$' "$SETLOG"
assert_grep "fullscreen sets width 100" '^/dropdown-width=100$' "$SETLOG"
assert_grep "fullscreen saves restore height" '^RESTORE_H=50$' "$STATEF"
assert_rc0 "fullscreen leave restores" "$TD" fullscreen
assert_grep "fullscreen restores height" '^/dropdown-height=50$' "$SETLOG"
assert_grep "fullscreen clears restore" '^RESTORE_H=$' "$STATEF"

: > "$SETLOG"; printf 'OPACITY=55\nRESTORE_H=50\nRESTORE_W=100\nRESTORE_ANIM=200\n' > "$STATEF"
assert_rc0 "height up clears fullscreen restore" "$TD" height up
assert_grep "height changed" '^/dropdown-height=55$' "$SETLOG"
assert_grep "restore cleared by height" '^RESTORE_H=$' "$STATEF"

: > "$SETLOG"
assert_rc0 "reset" "$TD" reset
assert_grep "reset height default" '^/dropdown-height=50$' "$SETLOG"
assert_grep "reset width default" '^/dropdown-width=100$' "$SETLOG"
assert_grep "reset align center" '^/dropdown-position=50$' "$SETLOG"

# --- doctor / reload / diagnose ------------------------------------
echo "-- diagnostics"
"$TD" doctor > "$WORK/doctor.out" 2>&1
assert_eq "doctor exit 0" "$?" 0
assert_grep "doctor: shortcuts bound" '12/12 bound' "$WORK/doctor.out"
assert_not_grep "doctor: wmctrl never FAILs" '\[FAIL\] wmctrl' "$WORK/doctor.out"
assert_not_grep "doctor: ffmpeg never FAILs" '\[FAIL\] ffmpeg' "$WORK/doctor.out"

STUB_NO_WIN=1 "$TD" doctor > "$WORK/doctor-idle.out" 2>&1
assert_eq "doctor idle exit 0" "$?" 0
assert_grep "doctor idle: reports not running" '\[INFO\] xfce4-terminal not running' "$WORK/doctor-idle.out"
assert_not_grep "doctor idle: no FAIL for not running" '\[FAIL\].*not running' "$WORK/doctor-idle.out"

printf 'STEP=25\n' > "$CONF"
out=$("$TD" reload 2>&1)
assert_contains "reload message" "Config reloaded" "$out"
out=$("$TD" status 2>/dev/null)
assert_contains "reloaded STEP applied" "step             25%" "$out"

out=$("$ROOT/diagnose.sh" 2>&1)
assert_contains "diagnose.sh runs to completion" "== done" "$out"

echo
echo "== $pass passed, $fail failed =="
[ "$fail" -eq 0 ]
