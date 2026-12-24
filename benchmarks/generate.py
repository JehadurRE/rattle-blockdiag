#!/usr/bin/env python3
"""Generate small/medium/large blockdiag benchmark inputs."""
import pathlib

here = pathlib.Path(__file__).parent


def gen(layers, per):
    lines = ["blockdiag {"]
    for layer in range(layers):
        for k in range(per):
            lines.append(f'  L{layer}N{k} [label = "Service {layer}-{k}"];')
    for layer in range(layers - 1):
        for k in range(per):
            lines.append(f"  L{layer}N{k} -> L{layer+1}N{k};")
            lines.append(f"  L{layer}N{k} -> L{layer+1}N{(k+1) % per} [style = dotted];")
    lines.append("}")
    return "\n".join(lines) + "\n"


(here / "small.diag").write_text(gen(2, 3))    # 6 nodes
(here / "medium.diag").write_text(gen(4, 5))   # 20 nodes
(here / "large.diag").write_text(gen(6, 10))   # 60 nodes
print("wrote small/medium/large .diag")
