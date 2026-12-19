#!/usr/bin/env python3
"""Generate Mahjong Jackpot Solitaire layout JSON files.

Coordinates are in half-tile units: every tile occupies a 2x2 footprint.
Tiles on the same layer are always on a 2-unit grid, so they never overlap.
Higher layers may be offset by 1 unit to create the classic stacked look.
"""

from __future__ import annotations

import json
import math
import random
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


def diamond() -> list[dict]:
    base = [
        {"x": x, "y": y, "z": 0}
        for y in range(-12, 13, 2)
        for x in range(-12, 13, 2)
        if abs(x) + abs(y) <= 12
    ]
    mid = [
        {"x": x, "y": y, "z": 1}
        for y in range(-7, 8, 2)
        for x in range(-7, 8, 2)
        if abs(x) + abs(y) <= 7
    ]
    return base + mid + rect(5, 5, 2, 2, 2)


def star() -> list[dict]:
    def mask(diagonal: int, arm: int, width: int) -> list[tuple[int, int]]:
        points: list[tuple[int, int]] = []
        for y in range(-arm, arm + 1, 2):
            for x in range(-arm, arm + 1, 2):
                ax = abs(x)
                ay = abs(y)
                if ax + ay <= diagonal or (ax <= width and ay <= arm) or (ay <= width and ax <= arm):
                    points.append((x, y))
        return points

    base = [{"x": x, "y": y, "z": 0} for x, y in mask(9, 14, 2)]
    mid = [{"x": x, "y": y, "z": 1} for x, y in mask(6, 9, 2)]
    return base + mid + rect(6, 6, 2, 2, 2)


def blossom() -> list[dict]:
    spots: list[dict] = []
    petals = [(0, 0, 6, 6), (-8, 0, 5, 4), (8, 0, 5, 4), (0, -8, 4, 5), (0, 8, 4, 5)]
    for cx, cy, rx, ry in petals:
        spots += [{"x": x, "y": y, "z": 0} for x, y in ellipse_mask(2, rx, ry, cx, cy)]
    return spots + rect(2, 2, 4, 4, 1) + rect(6, 6, 2, 2, 2)


def moon_arch() -> list[dict]:
    wide = list(range(0, 22, 2))
    base = from_rows(
        [
            (0, wide),
            (2, wide),
            (4, wide),
            (6, wide),
            (8, wide),
            (10, [0, 2, 4, 6, 14, 16, 18, 20]),
            (12, [0, 2, 4, 6, 14, 16, 18, 20]),
            (14, [0, 2, 4, 16, 18, 20]),
            (16, [0, 2, 4, 16, 18, 20]),
        ],
        0,
    )
    mid = from_rows([(4, list(range(2, 20, 2))), (6, list(range(2, 20, 2)))], 1)
    return base + mid + rect(8, 4, 2, 2, 2)


def crossroads() -> list[dict]:
    base = rect(0, 8, 13, 4, 0) + rect(4, 0, 5, 10, 0)
    mid = rect(2, 10, 11, 2, 1) + rect(6, 2, 3, 8, 1)
    return base + mid + rect(8, 8, 3, 2, 2)


def fan() -> list[dict]:
    base = [{"x": x, "y": y, "z": 0} for x, y in ellipse_mask(2, 12, 12) if y <= 0]
    mid = [{"x": x, "y": y, "z": 1} for x, y in ellipse_mask(2, 9, 9) if y <= 0]
    return base + mid + rect(8, 6, 2, 2, 2)


def bridge() -> list[dict]:
    base = rect(0, 4, 4, 6, 0) + rect(16, 4, 4, 6, 0)
    mid = rect(0, 3, 2, 4, 1) + rect(18, 3, 2, 4, 1) + rect(4, 0, 7, 4, 1)
    return base + mid + rect(7, 1, 3, 2, 2)


