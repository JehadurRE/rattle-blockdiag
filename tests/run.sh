#!/bin/sh
# Build rattle-blockdiag, diff every example fixture against its golden
# SVG, and run CLI / theme / error / fuzz regression checks.
set -eu
cd "$(dirname "$0")/.."

if [ -n "${RATTLE_RUN:-}" ]; then
    :
elif command -v rattle-run >/dev/null 2>&1; then
    RATTLE_RUN="$(command -v rattle-run)"
elif [ -x /workspace/rattle-toolchain/rattle-x86_64-linux/bin/rattle-run ]; then
    RATTLE_RUN=/workspace/rattle-toolchain/rattle-x86_64-linux/bin/rattle-run
elif [ -x "$HOME/workspace/rattle-toolchain/rattle-x86_64-linux/bin/rattle-run" ]; then
    RATTLE_RUN="$HOME/workspace/rattle-toolchain/rattle-x86_64-linux/bin/rattle-run"
elif [ -x "$HOME/.rattle/bin/rattle-run" ]; then
    RATTLE_RUN="$HOME/.rattle/bin/rattle-run"
else
    echo "error: rattle-run not found; set RATTLE_RUN to its path" >&2
    exit 1
fi

mkdir -p build
"$RATTLE_RUN" --build-only -o build/rattle-blockdiag src/main.rt
BIN=./build/rattle-blockdiag
fail=0
count=0
ok() { count=$((count+1)); echo "ok   $1"; }
bad() { count=$((count+1)); echo "FAIL $1"; fail=1; }

