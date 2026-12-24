#!/bin/bash
# Tests the runner with stand-ins for ps, osascript and After Effects. Needs Node.js.
set -euo pipefail
here="$(cd "$(dirname "$0")" && pwd)"
run="$here/../skills/after-effects-scripting/scripts/run_ae.sh"
d="$(mktemp -d)"; trap 'rm -rf "$d"' EXIT
mkdir "$d/bin" "$d/tmp"; export TMPDIR="$d/tmp"
cat > "$d/bin/ps" <<'EOF'
#!/bin/bash
[ -n "${NO_AE:-}" ] || echo "/Applications/Adobe After Effects 2025/Adobe After Effects 2025.app/Contents/MacOS/After Effects"
EOF
cat > "$d/bin/osascript" <<'EOF'
#!/usr/bin/env node
const fs = require("fs"), src = fs.readFileSync(0, "utf8");
const m = src.match(/tell application "(.*?)" to DoScriptFile "(.*)"/);
if (m[1] !== "Adobe After Effects 2025") process.exit(9);
global.File = function (p) { this.p = p; this.open = () => {}; this.write = s => fs.writeFileSync(p, s); this.close = () => {}; };
global.$ = { evalFile: f => (0, eval)(fs.readFileSync(f.p, "utf8")) };
(0, eval)(fs.readFileSync(JSON.parse('"' + m[2] + '"'), "utf8"));
EOF
chmod +x "$d/bin/"*; export PATH="$d/bin:$PATH"
printf '"layers: " + (1 + 2)' > "$d/it's a \"test\".jsx"
[ "$("$run" "$d/it's a \"test\".jsx")" = "layers: 3" ] || { echo "FAIL result"; exit 1; }
echo 'throw new Error("boom")' > "$d/bad.jsx"
if out="$("$run" "$d/bad.jsx")"; then echo "FAIL error status"; exit 1; fi
case "$out" in *boom*) ;; *) echo "FAIL error text"; exit 1;; esac
if NO_AE=1 "$run" "$d/bad.jsx" 2>/dev/null; then echo "FAIL closed app"; exit 1; fi
mkdir "$d/tmp/run_ae.lock"
if "$run" "$d/bad.jsx" 2>/dev/null; then echo "FAIL lock"; exit 1; fi
rmdir "$d/tmp/run_ae.lock"
[ -z "$(ls "$d/tmp")" ] || { echo "FAIL left files behind"; exit 1; }
echo "ok: result, error, closed app, lock and clean-up"
