#!/bin/bash
# Headless install/uninstall test suite for termdrop.
#
# Runs install.sh / uninstall.sh with $HOME pointed at a temp dir and with
# stubbed sudo / systemctl / xfconf tools first on PATH, so the real home
# directory, the package manager and the user session are never touched.
set -uo pipefail

ROOT=$(cd "$(dirname "$0")/.." && pwd)
STUBS="$ROOT/tests/stubs"

WORK=$(mktemp -d -t termdrop-install.XXXXXX)
trap 'rm -rf "$WORK"' EXIT

export HOME="$WORK/home"
export XDG_CONFIG_HOME="$HOME/.config"
export STUB_STATE="$WORK/stub-state"
export DISPLAY=":99"
export XDG_SESSION_TYPE=x11
export PATH="$STUBS:$PATH"
mkdir -p "$HOME" "$STUB_STATE"

BIN="$HOME/.local/bin"
CONF="$XDG_CONFIG_HOME/termdrop"
OLD_CONF="$XDG_CONFIG_HOME/term-guake"
AUTOSTART="$HOME/.config/autostart/termdrop.desktop"
OLD_AUTOSTART="$HOME/.config/autostart/term-guake.desktop"
SERVICE="$HOME/.config/systemd/user/termdrop.service"
COMPLETION="$HOME/.local/share/bash-completion/completions/termdrop"
MANPAGE="$HOME/.local/share/man/man1/termdrop.1"
TMUXCONF="$HOME/.tmux.conf"
SETLOG="$STUB_STATE/set"
REMOVED="$STUB_STATE/removed"
SUDOLOG="$STUB_STATE/sudo.log"
SYSLOG="$STUB_STATE/systemctl.log"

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
assert_not_contains() { # <desc> <needle> <haystack>
  case "$3" in *"$2"*) bad "$1 [unwanted: $2]" ;; *) ok "$1" ;; esac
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

# wipe the fake home and the recorded tool calls between scenarios
fresh() {
  rm -rf "$HOME"
  mkdir -p "$HOME"
  rm -f "$SETLOG" "$REMOVED" "$SUDOLOG" "$SYSLOG" "$STUB_STATE/xfconf.log"
}

echo "== termdrop install/uninstall test suite"

# --- argument handling ---------------------------------------------
echo "-- argument handling"
out=$("$ROOT/install.sh" --bogus 2>&1); rc=$?
assert_eq "unknown option exits 1" "$rc" 1
assert_contains "unknown option message" "Unknown option: --bogus" "$out"
out=$("$ROOT/install.sh" --help 2>&1); rc=$?
assert_eq "--help exits 0" "$rc" 0
assert_contains "--help shows usage" "Usage: ./install.sh" "$out"

# --- plain install ---------------------------------------------------
echo "-- plain install"
fresh
out=$("$ROOT/install.sh" 2>&1); rc=$?
assert_eq "exit 0" "$rc" 0
assert_contains "installed message" "Installed $BIN/termdrop" "$out"
assert_contains "PATH note" "is not in your PATH" "$out"
assert_contains "autostart message" "Autostart entry created" "$out"
assert_contains "done hint" "Press F12" "$out"
assert_rc0 "binary installed and executable" test -x "$BIN/termdrop"
assert_grep "autostart Exec substituted" "^Exec=$BIN/termdrop init$" "$AUTOSTART"
assert_count "12 shortcuts registered" 12 "$BIN/termdrop" "$SETLOG"
assert_rc0 "bash completion installed" test -f "$COMPLETION"
if command -v man >/dev/null 2>&1; then
  assert_rc0 "man page installed" test -f "$MANPAGE"
fi
assert_rc0 "deps satisfied: no package manager call" test ! -e "$SUDOLOG"

echo "-- repeat install"
: > "$SETLOG"
out=$("$ROOT/install.sh" 2>&1); rc=$?
assert_eq "second install exit 0" "$rc" 0
assert_count "shortcuts re-registered (not duplicated)" 12 "$BIN/termdrop" "$SETLOG"

