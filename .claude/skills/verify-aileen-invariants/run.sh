#!/bin/bash
set -euo pipefail

here=$(cd "$(dirname "$0")" && pwd)
repo=$(cd "$here/../../.." && pwd)
godot=${GODOT:-/Applications/Godot.app/Contents/MacOS/Godot}
only=${1:-all}
case "$only" in all|fight|build) ;; *) echo "usage: $0 [fight|build]" >&2; exit 2 ;; esac
for name in $(env | sed -n 's/^\(KELTA_[A-Z0-9_]*\)=.*/\1/p'); do unset "$name"; done

mkdir -p "$repo/.godot"
work=$(mktemp -d "$repo/.godot/verify.XXXXXX")
trap 'rm -rf "$work"; rmdir "$repo/.godot" 2>/dev/null || true' EXIT
mkdir -p "$work/home" "$work/game/assets"
cd "$work/game"
cp -R "$repo/src" "$repo/project.godot" "$repo/default_bus_layout.tres" "$repo"/icon.svg* .
cp "$repo"/assets/aileen.png* assets/
cp -R "$here/checks" verify
sed -i.bak -e '/^gdscript\/warnings/d' -e '/^\[editor_plugins\]/,/^\[input\]/{/^enabled/d;}' project.godot
export HOME=$work/home

guarded() { perl -e 'alarm shift; exec @ARGV or die "cannot run $ARGV[0]: $!\n"' "$@"; }

guarded 60 "$godot" --headless --import >"$work/import.txt" 2>&1 || true
if [ ! -f .godot/global_script_class_cache.cfg ]; then
    tail -20 "$work/import.txt"
    echo "The import failed: GODOT=$godot" >&2
    exit 2
fi

failed=0
check() {
    local name=$1 fps=$2 out="$work/$1-$2.txt"
    guarded 60 "$godot" --headless --fixed-fps "$fps" -s "res://verify/$name.gd" -- "fps=$fps" "seeds=${SEEDS:-40}" >"$out" 2>&1 </dev/null || true
    grep -E '^(ok|FAIL|KNOWN)' "$out" || true
    if ! grep -q '^DONE 0 broken' "$out" || grep -qE 'SCRIPT ERROR|Parse Error' "$out"; then
        failed=1
        echo "FAIL $name at $fps fps did not finish cleanly:"
        grep -vE '^(ok|FAIL|KNOWN|Godot Engine|$)' "$out" | sed -n 1,30p
    fi
}

if [ "$only" != build ]; then
    for fps in 20 30 60 144; do check fight "$fps"; done
fi
if [ "$only" != fight ]; then check build 60; fi

if [ "$failed" = 0 ]; then
    echo "All checks are where they were: the promises hold, except the known findings in SKILL.md."
else
    echo 'A check changed. Read "Reading a result" in SKILL.md.' >&2
fi
exit "$failed"
