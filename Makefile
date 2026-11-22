AUTOSTART = $(HOME)/.config/autostart
CONFIG = $(HOME)/.config/termdrop

.PHONY: all install uninstall diagnose clean test

all: install

install:
	./install.sh

uninstall:
	./uninstall.sh

diagnose:
	./diagnose.sh

clean:
	rm -f $(CONFIG)/lock $(CONFIG)/log $(CONFIG)/log.1

test:
	@echo "Running syntax checks..."
	@bash -n termdrop && echo "termdrop syntax OK"
	@bash -n install.sh && echo "install.sh syntax OK"
	@bash -n uninstall.sh && echo "uninstall.sh syntax OK"
	@bash -n diagnose.sh && echo "diagnose.sh syntax OK"
	@bash -n tests/run.sh && echo "tests/run.sh syntax OK"
	@bash -n tests/run-install.sh && echo "tests/run-install.sh syntax OK"
	@if command -v shellcheck >/dev/null 2>&1; then \
		shellcheck -S style termdrop install.sh uninstall.sh diagnose.sh \
			tests/run.sh tests/run-install.sh tests/stubs/* && echo "shellcheck OK"; \
	else \
		echo "shellcheck not installed - skipped (sudo apt install shellcheck)"; \
	fi
	@./tests/run.sh
	@./tests/run-install.sh
	@tmp=$$(mktemp -d); XDG_CONFIG_HOME=$$tmp ./termdrop version; rc=$$?; rm -rf "$$tmp"; exit $$rc
	@echo "All tests passed"
