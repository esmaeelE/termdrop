# Contributing to term-guake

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
- Basic functionality

## Reporting bugs

Include output of:
- `term-guake doctor`
- `term-guake status`
- `./diagnose.sh > report.txt 2>&1`
