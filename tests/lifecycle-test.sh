#!/usr/bin/env bash
set -euo pipefail

root=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
shell_root=${OMARCHY_PATH:-/usr/share/omarchy}/shell
test_root=$(mktemp -d /tmp/opencode/calculator-test.XXXXXX)
trap 'rm -rf -- "$test_root"' EXIT

# Resolve qs.Commons and qs.Ui against the installed shell without running it.
for directory in "$shell_root"/*/; do
  ln -s "$directory" "$test_root/$(basename "$directory")"
done
ln -s "$root" "$test_root/Plugin"
cp "$root/tests/lifecycle.qml" "$test_root/shell.qml"
QT_QPA_PLATFORM=offscreen timeout 20s quickshell -p "$test_root" >"$test_root/output" 2>&1
cat "$test_root/output"
grep -q "Calculator lifecycle tests passed" "$test_root/output"
