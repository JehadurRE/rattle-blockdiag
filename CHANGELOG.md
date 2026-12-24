# Changelog

## 0.1.0 — unreleased

First build, awaiting JR verification before tag/release.

- blockdiag `.diag` to SVG in 100% Rattle: single static-pie binary,
  zero runtime dependencies (no Python/Pillow/fonts/Graphviz).
- Syntax: chains and comma sets, all arrow styles, node/edge/group/
  diagram attributes, nested groups, classes, comments, quoted ids,
  `\n` labels, `href` links, plugin lines warn-and-ignore.
- 14 shapes; unknown shapes warn and draw a box.
- Deterministic rank/grid layout, portrait orientation, group titles
  clear of the border, orthogonal routing with folded/parallel/self
  loops, opaque edge-label pills, no cropped canvas.
- Themes: light, `--theme dark`, `--theme <file>`, `--background`.
  Labels on explicit fills pick a WCAG-readable text colour by fill
  luminance, so light fills stay readable under `--theme dark`.
- `--check` JSON report (nodes, edges, groups, overlaps, clipped
  labels) for CI.
- 45 golden example fixtures, 160-input fuzz test, benchmarks,
  install.sh with checksum verification, CI with `--proved` build.