def temple() -> list[dict]:
    return rect(0, 4, 12, 6, 0) + rect(2, 5, 8, 4, 1) + rect(4, 6, 4, 2, 2)


def hourglass() -> list[dict]:
    base = from_rows(
        [
            (0, list(range(0, 20, 2))),
            (2, list(range(2, 18, 2))),
            (4, list(range(4, 16, 2))),
            (6, list(range(8, 12, 2))),
            (8, list(range(4, 16, 2))),
            (10, list(range(2, 18, 2))),
            (12, list(range(0, 20, 2))),
        ],
        0,
    )
    mid = from_rows(
        [
            (2, list(range(4, 16, 2))),
            (4, list(range(6, 14, 2))),
            (6, list(range(8, 12, 2))),
            (8, list(range(6, 14, 2))),
            (10, list(range(4, 16, 2))),
        ],
        1,
    )
    return base + mid


def crown() -> list[dict]:
    base = rect(0, 8, 12, 4, 0)
    peaks = rect(0, 2, 2, 4, 0) + rect(4, 0, 2, 5, 0) + rect(10, 0, 2, 5, 0) + rect(14, 2, 2, 4, 0)
    mid = rect(2, 5, 4, 3, 1) + rect(10, 5, 4, 3, 1) + rect(6, 3, 4, 3, 1)
    return base + peaks + mid + rect(7, 5, 3, 2, 2)


def lantern() -> list[dict]:
    base = [{"x": x, "y": y, "z": 0} for x, y in ellipse_mask(2, 6, 10)]
    mid = [{"x": x, "y": y, "z": 1} for x, y in ellipse_mask(2, 4, 7)]
    caps = rect(4, 0, 4, 2, 0) + rect(4, 18, 4, 2, 0)
    return base + mid + caps + rect(6, 6, 2, 2, 2)


def mountain() -> list[dict]:
    return rect(0, 6, 12, 5, 0) + rect(2, 3, 8, 4, 1) + rect(4, 1, 4, 3, 2) + rect(7, 1, 3, 2, 3)


def terrace() -> list[dict]:
    return rect(0, 0, 11, 8, 0) + rect(1, 1, 9, 5, 1) + rect(3, 2, 5, 2, 2)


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
        {"id": "blossom", "name": "Lotus Blossom", "slots": blossom()},
        {"id": "diamond", "name": "Jade Diamond", "slots": diamond()},
        {"id": "star", "name": "Morning Star", "slots": star()},
        {"id": "moon_arch", "name": "Moon Arch", "slots": moon_arch()},
        {"id": "crossroads", "name": "Silk Crossroads", "slots": crossroads()},
        {"id": "fan", "name": "Peacock Fan", "slots": fan()},
        {"id": "bridge", "name": "Jade Bridge", "slots": bridge()},
        {"id": "temple", "name": "Mountain Temple", "slots": temple()},
        {"id": "hourglass", "name": "Amber Hourglass", "slots": hourglass()},
        {"id": "crown", "name": "Golden Crown", "slots": crown()},
        {"id": "lantern", "name": "Paper Lantern", "slots": lantern()},
        {"id": "mountain", "name": "Distant Mountain", "slots": mountain()},
        {"id": "terrace", "name": "Cloud Terrace", "slots": terrace()},
    ]

    for layout in layouts:
        layout["slots"] = ensure_even(recenter(dedupe(layout["slots"])))
        layout["slots"].sort(key=lambda s: (s["z"], s["y"], s["x"]))

    return layouts


