# Contributing to termdrop

Thank you for your interest in contributing!

## How to contribute

1. Fork the repository
2. Create a feature branch (`git checkout -b my-feature`)
3. Make your changes
4. Run `make test` to verify syntax
5. Commit your changes (`git commit -m 'Add some feature'`)
6. Push to the branch (`git push origin my-feature`)
7. Open a pull request

## Code style

- Use `set -euo pipefail` in all shell scripts
- Use `local` for function variables
- Comment complex logic
- Keep functions small and focused
- Use `safe_source()` instead of `.` or `source` for config/state files

## Testing

Run `make test` before submitting. This checks:
- Shell syntax of all scripts
- shellcheck (style level) on all scripts and test stubs
- The headless test suite (`tests/run.sh`): real commands run against
  stubbed `xdotool`/`xprop`/`xwininfo`/`xrandr`/`xfconf-query`/`ffmpeg`
  tools, so no X session or XFCE desktop is needed

## Reporting bugs

Include output of:
- `termdrop doctor`
- `termdrop status`
- `./diagnose.sh > report.txt 2>&1`
