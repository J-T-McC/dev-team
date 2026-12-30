#!/usr/bin/env python3
"""Draws the agentic workflow swimlane diagram for the site and README: one feature, a lane per role, time going down.
Run: python3 examples/agentic-workflow/diagram.py [folder]   (writes four SVGs; tests/site.sh checks they are current)"""
import os, sys
from html import escape

YOU, COORD, PRODUCT, DESIGN, ENGINEER, DEV1, DEV2, REVIEW = range(8)
LANES = [("You", 112), ("Coordinator", 84), ("Product|manager", 90), ("Designer", 90), ("Principal|engineer", 90), ("Senior|developer 1", 90), ("Senior|developer 2", 90), ("Reviewer", 90)]
COORD_NOTE = ["Your own", "session.", "Routes work", "and takes", "your", "approvals."]

# Rows go down in time: (phase, [(lane, shape, label)]), "|" breaks a line. Shapes: step, decision, end (where it starts
# or stops). The phases are the full path in workflow/overview.md; who signs each decision is workflow/handoffs.md
# § Autonomy. The PRD change and the ADR are major decisions (workflow/overview.md).
STANDARD = [
    ("Request", [(YOU, "end", "“Let’s build a|notification|centre”")]),
    ("PRD", [(PRODUCT, "step", "Asks what it|should have")]),
    ("PRD", [(YOU, "step", "“Comments and|mentions,|no email”")]),
    ("PRD", [(PRODUCT, "step", "Writes|the PRD")]),
    ("PRD", [(YOU, "decision", "Approve|PRD?")]),
    ("Design", [(DESIGN, "step", "Asks: can|people mute|them?")]),
    ("Design", [(PRODUCT, "step", "Adds muting|to the PRD")]),
    ("Design", [(YOU, "decision", "Approve|change?")]),
    ("Design", [(DESIGN, "step", "Writes the|design spec|and mockups")]),
    ("Design", [(PRODUCT, "step", "Checks it|against|the PRD")]),
    ("Design", [(YOU, "decision", "Approve|design?")]),
    ("Plan", [(ENGINEER, "step", "Writes the|plan, ADR|and tasks")]),
    ("Plan", [(YOU, "decision", "Accept|ADR?")]),
    ("Build", [(DEV1, "step", "Builds|the API"), (DEV2, "step", "Builds|the screens")]),
    ("Review", [(REVIEW, "step", "Finds the|unread count|is wrong")]),
    ("Review", [(DEV1, "step", "Fixes|the count")]),
    ("Review", [(REVIEW, "step", "Reviews|the fix")]),
    ("Release", [(YOU, "step", "Try it|yourself")]),
    ("Release", [(YOU, "decision", "Approve|release?")]),
    ("Live", [(YOU, "end", "Say when it|goes live")]),
]
# At autonomous the product manager fills the gaps in the request and lists them as assumptions, the owning role makes
# each decision, and trying it comes with the finished report.
SKIPPED = ("Asks what it|should have", "“Comments and|mentions,|no email”", "Checks it|against|the PRD", "Try it|yourself")
OWNER = {"Approve|PRD?": PRODUCT, "Approve|change?": PRODUCT, "Approve|design?": PRODUCT, "Accept|ADR?": ENGINEER, "Approve|release?": COORD}
AUTONOMOUS = [(phase, [(OWNER.get(label, lane), shape, label) for lane, shape, label in items])
              for phase, items in STANDARD if items[0][2] not in SKIPPED]
AUTONOMOUS[1] = ("PRD", [(PRODUCT, "step", "Writes PRD,|lists its|assumptions")])
AUTONOMOUS[-1] = ("Live", [(YOU, "end", "Read the report,|try it, say when|it goes live")])

ORANGE = "#c2531f"
THEMES = {
    "light": dict(text="#1f2328", quiet="#59636e", line="#d8dee4", bar="#eff1f3"),
    "dark": dict(text="#f0f6fc", quiet="#9198a1", line="#30363d", bar="#21262d"),
}
PHASE, TOP, GAP, LINE, DIAMOND = 24, 78, 20, 14.5, 62


def tall(item):
    return DIAMOND if item[1] == "decision" else len(item[2].split("|")) * LINE + 12


