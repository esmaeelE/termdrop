PREFIX ?= $(HOME)
BINDIR = $(PREFIX)/.local/bin
AUTOSTART = $(HOME)/.config/autostart
CONFIG = $(HOME)/.config/term-guake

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
	@echo "Running basic tests..."
	@bash -n term-guake && echo "syntax OK"
	@bash -n install.sh && echo "install.sh syntax OK"
	@bash -n uninstall.sh && echo "uninstall.sh syntax OK"
	@bash -n diagnose.sh && echo "diagnose.sh syntax OK"
	@./term-guake version
	@echo "All tests passed"
