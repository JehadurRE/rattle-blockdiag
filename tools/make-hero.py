#!/usr/bin/env python3
"""Compose docs/hero.svg: blockdiag source on the left, rendered diagram on the right.

The right panel is the real output of examples/groups.svg, embedded as-is.
"""
import html
import pathlib
import re

root = pathlib.Path(__file__).parent.parent
schema = (root / "examples/groups.diag").read_text().splitlines()
# a compact excerpt that fits the panel
excerpt = schema[:18]
erd = (root / "examples/groups.svg").read_text()
m = re.search(r'width="([\d.]+)" height="([\d.]+)"', erd)
ew, eh = float(m.group(1)), float(m.group(2))
inner = erd[erd.index(">") + 1 : erd.rindex("</svg>")]

pad, title_h = 22, 34
# Size the code panel to the longest line so nothing clips: monospace
# advance is ~0.602em; budget 7px/char at 11.5px font, plus padding.
font_size = 11.5
code_w = max(len(line) for line in excerpt) * 7 + 28
erd_w = 660
scale = erd_w / ew
erd_h = eh * scale
W = pad * 2 + code_w + 18 + erd_w
H = pad * 2 + title_h + max(erd_h, len(excerpt) * 17 + 16)

out = [
    f'<svg xmlns="http://www.w3.org/2000/svg" width="{W:.0f}" height="{H:.0f}" '
    f'viewBox="0 0 {W:.0f} {H:.0f}" font-family="\'Segoe UI\',\'Noto Sans\',sans-serif">',
    f'<rect width="{W:.0f}" height="{H:.0f}" fill="#f4f6f9"/>',
    f'<text x="{pad}" y="{pad + 16}" font-size="16" font-weight="bold" fill="#1c2733">'
    "rattle-blockdiag — blockdiag in, SVG out, zero dependencies</text>",
    f'<rect x="{pad}" y="{pad + title_h}" width="{code_w}" '
    f'height="{len(excerpt) * 17 + 16}" rx="8" fill="#141a22"/>',
]
y = pad + title_h + 24
for line in excerpt:
    out.append(
        f'<text xml:space="preserve" x="{pad + 14}" y="{y}" font-size="{font_size}" '
        f'font-family="ui-monospace,Menlo,Consolas,monospace" fill="#d7e3f2">'
        f"{html.escape(line)}</text>"
    )
    y += 17
x = pad + code_w + 18
out.append(
    f'<g transform="translate({x},{pad + title_h}) scale({scale:.4f})">{inner}</g>'
)
out.append("</svg>")
(root / "docs").mkdir(exist_ok=True)
(root / "docs/hero.svg").write_text("\n".join(out) + "\n")
print("docs/hero.svg", f"{W:.0f}x{H:.0f}")
