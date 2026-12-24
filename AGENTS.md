# AGENTS.md

rattle-blockdiag: blockdiag (.diag) block diagrams -> SVG, 100% Rattle,
zero deps, single `src/main.rt` (Rust dialect). Sister project of
rattle-mermaid, rattle-plantuml and rattle-erd. Current version 0.1.0
(not yet released/tagged — JR verifies and handles release/launch;
never tag/release without JR).

## Rules
- Renderer stays 100% Rattle in `src/main.rt`. Shell/Python only for
  tests, benchmarks and doc-image glue.
- Deterministic output: same input, byte-identical SVG. No HashMap
  iteration, timestamps or randomness in output.
- Unsupported bits warn and degrade (unknown shape -> box, plugin ->
  ignored); real parse errors are `error: line:col: ...`, non-zero
  exit, no partial output, never panic.
- Attrs after the last node of a chain belong to the edge
  (`A -> B [label = "x"]`); define shaped/labelled nodes in their own
  statement. Trailing chain attrs apply to the last segment only.
- After rendering changes, regenerate goldens deliberately:
  for f in examples/*.diag; do
    ./build/rattle-blockdiag "$f" -o "${f%.diag}.svg"; done
  then review the diff, re-render examples/pipeline-dark.svg
  (--theme dark), and re-run tools/make-hero.py.
- Never claim proved builds or benchmark numbers that were not
  measured. v0.1.0: --proved --release exit 0, 0 proof errors,
  667,144-byte static-pie binary (25 Dec 2026); 73/73 tests;
  benchmarks 1.23/1.57/2.57 ms medians (6/20/60 nodes), upstream
  blockdiag not measured.

## Build & test
- Toolchain: ghcr.io/rattle-tools/rattle:full container image (the
  community rattleup prebuilt release returns 404); locally a
  rattle-run on PATH / in ~/workspace/rattle-toolchain also works.
- Build: `rattle-run --build-only -o build/rattle-blockdiag src/main.rt`
  (`--release`, `--proved` variants). `RATTLE_RUN` env overrides in tests.
- Test: `./tests/run.sh` (45 golden fixtures + CLI/theme/fuzz checks).
- CI: .github/workflows/ci.yml runs build/tests/--check/--proved in
  the ghcr.io/rattle-tools/rattle:full image.

## Layout
- `tokenize` (comments, strings, arrows, #hex colors) -> `parse`
  (chains, comma sets, groups, classes, diagram attrs) -> `layout`
  (DFS back-edge marking, longest-path ranks, group-contiguous
  barycenter ordering, portrait transpose, group rects with reserved
  title strip) -> `route` (orthogonal elbows, parallel offsets,
  folded/through-node outside channels, self loops) -> `render`
  (shapes, themes, opaque edge-label pills last). CLI in `main`.
