# rattle-blockdiag

**blockdiag (`.diag`) block diagrams to clean SVG, in 100% [Rattle](https://github.com/rattle-tools) — one zero-dependency static binary. No Python, no Pillow, no fonts, no Graphviz.**

![rattle-blockdiag hero: blockdiag source on the left, rendered SVG on the right](docs/hero.svg)

The upstream [blockdiag](https://github.com/blockdiag/blockdiag) is still
widely embedded (Sphinx, asciidoctor-diagram, Kroki), but it has been
effectively unmaintained since 2023 and breaks on modern Pillow/Python.
rattle-blockdiag reads the same `.diag` syntax and renders it with a
single ~0.6 MB static-pie binary that starts in about a millisecond —
and fixes a few long-standing upstream requests along the way: dark
theme and configurable background, group titles that never overlap the
group border, and a canvas that never crops your diagram.

## Install

```sh
curl -fsSL https://raw.githubusercontent.com/JehadurRE/rattle-blockdiag/main/install.sh | sh
```

Downloads the Linux x86-64 binary from GitHub Releases, verifies it
against `SHA256SUMS.txt`, and installs to `~/.local/bin`
(`INSTALL_DIR` and `RATTLE_BLOCKDIAG_VERSION` pin/override supported).

### Build from source

With the `ghcr.io/rattle-tools/rattle:full` toolchain image (the same
one CI uses; the old community rattleup prebuilt is no longer
downloadable):

```sh
git clone https://github.com/JehadurRE/rattle-blockdiag
cd rattle-blockdiag
docker run --rm --user root -e HOME=/tmp -v "$PWD:/src" -w /src \
  --entrypoint sh ghcr.io/rattle-tools/rattle:full -c \
  'rattle-build --proved --release -o /src/build/rattle-blockdiag src/main.rt'
./build/rattle-blockdiag --version
```

Or run it in Docker (`FROM scratch`, just the binary):

```sh
docker build -t rattle-blockdiag .
docker run --rm -i rattle-blockdiag - < diagram.diag > diagram.svg
```

## Quick start

```blockdiag
blockdiag {
  group {
    label = "Frontend";
    color = "#eff6ff";
    Browser -> App [label = "HTTPS"];
    App [label = "Web app", shape = roundedbox];
  }
  group {
    label = "Backend";
    color = "#f0fdf4";
    API [label = "API server"];
    DB [label = "Database", shape = ellipse, color = "#fef3c7"];
    API -> DB;
  }
  App -> API [label = "JSON"];
}
```

```sh
rattle-blockdiag diagram.diag -o diagram.svg
rattle-blockdiag diagram.diag --theme dark > diagram-dark.svg
cat diagram.diag | rattle-blockdiag - > diagram.svg
rattle-blockdiag --check diagram.diag   # JSON report for CI
```

`--check` prints e.g.
`{"ok":true,"format":"blockdiag","nodes":5,"edges":4,"groups":2,"overlaps":0,"clipped_labels":0,"width":743.3,"height":266.5,"warnings":[]}`.

## Gallery

Every image below is real output of this binary from the `.diag` source
next to it in [`examples/`](examples/) (45 fixtures, all golden-tested).

| Groups | Nested groups |
|---|---|
| ![Groups](examples/groups.svg) | ![Nested groups](examples/nested-groups.svg) |

| Portrait flow | Shapes |
|---|---|
| ![Portrait flow](examples/portrait-flow.svg) | ![All shapes](examples/shapes.svg) |

| Pipeline | Pipeline, dark theme |
|---|---|
| ![Pipeline](examples/pipeline.svg) | ![Pipeline dark](examples/pipeline-dark.svg) |

## Why not just use blockdiag?

| | blockdiag (upstream) | rattle-blockdiag |
|---|---|---|
| Runtime deps | Python + Pillow + funcparserlib + webcolors + a bundled font | none — one static binary |
| Install size | Python environment + packages (tens of MB) | ~0.6 MB |
| Maintenance | last release Dec 2021, last push Aug 2023; breaks on current Pillow | active; `--proved` build, golden + fuzz tests in CI |
| Dark mode / background | requested (#166, #167), not shipped | `--theme dark`, `--theme <file>`, `--background <color>` |
| Group title vs border | overlaps (#140) | title sits in a reserved strip inside the border |
| Cropped output | reported (#163) | canvas expands to fit labels and routes |
| Output | PNG / SVG / PDF | SVG (PNG/PDF not in v0.1.0) |
| Diagram types | blockdiag + seqdiag/actdiag/nwdiag family | blockdiag only in v0.1.0 |

## Syntax supported

- `blockdiag { ... }` (bare statements without the wrapper also work)
- Node chains and comma sets: `A -> B -> C`, `Web1, Web2 -> LB`,
  arrows `->`, `<-`, `<->`, `--`, `..>` (dotted), `=>` (thick), `->-`
- Node attributes: `label` (with `\n` multi-line + wrapping), `color`,
  `textcolor`, `style` (dashed/dotted/rounded), `shape`, `numbered`,
  `width`, `height`, `fontsize`, `href` (SVG link), `class`
- Edge attributes: `label` (opaque pill, never struck through by the
  line), `color`, `textcolor`, `style`, `folded`, `dir`
  (forward/back/both/none), `hstyle` (normal/dot/curve heads),
  `fontsize`, `href`
- Shapes: `box`, `square`, `roundedbox`, `circle`, `ellipse`,
  `diamond`, `minidiamond`, `note`, `mail`, `cloud`, `beginpoint`,
  `endpoint`, `dots`, `actor` (unknown shapes warn and draw a box)
- `group { ... }` with nesting, `label`, `color`, `textcolor`,
  `shape` (roundedbox/box/line/none), `style`, `href`
- Diagram attributes: `orientation` (landscape/portrait),
  `default_shape`, `default_node_color`, `default_linecolor`,
  `default_textcolor`, `default_fontsize`, `node_width`, `node_height`,
  `span_width`, `span_height`, `default_group_color`,
  `edge_layout` (flowchart/normal), `background`
- `class name [ ... ];` definitions, applied via `class = name`
- `plugin ...;` lines parsed and ignored with a warning
- Comments: `//`, `#`, `/* ... */`; quoted and bare identifiers
- Deterministic output: same input, byte-identical SVG
- Errors are `error: line:col: ...`, non-zero exit, never a panic

### Not in v0.1.0 (honest limits)

- seqdiag / actdiag / nwdiag / rackdiag / packetdiag syntax
- PNG / PDF output (write SVG and convert if needed)
- Embedded images/icons (`icon = ...` is ignored), plugin rendering
- Fonts other than the built-in SVG font stack
- Layout is a deterministic rank/grid layout, not upstream's exact
  grid placement; very dense graphs may route less optimally than a
  full Graphviz-style engine

## Benchmarks

Median wall time over repeated stdin runs (process start + parse +
layout + routing + write), `--proved --release` binary, 667,144 bytes,
measured 25 Dec 2026 on the build machine. Upstream blockdiag was not
installed there, so that column is honestly "not measured".

| Input | rattle-blockdiag | SVG size | blockdiag |
|---|---|---|---|
| small (6 nodes) | 1.23 ms | 2,952 B | not measured |
| medium (20 nodes) | 1.57 ms | 11,600 B | not measured |
| large (60 nodes) | 2.57 ms | 36,738 B | not measured |

Reproduce with `python3 benchmarks/run.py`. Layout quality on the
45-node example (`--check`): 0 overlaps, 0 clipped labels.

## Development

```sh
./tests/run.sh   # 45 golden fixtures + CLI/theme/error/fuzz checks (73 tests)
```

The renderer is 100% Rattle in a single `src/main.rt`; shell/Python are
only test, benchmark and doc-image glue. CI builds, tests and verifies
the `--proved` build in the `ghcr.io/rattle-tools/rattle:full` image.

Sister projects: [rattle-mermaid](https://github.com/JehadurRE/rattle-mermaid),
[rattle-plantuml](https://github.com/JehadurRE/rattle-plantuml),
[rattle-erd](https://github.com/JehadurRE/rattle-erd) — same
"diagram-as-code without a heavy runtime" story.

## Credit & license

The `.diag` syntax is the [blockdiag](https://github.com/blockdiag/blockdiag)
project's; this is a clean-room renderer written from its public
documentation, not a port of its code. MIT license — see
[LICENSE](LICENSE).
