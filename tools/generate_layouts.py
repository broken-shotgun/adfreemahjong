#!/usr/bin/env python3
"""Generate Jade Mahjong layout JSON files.

Coordinates are in half-tile units: every tile occupies a 2x2 footprint.
Tiles on the same layer are always on a 2-unit grid, so they never overlap.
Higher layers may be offset by 1 unit to create the classic stacked look.
"""

from __future__ import annotations

import json
import math
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
LAYOUT_DIR = ROOT / "data" / "layouts"


def rect(x0: int, y0: int, cols: int, rows: int, z: int) -> list[dict]:
    return [
        {"x": x0 + 2 * c, "y": y0 + 2 * r, "z": z}
        for r in range(rows)
        for c in range(cols)
    ]


def from_rows(rows: list[tuple[int, list[int]]], z: int) -> list[dict]:
    spots: list[dict] = []
    for y, xs in rows:
        for x in xs:
            spots.append({"x": x, "y": y, "z": z})
    return spots


def ellipse_mask(step: int, rx: float, ry: float, cx: float = 0.0, cy: float = 0.0) -> list[tuple[int, int]]:
    points: list[tuple[int, int]] = []
    limit = int(math.ceil(max(rx, ry) / step)) * step
    for y in range(-limit, limit + 1, step):
        for x in range(-limit, limit + 1, step):
            if ((x - cx) / rx) ** 2 + ((y - cy) / ry) ** 2 <= 1.0:
                points.append((x, y))
    return points


def recenter(spots: list[dict]) -> list[dict]:
    if not spots:
        return spots
    min_x = min(s["x"] for s in spots)
    min_y = min(s["y"] for s in spots)
    for s in spots:
        s["x"] -= min_x
        s["y"] -= min_y
    return spots


def dedupe(spots: list[dict]) -> list[dict]:
    seen = set()
    out = []
    for s in spots:
        key = (s["x"], s["y"], s["z"])
        if key not in seen:
            seen.add(key)
            out.append(s)
    return out


def ensure_even(spots: list[dict]) -> list[dict]:
    if len(spots) % 2 == 0:
        return spots
    # Remove the top-most, then highest-y tile to keep the shape balanced.
    spots = sorted(spots, key=lambda s: (s["z"], -s["y"], s["x"]))
    spots.pop()
    return sorted(spots, key=lambda s: (s["z"], s["y"], s["x"]))


def butterfly() -> list[dict]:
    step = 2
    left = set(ellipse_mask(step, 7.0, 5.0, -6.0, 0.0))
    right = set(ellipse_mask(step, 7.0, 5.0, 6.0, 0.0))
    body = {(0, y) for y in range(-8, 9, step)}
    base = sorted(left | right | body)
    layer0 = [{"x": x, "y": y, "z": 0} for x, y in base]

    left1 = set(ellipse_mask(step, 4.5, 3.0, -6.0, 0.0))
    right1 = set(ellipse_mask(step, 4.5, 3.0, 6.0, 0.0))
    body1 = {(0, y) for y in range(-4, 5, step)}
    upper = sorted(left1 | right1 | body1)
    layer1 = [{"x": x, "y": y, "z": 1} for x, y in upper]
    return recenter(ensure_even(dedupe(layer0 + layer1)))


def crescent() -> list[dict]:
    step = 2
    outer = set(ellipse_mask(step, 10.0, 8.0, 0.0, 0.0))
    inner = set(ellipse_mask(step, 8.0, 8.0, 4.0, 0.0))
    base = sorted(outer - inner)
    layer0 = [{"x": x, "y": y, "z": 0} for x, y in base]

    outer1 = set(ellipse_mask(step, 8.0, 6.0, -1.0, 0.0))
    inner1 = set(ellipse_mask(step, 6.0, 6.0, 3.0, 0.0))
    upper = sorted(outer1 - inner1)
    layer1 = [{"x": x, "y": y, "z": 1} for x, y in upper]
    return recenter(ensure_even(dedupe(layer0 + layer1)))


