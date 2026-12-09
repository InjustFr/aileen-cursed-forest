GODOT ?= /Applications/Godot.app/Contents/MacOS/Godot
# Keep in step with .github/workflows/ci.yml
GODOT_VERSION ?= 4.7.2
TEMPLATES_DIR ?= $(HOME)/Library/Application Support/Godot/export_templates/$(GODOT_VERSION).stable

.PHONY: run editor check test qa templates export

run:
	$(GODOT) --path .

editor:
	$(GODOT) --path . -e

# Imports, parses every script and runs the main scene ~2 s headless. Fails on any engine error.
# The .NET lines come from the mono editor build without dotnet installed: harmless for GDScript.
check:
	@out=$$($(GODOT) --headless --path . --quit-after 120 2>&1 | grep -E 'ERROR|SCRIPT ERROR|Parse Error|WARNING' | grep -v -E '\.NET|dotnet'); \
	if [ -n "$$out" ]; then echo "$$out"; exit 1; else echo "check: ok"; fi

# GUT unit tests (test/test_*.gd, config in .gutconfig.json). Imports first so class_names exist on a fresh clone.
test:
	@$(GODOT) --headless --import >/dev/null 2>&1
	$(GODOT) --headless -s addons/gut/gut_cmdln.gd

qa: check test

# Installs the standard (non-mono) export templates once per machine, SHA-512 checked like the editor in CI.
templates:
	@set -e; base="https://github.com/godotengine/godot/releases/download/$(GODOT_VERSION)-stable"; \
	tpz="Godot_v$(GODOT_VERSION)-stable_export_templates.tpz"; mkdir -p build/templates; cd build/templates; \
	curl -fsSLO "$$base/$$tpz"; \
	curl -fsSL "$$base/SHA512-SUMS.txt" | grep " $$tpz\$$" | shasum -a 512 -c -; \
	unzip -q -o "$$tpz"; mkdir -p "$(TEMPLATES_DIR)"; mv -f templates/* "$(TEMPLATES_DIR)/"; rm -rf templates "$$tpz"; \
	echo "templates: installed in $(TEMPLATES_DIR)"

# Release builds of both presets into build/ (gitignored: they embed the Pixel Crawler packs, never commit or publish them). Needs `make templates`.
export:
	@$(GODOT) --headless --import >/dev/null 2>&1
	mkdir -p build/windows build/macos
	$(GODOT) --headless --path . --export-release "Windows Desktop" build/windows/Aileen.exe
	$(GODOT) --headless --path . --export-release "macOS" build/macos/Aileen.app
