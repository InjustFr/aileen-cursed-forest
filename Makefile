GODOT ?= /Applications/Godot.app/Contents/MacOS/Godot
GODOT_VERSION ?= 4.7.2
TEMPLATES_DIR ?= $(HOME)/Library/Application Support/Godot/export_templates/$(GODOT_VERSION).stable

IMPORT_TIMEOUT ?= 120
CHECK_TIMEOUT ?= 60
TEST_TIMEOUT ?= 120
PACKS ?= assets/Pixel_Crawler

# run <seconds> <step> <cmd...>: output goes to $$out, status to $$rc. perl alarm + exec kills the command with
# SIGALRM (status 142) and works on macOS and Linux, which have no common `timeout`.
RUN = out=$$(mktemp); trap 'rm -f $$out' EXIT; \
	run() { s=$$1; n=$$2; shift 2; perl -e 'alarm shift; exec @ARGV or die qq(cannot run $$ARGV[0]: $$!\n)' $$s "$$@" >$$out 2>&1; rc=$$?; \
	if [ $$rc -eq 142 ]; then tail -n 20 $$out; echo "timeout after $${s}s: $$n"; exit 1; fi; }

.PHONY: run editor guard import check check-run test test-run qa templates export

run:
	$(GODOT) --path .

editor:
	$(GODOT) --path . -e

guard:
	@[ -d "$(PACKS)" ] || exit 0; \
	bad=$$(find "$(PACKS)/" -type l | while IFS= read -r l; do \
		p=$$(cd "$$(dirname "$$l")" && pwd -P); t=$$(cd "$$p" && cd "$$(readlink "$$l")" 2>/dev/null && pwd -P) || continue; \
		case "$$p/" in ("$${t%/}/"*) echo "$$l -> $$t";; esac; \
	done); \
	if [ -n "$$bad" ]; then echo "$$bad"; echo "guard: self-referencing symlink in $(PACKS), remove it (use ln -sfn)"; exit 1; fi

import: guard
	@$(RUN); run $(IMPORT_TIMEOUT) import $(GODOT) --headless --import; \
	if [ $$rc -ne 0 ]; then cat $$out; echo "import failed (status $$rc)"; exit 1; fi

# The .NET lines come from the mono editor build without dotnet installed: harmless for GDScript.
check: import check-run

check-run:
	@$(RUN); run $(CHECK_TIMEOUT) check $(GODOT) --headless --path . --quit-after 120; \
	if [ $$rc -ne 0 ]; then cat $$out; echo "check failed (status $$rc)"; exit 1; fi; \
	bad=$$(grep -E 'ERROR|SCRIPT ERROR|Parse Error|WARNING' $$out | grep -v -E '\.NET|dotnet'); \
	if [ -n "$$bad" ]; then echo "$$bad"; exit 1; else echo "check: ok"; fi

test: import test-run

test-run:
	@$(RUN); run $(TEST_TIMEOUT) test $(GODOT) --headless -s addons/gut/gut_cmdln.gd; cat $$out; exit $$rc

qa: import check-run test-run

templates:
	@set -e; base="https://github.com/godotengine/godot/releases/download/$(GODOT_VERSION)-stable"; \
	tpz="Godot_v$(GODOT_VERSION)-stable_export_templates.tpz"; mkdir -p build/templates; cd build/templates; \
	curl -fsSLO "$$base/$$tpz"; \
	curl -fsSL "$$base/SHA512-SUMS.txt" | grep " $$tpz\$$" | shasum -a 512 -c -; \
	unzip -q -o "$$tpz"; mkdir -p "$(TEMPLATES_DIR)"; mv -f templates/* "$(TEMPLATES_DIR)/"; rm -rf templates "$$tpz"; \
	echo "templates: installed in $(TEMPLATES_DIR)"

export: import
	mkdir -p build/windows build/macos
	$(GODOT) --headless --path . --export-release "Windows Desktop" build/windows/Aileen.exe
	$(GODOT) --headless --path . --export-release "macOS" build/macos/Aileen.app
