#!/bin/bash
# Copy the Part 1 VS Code + build configuration into the NOVA submodule.
# NOVA's own .gitignore ignores .vscode/ and Makefile.conf, so the
# submodule stays clean (git status shows nothing).
set -euo pipefail

HERE="$(cd "$(dirname "$0")" && pwd)"
NOVA="${1:-$HERE/../NOVA}"

if [ ! -f "$NOVA/Makefile" ] || [ ! -d "$NOVA/src/aarch64" ]; then
    echo "NOVA source not found at $NOVA" >&2
    echo "Run: git submodule update --init   (or pass the NOVA path as an argument)" >&2
    exit 1
fi

mkdir -p "$NOVA/.vscode"
for f in "$NOVA/Makefile.conf" "$NOVA/.vscode/tasks.json" "$NOVA/.vscode/launch.json" \
         "$NOVA/.vscode/c_cpp_properties.json" "$NOVA/.vscode/qemu-gdb.sh"; do
    [ -e "$f" ] && cp -p "$f" "$f.bak" && echo "backed up $f -> $f.bak"
done

cp "$HERE/Makefile.conf" "$NOVA/Makefile.conf"
cp "$HERE/vscode/tasks.json" "$HERE/vscode/launch.json" "$HERE/vscode/c_cpp_properties.json" "$NOVA/.vscode/"
install -m 755 "$HERE/vscode/qemu-gdb.sh" "$NOVA/.vscode/qemu-gdb.sh"

echo "Installed into $NOVA. Next: code \"$NOVA\""