def draw(rows, c):
    widths = [w for _, w in LANES]
    left = [PHASE + sum(widths[:i]) for i in range(len(LANES))]
    width = PHASE + sum(widths)
    tallest = [max(map(tall, items)) for _, items in rows]
    phases = [phase for phase, _ in rows]
    tops = [TOP]
    for i in range(1, len(rows)):  # a wider gap between phases leaves room for the line
        tops.append(tops[-1] + tallest[i - 1] + GAP + (10 if phases[i] != phases[i - 1] else 0))
    floor = tops[-1] + tallest[-1] + 10
    height = floor + 44
    out = []

    def middle(lane):
        return left[lane] + (widths[lane] - (4 if lane == YOU else 0)) / 2

    def centre(row):
        return tops[row] + tallest[row] / 2

    def text(x, y, s, size=12, fill=c["text"], weight=400, more=""):
        out.append(f'<text x="{x:g}" y="{y:g}" font-size="{size}" font-weight="{weight}" fill="{fill}"{more}>{escape(s)}</text>')

    def rect(x, y, w, h, fill, r=6, more=""):
        out.append(f'<rect x="{x:g}" y="{y:g}" width="{w:g}" height="{h:g}" rx="{r:g}" fill="{fill}"{more}/>')

    def arrow(d):
        out.append(f'<path d="{d}" stroke="{c["quiet"]}" stroke-width="1.2" marker-end="url(#tip)"/>')

    def shape(row, item):
        lane, kind, label = item
        mine, lines, x, y, h = lane == YOU, label.split("|"), middle(lane), centre(row), tall(item)
        w = widths[lane] - (12 if mine else 8)
        fill, edge = (ORANGE, "") if mine else ("none", f' stroke="{c["quiet"]}"')
        if kind == "decision":
            out.append(f'<path d="M{x:g} {y - h / 2:g}L{x + w / 2:g} {y:g}L{x:g} {y + h / 2:g}L{x - w / 2:g} {y:g}z" fill="{fill}"{edge}/>')
        else:
            rect(x - w / 2, y - h / 2, w, h, fill, 20 if kind == "end" else 6, edge)
        for i, s in enumerate(lines):
            size = 11 if kind == "end" else 12
            text(x, y - (len(lines) - 1) * LINE / 2 + 4 + i * LINE, s, size, "#ffffff" if mine else c["text"], 500 if mine else 400)

    rect(PHASE, 0, widths[YOU] - 4, floor, ORANGE, more=' fill-opacity=".12"')
    for x in left[2:]:
        out.append(f'<path d="M{x} 34V{floor:g}" stroke="{c["line"]}"/>')
    out.append(f'<path d="M{left[1] + 4} 26V20H{width - 4}V26" stroke="{c["quiet"]}"/>')
    text((left[1] + width) / 2, 12, "Each of these is its own Claude Code session, running in Orca", fill=c["quiet"])
    for lane, (head, _) in enumerate(LANES):
        lines = head.split("|")
        for i, s in enumerate(lines):
            text(middle(lane), 52 + (i - (len(lines) - 1) / 2) * 14, s, 12.5, weight=600)
    rect(left[COORD] + 5, TOP, widths[COORD] - 10, floor - 10 - TOP, c["bar"])
    for i, s in enumerate(COORD_NOTE):
        text(middle(COORD), tops[phases.index("Design")] + 14 + i * 15, s, fill=c["quiet"])
    for i, s in enumerate(["Diamonds are decisions. A “no” goes back to whoever did the work.", "PRD: product requirements document. ADR: architecture decision record."]):
        text(width / 2, height - 23 + i * 18, s, fill=c["quiet"])

    for phase in dict.fromkeys(phases):
        first, last = phases.index(phase), len(phases) - 1 - phases[::-1].index(phase)
        above, below = tops[first] - GAP, min(tops[last] + tallest[last] + 10, floor)
        if first:
            out.append(f'<path d="M0 {above:g}H{width}" stroke="{c["line"]}"/>')
        text(0, 0, phase, 11.5, c["quiet"], 600, f' transform="translate(15 {(above + below) / 2:g}) rotate(-90)"')

    for i, (_, items) in enumerate(rows):
        for a in rows[i - 1][1] if i else []:
            start, turn = centre(i - 1) + tall(a) / 2, tops[i] - GAP / 2 - 2
            for b in items:
                arrow(f"M{middle(a[0]):g} {start:g}V{turn:g}H{middle(b[0]):g}V{centre(i) - tall(b) / 2 - 1:g}")
            if a[1] == "decision":
                text(middle(a[0]) + 7, start + 3, "Yes", 11, c["quiet"], more=' text-anchor="start"')
        for item in items:
            shape(i, item)
    return (f'<svg xmlns="http://www.w3.org/2000/svg" width="{width}" height="{height:g}" viewBox="0 0 {width} {height:g}" fill="none" text-anchor="middle" '
            'font-family="-apple-system, BlinkMacSystemFont, \'Segoe UI\', \'Noto Sans\', \'Liberation Sans\', Helvetica, Arial, sans-serif">\n'
            f'<defs><marker id="tip" viewBox="0 0 8 8" refX="7" refY="4" markerWidth="7" markerHeight="7" orient="auto"><path d="M0 0L8 4L0 8z" fill="{c["quiet"]}"/></marker></defs>\n'
            + "\n".join(out) + "\n</svg>\n")


if __name__ == "__main__":
    folder = sys.argv[1] if len(sys.argv) > 1 else os.path.dirname(os.path.abspath(__file__))
    for level, rows in (("standard", STANDARD), ("autonomous", AUTONOMOUS)):
        for theme, colours in THEMES.items():
            with open(os.path.join(folder, f"{level}-{theme}.svg"), "w", encoding="utf-8") as f:
                f.write(draw(rows, colours))