def make_layouts() -> list[dict]:
    heart = from_rows(
        [
            (0, [2, 4, 6, 16, 18, 20]),
            (2, [0, 2, 4, 6, 8, 14, 16, 18, 20, 22]),
            (4, list(range(0, 24, 2))),
            (6, list(range(0, 24, 2))),
            (8, list(range(2, 22, 2))),
            (10, list(range(4, 20, 2))),
            (12, list(range(6, 18, 2))),
            (14, list(range(8, 16, 2))),
            (16, [10, 12]),
        ],
        0,
    ) + from_rows(
        [
            (4, list(range(4, 20, 2))),
            (6, list(range(2, 22, 2))),
            (8, list(range(6, 18, 2))),
            (10, list(range(8, 16, 2))),
        ],
        1,
    )

    fortress_base = rect(0, 0, 12, 10, 0)
    fortress_base = [
        s for s in fortress_base
        if not (8 <= s["x"] <= 14 and 6 <= s["y"] <= 12)
    ]
    fortress = (
        fortress_base
        + rect(6, 6, 6, 4, 1)
        + rect(8, 6, 4, 4, 2)
    )

    layouts = [
        {"id": "garden", "name": "Garden Gate", "slots": rect(0, 0, 8, 6, 0)},
        {
            "id": "pagoda",
            "name": "Jade Pagoda",
            "slots": rect(0, 0, 10, 8, 0) + rect(2, 2, 8, 6, 1) + rect(6, 4, 4, 4, 2),
        },
        {
            "id": "pyramid",
            "name": "Moon Pyramid",
            "slots": rect(0, 0, 8, 8, 0) + rect(2, 2, 6, 6, 1) + rect(4, 4, 4, 4, 2) + rect(6, 6, 2, 2, 3),
        },
        {"id": "heart", "name": "Lotus Heart", "slots": heart},
        {"id": "fortress", "name": "Quiet Fortress", "slots": fortress},
        {"id": "butterfly", "name": "Butterfly Wing", "slots": butterfly()},
        {"id": "crescent", "name": "Silver Crescent", "slots": crescent()},
    ]

    for layout in layouts:
        layout["slots"] = ensure_even(recenter(dedupe(layout["slots"])))
        layout["slots"].sort(key=lambda s: (s["z"], s["y"], s["x"]))

    return layouts


def main() -> None:
    LAYOUT_DIR.mkdir(parents=True, exist_ok=True)
    layouts = make_layouts()
    for layout in layouts:
        path = LAYOUT_DIR / f"{layout['id']}.json"
        path.write_text(json.dumps(layout, indent=2) + "\n", encoding="utf-8")
        counts: dict[int, int] = {}
        for slot in layout["slots"]:
            counts[slot["z"]] = counts.get(slot["z"], 0) + 1
        print(f"{layout['id']:10s} {len(layout['slots']):3d} tiles  layers={counts}")

    levels = {
        "levels": [
            {"id": 1, "layout": "garden", "name": "Garden Gate", "seed": 101},
            {"id": 2, "layout": "garden", "name": "First Breeze", "seed": 102},
            {"id": 3, "layout": "heart", "name": "Lotus Heart", "seed": 103},
            {"id": 4, "layout": "crescent", "name": "Silver Crescent", "seed": 104},
            {"id": 5, "layout": "pyramid", "name": "Moon Pyramid", "seed": 105},
            {"id": 6, "layout": "pagoda", "name": "Jade Pagoda", "seed": 106},
            {"id": 7, "layout": "butterfly", "name": "Butterfly Wing", "seed": 107},
            {"id": 8, "layout": "fortress", "name": "Quiet Fortress", "seed": 108},
            {"id": 9, "layout": "heart", "name": "Double Lotus", "seed": 109},
            {"id": 10, "layout": "pagoda", "name": "High Pagoda", "seed": 110},
            {"id": 11, "layout": "butterfly", "name": "Twin Wings", "seed": 111},
            {"id": 12, "layout": "fortress", "name": "Jade Citadel", "seed": 112},
        ]
    }
    (ROOT / "data" / "levels.json").write_text(json.dumps(levels, indent=2) + "\n", encoding="utf-8")
    print(f"wrote {len(levels['levels'])} levels")


if __name__ == "__main__":
    main()
