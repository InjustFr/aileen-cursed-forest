GODOT ?= /Applications/Godot.app/Contents/MacOS/Godot

.PHONY: run editor check

run:
	$(GODOT) --path .

editor:
	$(GODOT) --path . -e

# Imports, parses every script and runs the main scene ~2 s headless. Fails on any engine error.
# The .NET lines come from the mono editor build without dotnet installed: harmless for GDScript.
check:
	@out=$$($(GODOT) --headless --path . --quit-after 120 2>&1 | grep -E 'ERROR|SCRIPT ERROR|Parse Error|WARNING' | grep -v -E '\.NET|dotnet'); \
	if [ -n "$$out" ]; then echo "$$out"; exit 1; else echo "check: ok"; fi