EXISTING_LEVELS = [
    {"id": 1, "layout": "garden", "name": "Garden Gate"},
    {"id": 2, "layout": "garden", "name": "First Breeze"},
    {"id": 3, "layout": "heart", "name": "Lotus Heart"},
    {"id": 4, "layout": "crescent", "name": "Silver Crescent"},
    {"id": 5, "layout": "pyramid", "name": "Moon Pyramid"},
    {"id": 6, "layout": "pagoda", "name": "Jade Pagoda"},
    {"id": 7, "layout": "butterfly", "name": "Butterfly Wing"},
    {"id": 8, "layout": "fortress", "name": "Quiet Fortress"},
    {"id": 9, "layout": "heart", "name": "Double Lotus"},
    {"id": 10, "layout": "pagoda", "name": "High Pagoda"},
    {"id": 11, "layout": "butterfly", "name": "Twin Wings"},
    {"id": 12, "layout": "fortress", "name": "Jade Citadel"},
]

TOTAL_LEVELS = 150


def _generated_names(count: int, reserved: set[str]) -> list[str]:
    adjectives = [
        "Amber", "Azure", "Crimson", "Distant", "Emerald",
        "Frosted", "Gentle", "Gilded", "Golden", "Hidden",
        "Jade", "Lotus", "Misty", "Moonlit", "Pearl",
        "Quiet", "Radiant", "Rising", "Sacred", "Silent",
        "Silver", "Sunlit", "Tranquil", "Twilight", "Verdant",
    ]
    nouns = [
        "Bridge", "Crown", "Dream", "Garden", "Gate",
        "Heart", "Island", "Lantern", "Mountain", "Pavilion",
        "River", "Sanctuary", "Temple", "Terrace", "Wing",
    ]
    candidates = []
    for adjective in adjectives:
        for noun in nouns:
            name = f"{adjective} {noun}"
            if name not in reserved:
                candidates.append(name)
    random.Random(2026).shuffle(candidates)
    return candidates[:count]


def _level_layout_order(layouts: list[dict]) -> list[str]:
    def difficulty(layout: dict) -> int:
        top = max(int(slot["z"]) for slot in layout["slots"])
        return len(layout["slots"]) + top * 8

    ranked = sorted(layouts, key=difficulty)
    ranked_ids = [str(layout["id"]) for layout in ranked]
    order = [str(level["layout"]) for level in EXISTING_LEVELS]
    new_count = TOTAL_LEVELS - len(EXISTING_LEVELS)
    jitter = [0, -1, 1, 0, -2, 2]
    for index in range(new_count):
        progress = (index + 1.0) / new_count
        center = 0.15 + 0.85 * progress
        target = int(round(center * (len(ranked_ids) - 1)))
        chosen = max(0, min(len(ranked_ids) - 1, target + jitter[index % len(jitter)]))
        order.append(ranked_ids[chosen])
    return order


def main() -> None:
    LAYOUT_DIR.mkdir(parents=True, exist_ok=True)
    layouts = make_layouts()
    for layout in layouts:
        path = LAYOUT_DIR / f"{layout['id']}.json"
        path.write_text(json.dumps(layout, indent=2) + "\n", encoding="utf-8")
        counts: dict[int, int] = {}
        for slot in layout["slots"]:
            counts[slot["z"]] = counts.get(slot["z"], 0) + 1
        print(f"{layout['id']:12s} {len(layout['slots']):3d} tiles  layers={counts}")

    layout_order = _level_layout_order(layouts)
    reserved = {str(level["name"]) for level in EXISTING_LEVELS}
    generated = _generated_names(TOTAL_LEVELS - len(EXISTING_LEVELS), reserved)
    levels = {"levels": []}
    for index in range(TOTAL_LEVELS):
        level_id = index + 1
        if index < len(EXISTING_LEVELS):
            name = str(EXISTING_LEVELS[index]["name"])
        else:
            name = generated[index - len(EXISTING_LEVELS)]
        levels["levels"].append({
            "id": level_id,
            "layout": layout_order[index],
            "name": name,
            "seed": 100 + level_id,
        })
    (ROOT / "data" / "levels.json").write_text(json.dumps(levels, indent=2) + "\n", encoding="utf-8")
    print(f"wrote {len(levels['levels'])} levels")


if __name__ == "__main__":
    main()