# --- install flags ---------------------------------------------------
echo "-- --no-keys"
fresh
out=$("$ROOT/install.sh" --no-keys 2>&1); rc=$?
assert_eq "exit 0" "$rc" 0
assert_rc0 "binary still installed" test -x "$BIN/termdrop"
assert_rc0 "no shortcuts written" test ! -s "$SETLOG"
assert_contains "autostart still created" "Autostart entry created" "$out"

echo "-- --no-deps"
fresh
out=$("$ROOT/install.sh" --no-deps --no-keys --no-autostart 2>&1); rc=$?
assert_eq "--no-deps accepted" "$rc" 0
assert_rc0 "binary installed with --no-deps" test -x "$BIN/termdrop"

echo "-- --no-autostart"
fresh
out=$("$ROOT/install.sh" --no-autostart 2>&1); rc=$?
assert_eq "exit 0" "$rc" 0
assert_rc0 "no autostart entry" test ! -e "$AUTOSTART"
assert_not_contains "no autostart message" "Autostart entry created" "$out"
assert_count "shortcuts still registered" 12 "$BIN/termdrop" "$SETLOG"

echo "-- --systemd"
fresh
out=$("$ROOT/install.sh" --systemd 2>&1); rc=$?
assert_eq "exit 0" "$rc" 0
assert_rc0 "service file installed" test -f "$SERVICE"
assert_grep "daemon-reload run" "user daemon-reload" "$SYSLOG"
assert_grep "service enabled" "user enable termdrop.service" "$SYSLOG"
assert_contains "enabled message" "systemd user service installed and enabled" "$out"
assert_rc0 "no XFCE autostart (exactly one method)" test ! -e "$AUTOSTART"
assert_count "shortcuts still registered" 12 "$BIN/termdrop" "$SETLOG"
assert_rc0 "completion installed" test -f "$COMPLETION"

echo "-- --systemd without a user session"
fresh
out=$(STUB_SYSTEMCTL_FAIL=1 "$ROOT/install.sh" --systemd 2>&1); rc=$?
assert_eq "install still succeeds" "$rc" 0
assert_contains "warning printed" "could not enable termdrop.service" "$out"
assert_contains "recovery hint" "systemctl --user enable termdrop" "$out"
assert_rc0 "service file still copied" test -f "$SERVICE"
assert_rc0 "completion still installed" test -f "$COMPLETION"
assert_count "shortcuts still registered" 12 "$BIN/termdrop" "$SETLOG"
assert_rc0 "no XFCE autostart" test ! -e "$AUTOSTART"

echo "-- --systemd --no-systemd"
fresh
out=$("$ROOT/install.sh" --systemd --no-systemd 2>&1); rc=$?
assert_eq "exit 0" "$rc" 0
assert_rc0 "XFCE autostart created" test -f "$AUTOSTART"
assert_rc0 "no service file" test ! -e "$SERVICE"

echo "-- --tmux"
fresh
out=$("$ROOT/install.sh" --tmux 2>&1); rc=$?
assert_eq "exit 0" "$rc" 0
assert_grep "tmux marker opened" "# >>> termdrop >>>" "$TMUXCONF"
assert_grep "tmux marker closed" "# <<< termdrop <<<" "$TMUXCONF"
assert_count "block appended once" 1 "# >>> termdrop >>>" "$TMUXCONF"
assert_contains "custom-command hint" "tmux new-session -A -s termdrop" "$out"
: > "$SETLOG"
out=$("$ROOT/install.sh" --tmux 2>&1); rc=$?
assert_eq "second --tmux exit 0" "$rc" 0
assert_contains "not appended twice" "tmux config already installed" "$out"
assert_count "block still present once" 1 "# >>> termdrop >>>" "$TMUXCONF"