for src in examples/*.diag; do
    golden="${src%.diag}.svg"
    out="$(mktemp /tmp/rb-golden-XXXXXX.svg)"
    if "$BIN" "$src" -o "$out" 2>/dev/null && diff -q "$golden" "$out" >/dev/null; then
        ok "$src"
    else
        bad "$src (diff against $golden)"
        diff -u "$golden" "$out" | head -30 || true
    fi
    rm -f "$out"
done

# CLI smoke
printf 'blockdiag { A -> B; }\n' | "$BIN" - | grep -q '<svg' && ok "stdin '-'" || bad "stdin '-'"
printf 'blockdiag { A -> B; }\n' | "$BIN" | grep -q '<svg' && ok "stdin default" || bad "stdin default"
printf 'A -> B;\n' | "$BIN" - | grep -q '<svg' && ok "bare statements (no wrapper)" || bad "bare statements"
"$BIN" --help | grep -q 'USAGE' && ok "--help" || bad "--help"
"$BIN" --version | grep -q '0.1.0' && ok "--version" || bad "--version"
"$BIN" --check examples/groups.diag | grep -q '"nodes":5,"edges":4,"groups":2' && ok "--check JSON" || bad "--check JSON"
"$BIN" --check examples/large-45.diag | grep -q '"nodes":45' && ok "--check large-45 nodes" || bad "--check large-45"
"$BIN" --check examples/large-45.diag | grep -q '"overlaps":0,"clipped_labels":0' \
    && ok "--check large: no overlaps/clipped" || bad "--check large quality"
quality_ok=1
for f in examples/*.diag; do
    "$BIN" --check "$f" 2>/dev/null | grep -q '"overlaps":0,"clipped_labels":0' \
        || quality_ok=0
done
[ "$quality_ok" = 1 ] && ok "--check quality all examples" || bad "--check quality all examples"

# themes and background
"$BIN" examples/pipeline.diag --theme dark | grep -q '#141a22' && ok "--theme dark" || bad "--theme dark"
"$BIN" examples/pipeline.diag --dark | grep -q '#141a22' && ok "--dark" || bad "--dark"
printf 'background = #101820\nnode = #1d2632\ntext = #e6edf5\n' > /tmp/rb-theme.txt
"$BIN" examples/pipeline.diag --theme /tmp/rb-theme.txt | grep -q '#101820' \
    && ok "--theme file" || bad "--theme file"
"$BIN" examples/hello.diag --background '#fffbeb' | grep -q '#fffbeb' \
    && ok "--background" || bad "--background"
if "$BIN" examples/hello.diag --background 'not a color!' 2>/tmp/rb-err.txt; then
    bad "--background garbage accepted"
else
    ok "--background garbage rejected"
fi

# dark-theme label contrast: explicit light fills keep their colour, so
# labels on them must switch to dark text (hex and named colours, nodes
# and group titles); dark fills keep light text.
contrast_svg="$(printf '%s\n' 'blockdiag {' \
    '  group { label = "Light group"; color = "#eff6ff"; A [label = "HexLight", color = "#dbeafe"]; }' \
    '  B [label = "NamedLight", color = lightgreen];' \
    '  C [label = "DarkFill", color = "#1e3a5f"];' \
    '  A -> B -> C; }' | "$BIN" - --theme dark)"
contrast_ok=1
for label in HexLight NamedLight "Light group"; do
    printf '%s' "$contrast_svg" | grep -q "fill=\"#111827\"[^>]*>$label<" || contrast_ok=0
done
printf '%s' "$contrast_svg" | grep -q 'fill="#e6edf5"[^>]*>DarkFill<' || contrast_ok=0
# the README dark example must not wash out its light-filled nodes
pipeline_dark="$("$BIN" examples/pipeline.diag --theme dark)"
for label in "Write code" "Run tests" "Build binary" "Ship release"; do
    printf '%s' "$pipeline_dark" | grep -q "fill=\"#111827\"[^>]*>$label<" || contrast_ok=0
done
[ "$contrast_ok" = 1 ] && ok "--theme dark label contrast on light fills" \
    || bad "--theme dark label contrast on light fills"

# determinism
"$BIN" examples/nested-groups.diag -o /tmp/rb-a.svg
"$BIN" examples/nested-groups.diag -o /tmp/rb-b.svg
cmp -s /tmp/rb-a.svg /tmp/rb-b.svg && ok "deterministic output" || bad "deterministic output"

# content assertions
grep -q 'href="https://example.com/docs"' examples/href-links.svg && ok "href link" || bad "href link"
grep -q '>Frontend<' examples/groups.svg && ok "group title" || bad "group title"
printf 'blockdiag { A [shape = hexagon]; A -> B; }\n' | "$BIN" - 2>/tmp/rb-err.txt | grep -q '<svg' \
    && grep -q 'unknown shape' /tmp/rb-err.txt && ok "unknown shape warns + box" || bad "unknown shape"
printf 'blockdiag { plugin attributes; A -> B; }\n' | "$BIN" - 2>/tmp/rb-err.txt | grep -q '<svg' \
    && grep -q 'plugin' /tmp/rb-err.txt && ok "plugin warns + ignored" || bad "plugin warn"
printf 'blockdiag { A -> B [label = "x"]; }\n' | "$BIN" - | grep -q '>x<' \
    && ok "edge label pill" || bad "edge label pill"

# errors: line:col, non-zero, no partial SVG, never a panic
if printf 'blockdiag { A -> }\n' | "$BIN" - >/tmp/rb-out.txt 2>/tmp/rb-err.txt; then
    bad "dangling arrow accepted"
elif grep -q 'error: 1:' /tmp/rb-err.txt && [ ! -s /tmp/rb-out.txt ]; then
    ok "dangling arrow line:col error"
else
    bad "dangling arrow error unclear: $(cat /tmp/rb-err.txt)"
fi
if printf '' | "$BIN" - 2>/tmp/rb-err.txt; then bad "empty input accepted"; else ok "empty input rejected"; fi
if printf 'blockdiag { A [label = "unterminated]; }\n' | "$BIN" - 2>/tmp/rb-err.txt; then
    bad "unterminated string accepted"
else
    ok "unterminated string rejected"
fi
if "$BIN" examples/hello.diag -o /tmp/rb.png 2>/tmp/rb-err.txt; then
    bad "PNG accepted in v0.1.0"
elif grep -q 'not in v0.1.0' /tmp/rb-err.txt; then
    ok "PNG clearly deferred"
else
    bad "PNG error unclear"
fi
if "$BIN" --bogus 2>/tmp/rb-err.txt; then bad "unknown option accepted"; else ok "unknown option rejected"; fi
if "$BIN" /nonexistent.diag 2>/tmp/rb-err.txt; then bad "missing file accepted"; else ok "missing file rejected"; fi

# fuzz: 160 malformed inputs, never a panic
python3 - <<'PYEOF'
import random, subprocess, sys
random.seed(20261224)
bin_ = "./build/rattle-blockdiag"
seeds = [
    b'blockdiag { A [label = "Start", shape = diamond] -> B; B -> C [label = "yes", folded]; }',
    b'blockdiag { orientation = portrait; group { label = "G"; A, B -> C; } class hot [color = red]; }',
    b'blockdiag { "Web Server" <-> DB [dir = both, hstyle = dot]; X ..> Y; }',
]
for trial in range(160):
    kind = trial % 4
    if kind == 0:
        data = bytes(random.randint(0, 255) for _ in range(random.randint(0, 3000)))
    else:
        data = bytearray(seeds[kind - 1])
        for _ in range(random.randint(1, 12)):
            if data:
                data[random.randrange(len(data))] = random.randint(0, 255)
        if random.random() < 0.5 and data:
            data = data[: random.randrange(len(data))]
    p = subprocess.run([bin_, "-"], input=bytes(data), capture_output=True, timeout=20)
    if p.returncode not in (0, 1, 2) or b"panic" in p.stderr.lower():
        print(f"FAIL fuzz trial {trial}: exit {p.returncode} {p.stderr[:200]!r}")
        sys.exit(1)
print("ok   fuzz 160 malformed inputs, no panics")
PYEOF
count=$((count+1))

echo "----"
if [ "$fail" = 0 ]; then
    echo "all $count tests passed"
else
    echo "FAILURES present ($count checks)"
    exit 1
fi
