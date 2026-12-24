#!/bin/bash
# Run an ExtendScript file in the After Effects that is already open and print its result.
# Usage: run_ae.sh script.jsx [timeout_seconds]
set -euo pipefail
[ -f "${1:-}" ] || { echo "usage: run_ae.sh script.jsx [timeout_seconds]" >&2; exit 2; }
script="$(cd "$(dirname "$1")" && pwd)/$(basename "$1")"
timeout="${2:-300}"
case "$timeout" in *[!0-9]*|"") echo "timeout must be a whole number of seconds" >&2; exit 2;; esac

app="$(ps -axo comm= | sed -n 's|^.*/\(Adobe After Effects[^/]*\)\.app/Contents/MacOS/.*$|\1|p' | head -1)"
[ -n "$app" ] || { echo "After Effects is not open" >&2; exit 3; }

lock="${TMPDIR:-/tmp}/run_ae.lock"
if ! mkdir "$lock" 2>/dev/null; then
  echo "another script is running. If not, remove $lock" >&2
  exit 4
fi
work="$(mktemp -d "${TMPDIR:-/tmp}/run_ae.XXXXXX")"
trap 'rm -rf "$work"; rmdir "$lock"' EXIT

# Pass paths as escaped text, so spaces and quotes in file names are safe.
js() { printf '%s' "$1" | sed 's/\\/\\\\/g; s/"/\\"/g'; }
cat > "$work/wrapper.jsx" <<JSX
(function () {
    var r, ok = "ok";
    try { r = \$.evalFile(new File("$(js "$script")")); }
    catch (e) { ok = "error"; r = e.toString() + " (line " + e.line + ")"; }
    var f = new File("$(js "$work/result.txt")");
    f.encoding = "UTF-8"; f.lineFeed = "Unix";
    f.open("w"); f.write(ok + "\n" + String(r)); f.close();
})();
JSX

osascript >/dev/null <<OSA
with timeout of $timeout seconds
  tell application "$(js "$app")" to DoScriptFile "$(js "$work/wrapper.jsx")"
end timeout
OSA

[ -f "$work/result.txt" ] || { echo "no result: a dialog may be open, or scripts may not be allowed to write files" >&2; exit 5; }
tail -n +2 "$work/result.txt"; echo
[ "$(head -1 "$work/result.txt")" = ok ]