# --- migration from the old term-guake name --------------------------
echo "-- migration from term-guake"
fresh
mkdir -p "$OLD_CONF"; echo "OLD=1" > "$OLD_CONF/state"
mkdir -p "$HOME/.config/autostart"; echo old > "$OLD_AUTOSTART"
mkdir -p "$BIN"; echo old > "$BIN/term-guake"
printf '# >>> term-guake >>>\nkeep-me\n# <<< term-guake <<<\n' > "$TMUXCONF"
out=$("$ROOT/install.sh" 2>&1); rc=$?
assert_eq "exit 0" "$rc" 0
assert_contains "config migrated message" "Migrated config from ~/.config/term-guake" "$out"
assert_rc0 "old config moved" test -f "$CONF/state"
assert_rc0 "old config dir gone" test ! -e "$OLD_CONF"
assert_rc0 "old autostart removed" test ! -e "$OLD_AUTOSTART"
assert_rc0 "old binary removed" test ! -e "$BIN/term-guake"
assert_grep "tmux markers renamed" "# >>> termdrop >>>" "$TMUXCONF"
assert_not_grep "old tmux markers gone" "term-guake" "$TMUXCONF"
assert_grep "tmux content preserved" "keep-me" "$TMUXCONF"

# --- wayland warning -------------------------------------------------
echo "-- wayland session"
fresh
out=$(XDG_SESSION_TYPE=wayland "$ROOT/install.sh" 2>&1); rc=$?
assert_eq "install still succeeds" "$rc" 0
assert_contains "warning printed" "Wayland session detected" "$out"
assert_rc0 "binary installed anyway" test -x "$BIN/termdrop"

# --- full uninstall --------------------------------------------------
echo "-- uninstall"
out=$("$ROOT/install.sh" --tmux 2>&1); rc=$?
assert_eq "setup install exit 0" "$rc" 0
assert_count "tmux block added" 1 "# >>> termdrop >>>" "$TMUXCONF"
: > "$REMOVED"; : > "$SYSLOG"
out=$("$ROOT/uninstall.sh" 2>&1); rc=$?
assert_eq "uninstall exit 0" "$rc" 0
assert_contains "removed message" "Removed." "$out"
assert_contains "packages kept" "left in place" "$out"
assert_rc0 "binary removed" test ! -e "$BIN/termdrop"
assert_rc0 "autostart removed" test ! -e "$AUTOSTART"
assert_rc0 "service file removed" test ! -e "$SERVICE"
assert_rc0 "completion removed" test ! -e "$COMPLETION"
assert_rc0 "man page removed" test ! -e "$MANPAGE"
assert_rc0 "config dir removed" test ! -e "$CONF"
assert_grep "remove-keys ran (scan)" "custom/F12" "$REMOVED"
assert_grep "systemctl disable called" "user disable termdrop.service" "$SYSLOG"
assert_grep "systemctl stop called" "user stop termdrop.service" "$SYSLOG"
assert_not_grep "tmux block removed" "# >>> termdrop >>>" "$TMUXCONF"
assert_rc0 "tmux.conf itself kept" test -f "$TMUXCONF"
assert_rc0 "package manager never touched" test ! -e "$SUDOLOG"

echo "-- uninstall --keep-config"
fresh
"$ROOT/install.sh" --no-keys --no-autostart >/dev/null 2>&1
mkdir -p "$CONF"; printf 'STEP=10\n' > "$CONF/config"
out=$("$ROOT/uninstall.sh" --keep-config 2>&1); rc=$?
assert_eq "exit 0" "$rc" 0
assert_rc0 "binary removed" test ! -e "$BIN/termdrop"
assert_rc0 "config preserved" test -f "$CONF/config"
assert_rc0 "lock removed" test ! -e "$CONF/lock"
assert_contains "kept config message" "Kept config in $CONF" "$out"

echo "-- uninstall with nothing installed"
out=$("$ROOT/uninstall.sh" 2>&1); rc=$?
assert_eq "exit 0" "$rc" 0
assert_contains "still reports Removed." "Removed." "$out"

echo
echo "== $pass passed, $fail failed =="
[ "$fail" -eq 0 ]
