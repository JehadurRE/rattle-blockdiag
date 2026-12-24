# Benchmarks

Methodology: `generate.py` writes small (6 nodes), medium (20) and
large (60 nodes, 100 edges) blockdiag inputs. `run.py` times repeated
stdin runs (51, or 31 for large) and reports the median wall time
(process start + parse + layout + routing + write) and the SVG size.
Upstream blockdiag was not installed on the build machine, so that
column is "not measured" — never estimated.

Measured 25 Dec 2026 on the build machine, `--proved --release`
binary (667,144 bytes, static-pie):

| Input | rattle-blockdiag median | SVG size | blockdiag |
|---|---|---|---|
| small (6 nodes) | 1.23 ms | 2,952 B | not measured |
| medium (20 nodes) | 1.57 ms | 11,600 B | not measured |
| large (60 nodes) | 2.57 ms | 36,738 B | not measured |
