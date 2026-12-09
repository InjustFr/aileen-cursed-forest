GODOT ?= /Applications/Godot.app/Contents/MacOS/Godot
# Keep in step with .github/workflows/ci.yml
GODOT_VERSION ?= 4.7.2
TEMPLATES_DIR ?= $(HOME)/Library/Application Support/Godot/export_templates/$(GODOT_VERSION).stable

# Each Godot step is killed after its timeout so a hang fails the gate instead of stalling it.
IMPORT_TIMEOUT ?= 120
CHECK_TIMEOUT ?= 60
TEST_TIMEOUT ?= 120
# The shared Pixel Crawler packs; a link inside them pointing at itself or an ancestor hangs the import.
PACKS ?= assets/Pixel_Crawler

# run <seconds> <step> <cmd...>: output goes to $$out, status to $$rc. perl alarm + exec kills the command with
# SIGALRM (status 142) and works on macOS and Linux, which have no common `timeout`.
RUN = out=$$(mktemp); trap 'rm -f $$out' EXIT; \
	run() { s=$$1; n=$$2; shift 2; perl -e 'alarm shift; exec @ARGV' $$s "$$@" >$$out 2>&1; rc=$$?; \
	if [ $$rc -eq 142 ]; then tail -n 20 $$out; echo "timeout after $${s}s: $$n"; exit 1; fi; }

.PHONY: run editor guard import check check-run test test-run qa templates export

run:
	$(GODOT) --path .

editor:
	$(GODOT) --path . -e

# Fails naming any symlink in the packs that resolves to the packs folder, one of its ancestors or its own parent.
guard:
	@[ -d "$(PACKS)" ] || exit 0; \
	root=$$(cd "$(PACKS)" && pwd -P); \
	bad=$$(find "$(PACKS)/" -type l | while IFS= read -r l; do \
		p=$$(cd "$$(dirname "$$l")" && pwd -P); t=$$(cd "$$p" && cd "$$(readlink "$$l")" 2>/dev/null && pwd -P) || continue; \
		if [ "$$t" = "$$p" ]; then echo "$$l -> $$t (its own parent)"; \
		elif r="$${root%/}/"; a="$${t%/}/"; [ "$${r#"$$a"}" != "$$r" ]; then echo "$$l -> $$t (the packs folder or an ancestor)"; fi; \
	done); \
	if [ -n "$$bad" ]; then echo "$$bad"; echo "guard: self-referencing symlink in $(PACKS), remove it (use ln -sfn)"; exit 1; fi

# Imports assets so class_names and ctex files exist (a stale or missing import breaks check and test).
import: guard
	@$(RUN); run $(IMPORT_TIMEOUT) import $(GODOT) --headless --import; \
	if [ $$rc -ne 0 ]; then cat $$out; echo "import failed (status $$rc)"; exit 1; fi

# Parses every script and runs the main scene ~2 s headless. Fails on any engine error.
# The .NET lines come from the mono editor build without dotnet installed: harmless for GDScript.
check: import check-run

check-run:
	@$(RUN); run $(CHECK_TIMEOUT) check $(GODOT) --headless --path . --quit-after 120; \
	bad=$$(grep -E 'ERROR|SCRIPT ERROR|Parse Error|WARNING' $$out | grep -v -E '\.NET|dotnet'); \
	if [ -n "$$bad" ]; then echo "$$bad"; exit 1; else echo "check: ok"; fi

# GUT unit tests (test/test_*.gd, config in .gutconfig.json).
test: import test-run

test-run:
	@$(RUN); run $(TEST_TIMEOUT) test $(GODOT) --headless -s addons/gut/gut_cmdln.gd; cat $$out; exit $$rc

# One import for both.
qa: import check-run test-run

# Installs the standard (non-mono) export templates once per machine, SHA-512 checked like the editor in CI.
templates:
	@set -e; base="https://github.com/godotengine/godot/releases/download/$(GODOT_VERSION)-stable"; \
	tpz="Godot_v$(GODOT_VERSION)-stable_export_templates.tpz"; mkdir -p build/templates; cd build/templates; \
	curl -fsSLO "$$base/$$tpz"; \
	curl -fsSL "$$base/SHA512-SUMS.txt" | grep " $$tpz\$$" | shasum -a 512 -c -; \
	unzip -q -o "$$tpz"; mkdir -p "$(TEMPLATES_DIR)"; mv -f templates/* "$(TEMPLATES_DIR)/"; rm -rf templates "$$tpz"; \
	echo "templates: installed in $(TEMPLATES_DIR)"

# Release builds of both presets into build/ (gitignored: they embed the Pixel Crawler packs, never commit or publish them). Needs `make templates`.
export: import
	mkdir -p build/windows build/macos
	$(GODOT) --headless --path . --export-release "Windows Desktop" build/windows/Aileen.exe
	$(GODOT) --headless --path . --export-release "macOS" build/macos/Aileen.app
