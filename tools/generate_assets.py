#!/usr/bin/env python3
"""Generate the complete first-pass art set for Jade Mahjong.

All art is original vector work. Tile faces are composed from simple shapes so
the set stays crisp at any resolution and needs no external font or license.
"""

from __future__ import annotations

import math
import struct
import wave
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
TILES = ROOT / "assets" / "tiles"
FACES = TILES / "faces"
UI = ROOT / "assets" / "ui"
BG = ROOT / "assets" / "backgrounds"
SFX = ROOT / "assets" / "audio" / "sfx"
MUSIC = ROOT / "assets" / "audio" / "music"

CREAM = "#f6eedc"
PAPER = "#efe3c8"
INK = "#2b2622"
JADE = "#1d6b58"
DEEP = "#0b2a23"
GOLD = "#d7a94b"
RED = "#b23a3a"
GREEN = "#2f7d5c"
BLUE = "#3f6fa8"
PINK = "#c95a72"
PURPLE = "#7a5aa6"
ORANGE = "#c9702f"
SNOW = "#5b86b5"


def svg(width: int, height: int, body: str, view_w: int | None = None, view_h: int | None = None) -> str:
    vw = view_w if view_w is not None else width
    vh = view_h if view_h is not None else height
    return (
        f'<svg xmlns="http://www.w3.org/2000/svg" width="{width}" height="{height}" '
        f'viewBox="0 0 {vw} {vh}">{body}</svg>\n'
    )


def write(path: Path, content: str) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(content, encoding="utf-8")


# ---------------------------------------------------------------------------
# Simple stroke font (digits and the letters used on wind tiles)
# ---------------------------------------------------------------------------

STROKES: dict[str, list[list[tuple[float, float]]]] = {
    "0": [[(0.22, 0.12), (0.78, 0.12), (0.9, 0.28), (0.9, 0.72), (0.78, 0.88), (0.22, 0.88), (0.1, 0.72), (0.1, 0.28), (0.22, 0.12)]],
    "1": [[(0.28, 0.24), (0.52, 0.1), (0.52, 0.9)], [(0.28, 0.9), (0.76, 0.9)]],
    "2": [[(0.12, 0.26), (0.26, 0.11), (0.7, 0.11), (0.88, 0.28), (0.88, 0.42), (0.12, 0.86), (0.9, 0.86)]],
    "3": [[(0.14, 0.12), (0.84, 0.12), (0.52, 0.44), (0.78, 0.48), (0.88, 0.64), (0.88, 0.78), (0.72, 0.9), (0.3, 0.9), (0.14, 0.78)]],
    "4": [[(0.66, 0.92), (0.66, 0.08), (0.1, 0.62), (0.92, 0.62)]],
    "5": [[(0.86, 0.12), (0.22, 0.12), (0.2, 0.44), (0.66, 0.44), (0.86, 0.58), (0.86, 0.76), (0.7, 0.9), (0.3, 0.9), (0.14, 0.78)]],
    "6": [[(0.82, 0.1), (0.32, 0.1), (0.14, 0.3), (0.14, 0.8), (0.28, 0.9), (0.7, 0.9), (0.86, 0.76), (0.86, 0.58), (0.7, 0.44), (0.2, 0.44)]],
    "7": [[(0.12, 0.12), (0.88, 0.12), (0.44, 0.9)]],
    "8": [[(0.5, 0.08), (0.2, 0.2), (0.2, 0.4), (0.5, 0.5), (0.8, 0.4), (0.8, 0.2), (0.5, 0.08)], [(0.5, 0.5), (0.16, 0.64), (0.16, 0.82), (0.5, 0.92), (0.84, 0.82), (0.84, 0.64), (0.5, 0.5)]],
    "9": [[(0.82, 0.5), (0.3, 0.5), (0.14, 0.38), (0.14, 0.2), (0.3, 0.08), (0.7, 0.08), (0.86, 0.22), (0.86, 0.7), (0.7, 0.9), (0.3, 0.9), (0.2, 0.82)]],
    "N": [[(0.14, 0.9), (0.14, 0.1), (0.86, 0.9), (0.86, 0.1)]],
    "E": [[(0.86, 0.1), (0.14, 0.1), (0.14, 0.9), (0.86, 0.9)], [(0.14, 0.5), (0.7, 0.5)]],
    "S": [[(0.86, 0.12), (0.2, 0.12), (0.14, 0.26), (0.14, 0.4), (0.3, 0.5), (0.7, 0.5), (0.86, 0.62), (0.86, 0.78), (0.7, 0.9), (0.14, 0.9)]],
    "W": [[(0.1, 0.1), (0.26, 0.9), (0.5, 0.36), (0.74, 0.9), (0.9, 0.1)]],
    "J": [[(0.74, 0.1), (0.74, 0.78), (0.6, 0.9), (0.3, 0.9), (0.18, 0.78)]],
    "?": [[(0.2, 0.28), (0.3, 0.12), (0.7, 0.12), (0.82, 0.28), (0.82, 0.42), (0.5, 0.56), (0.5, 0.68)], [(0.5, 0.86), (0.5, 0.9)]],
}


def stroke_char(char: str, x: float, y: float, size: float, color: str, width: float) -> str:
    polylines = STROKES.get(char.upper())
    if not polylines:
        return ""
    parts = []
    for poly in polylines:
        d = " ".join(
            ("M" if i == 0 else "L") + f" {x + px * size:.2f} {y + py * size:.2f}"
            for i, (px, py) in enumerate(poly)
        )
        parts.append(f'<path d="{d}" fill="none" stroke="{color}" stroke-width="{width}" stroke-linecap="round" stroke-linejoin="round"/>')
    return "".join(parts)


# ---------------------------------------------------------------------------
# Tile bases
# ---------------------------------------------------------------------------

THEMES = {
    "ivory": {"body": "#f7edd5", "face": "#fff9ea", "edge": "#1d6b58", "shadow": "#0b2a23", "gold": "#d7a94b"},
    "jade": {"body": "#d7ebdd", "face": "#f2fbf5", "edge": "#2e7d62", "shadow": "#0b2a23", "gold": "#c8a45a"},
    "slate": {"body": "#c9d3de", "face": "#f1f6fc", "edge": "#35556b", "shadow": "#0b1a22", "gold": "#b9c7d6"},
    "porcelain": {"body": "#ecf3fa", "face": "#fbfdff", "edge": "#3d6fa8", "shadow": "#10233a", "gold": "#c9a45e"},
}


def tile_base(theme: str) -> str:
    c = THEMES[theme]
    body = f"""
    <rect x="7" y="11" width="108" height="147" rx="15" fill="{c['shadow']}" opacity="0.38"/>
    <rect x="3" y="4" width="112" height="148" rx="16" fill="{c['edge']}"/>
    <rect x="7" y="0" width="108" height="144" rx="14" fill="{c['body']}"/>
    <rect x="13" y="7" width="96" height="128" rx="10" fill="{c['face']}"/>
    <rect x="16" y="10" width="90" height="122" rx="8" fill="none" stroke="{c['gold']}" stroke-width="1.4" opacity="0.42"/>
    <path d="M 18 18 Q 18 12 26 12 L 94 12" fill="none" stroke="#ffffff" stroke-width="2.5" opacity="0.55" stroke-linecap="round"/>
    """
    return svg(240, 320, body, 120, 160)


# ---------------------------------------------------------------------------
# Tile faces
# ---------------------------------------------------------------------------

def circle_face(rank: int) -> str:
    patterns = {
        1: [(40, 40, 15)],
        2: [(40, 23, 11), (40, 57, 11)],
        3: [(22, 22, 10), (40, 40, 10), (58, 58, 10)],
        4: [(24, 24, 10), (56, 24, 10), (24, 56, 10), (56, 56, 10)],
        5: [(24, 24, 9), (56, 24, 9), (40, 40, 9), (24, 56, 9), (56, 56, 9)],
        6: [(24, 19, 8.5), (56, 19, 8.5), (24, 40, 8.5), (56, 40, 8.5), (24, 61, 8.5), (56, 61, 8.5)],
        7: [(24, 18, 8), (56, 18, 8), (24, 38, 8), (56, 38, 8), (40, 48, 8), (24, 60, 8), (56, 60, 8)],
        8: [(24, 16, 7), (56, 16, 7), (24, 33, 7), (56, 33, 7), (24, 50, 7), (56, 50, 7), (24, 67, 7), (56, 67, 7)],
        9: [(22, 18, 7), (40, 18, 7), (58, 18, 7), (22, 40, 7), (40, 40, 7), (58, 40, 7), (22, 62, 7), (40, 62, 7), (58, 62, 7)],
    }
    parts = []
    for x, y, r in patterns[rank]:
        parts.append(f'<circle cx="{x}" cy="{y}" r="{r}" fill="{BLUE}"/>')
        parts.append(f'<circle cx="{x}" cy="{y}" r="{r * 0.44:.2f}" fill="{RED}"/>')
        parts.append(f'<circle cx="{x - r * 0.25:.2f}" cy="{y - r * 0.3:.2f}" r="{r * 0.18:.2f}" fill="#ffffff" opacity="0.7"/>')
    return svg(160, 160, "".join(parts), 80, 80)


def bamboo_stick(x: float, y: float, w: float, h: float, leaf: bool = False) -> str:
    rx = w / 2.0
    o = 1.2
    parts = [
        f'<rect x="{x - w / 2 - o:.2f}" y="{y - h / 2 - o:.2f}" width="{w + o * 2:.2f}" height="{h + o * 2:.2f}" rx="{rx + o:.2f}" fill="#1f5a42"/>',
        f'<rect x="{x - w / 2:.2f}" y="{y - h / 2:.2f}" width="{w}" height="{h}" rx="{rx:.2f}" fill="{GREEN}"/>',
    ]
    if h >= 40:
        for off in (-h * 0.22, h * 0.22):
            bh = max(2.6, h * 0.075)
            parts.append(f'<rect x="{x - w * 0.46:.2f}" y="{y + off - bh / 2:.2f}" width="{w * 0.92:.2f}" height="{bh:.2f}" rx="{bh / 2:.2f}" fill="#dcefd8" opacity="0.95"/>')
    else:
        bh = max(2.4, h * 0.09)
        parts.append(f'<rect x="{x - w * 0.46:.2f}" y="{y - bh / 2:.2f}" width="{w * 0.92:.2f}" height="{bh:.2f}" rx="{bh / 2:.2f}" fill="#dcefd8" opacity="0.95"/>')
    parts.append(f'<line x1="{x - w * 0.18:.2f}" y1="{y - h / 2 + rx + 1:.2f}" x2="{x - w * 0.18:.2f}" y2="{y + h / 2 - rx - 1:.2f}" stroke="#9dd3b2" stroke-width="{max(1.0, w * 0.12):.2f}" opacity="0.55" stroke-linecap="round"/>')
    if leaf:
        parts.append(f'<path d="M {x + w * 0.1:.2f} {y - h * 0.18:.2f} C {x + w * 1.1:.2f} {y - h * 0.45:.2f} {x + w * 1.7:.2f} {y - h * 0.15:.2f} {x + w * 0.25:.2f} {y + h * 0.05:.2f} Z" fill="#4fa06f" stroke="#1f5a42" stroke-width="1.2"/>')
        parts.append(f'<path d="M {x - w * 0.1:.2f} {y + h * 0.18:.2f} C {x - w * 1.1:.2f} {y + h * 0.45:.2f} {x - w * 1.7:.2f} {y + h * 0.15:.2f} {x - w * 0.25:.2f} {y - h * 0.05:.2f} Z" fill="#4fa06f" stroke="#1f5a42" stroke-width="1.2"/>')
    return "".join(parts)


def bamboo_face(rank: int) -> str:
    patterns = {
        1: [(40, 40, 18, 56, True)],
        2: [(28, 40, 13, 44, False), (52, 40, 13, 44, False)],
        3: [(24, 24, 12, 36, False), (56, 24, 12, 36, False), (40, 57, 12, 36, False)],
        4: [(40, 20, 11, 30, False), (24, 40, 11, 30, False), (56, 40, 11, 30, False), (40, 60, 11, 30, False)],
        5: [(24, 20, 10, 30, False), (56, 20, 10, 30, False), (40, 40, 10, 30, False), (24, 62, 10, 30, False), (56, 62, 10, 30, False)],
        6: [(40, 16, 10, 22, False), (58, 28, 10, 22, False), (58, 52, 10, 22, False), (40, 64, 10, 22, False), (22, 52, 10, 22, False), (22, 28, 10, 22, False)],
        7: [(26, 14, 9, 22, False), (54, 14, 9, 22, False), (26, 36, 9, 22, False), (54, 36, 9, 22, False), (40, 50, 9, 22, False), (26, 66, 9, 22, False), (54, 66, 9, 22, False)],
        8: [(40.0, 20.0, 9, 20, False), (54.85, 26.15, 9, 20, False), (61.0, 41.0, 9, 20, False), (54.85, 55.85, 9, 20, False), (40.0, 62.0, 9, 20, False), (25.15, 55.85, 9, 20, False), (19.0, 41.0, 9, 20, False), (25.15, 26.15, 9, 20, False)],
        9: [(22, 16, 9, 22, False), (40, 16, 9, 22, False), (58, 16, 9, 22, False), (22, 41, 9, 22, False), (40, 41, 9, 22, False), (58, 41, 9, 22, False), (22, 66, 9, 22, False), (40, 66, 9, 22, False), (58, 66, 9, 22, False)],
    }
    parts = [bamboo_stick(x, y, w, h, leaf) for x, y, w, h, leaf in patterns[rank]]
    return svg(160, 160, "".join(parts), 80, 80)


def char_face(rank: int) -> str:
    parts = [
        f'<rect x="13" y="8" width="54" height="64" rx="9" fill="{CREAM}" opacity="0.7"/>',
        stroke_char(str(rank), 17, 6, 46, RED, 6.5),
        f'<rect x="23" y="62" width="34" height="5" rx="2.5" fill="{GREEN}"/>',
        f'<path d="M 40 54 L 44 58 L 40 62 L 36 58 Z" fill="{GOLD}"/>',
    ]
    return svg(160, 160, "".join(parts), 80, 80)


def wind_face(direction: str) -> str:
    letter = {"e": "E", "s": "S", "w": "W", "n": "N"}[direction]
    arrows = {
        "n": '<path d="M 40 66 L 40 52 M 40 52 L 35 58 M 40 52 L 45 58" fill="none" stroke="%s" stroke-width="3" stroke-linecap="round" stroke-linejoin="round"/>' % GOLD,
        "s": '<path d="M 40 52 L 40 66 M 40 66 L 35 60 M 40 66 L 45 60" fill="none" stroke="%s" stroke-width="3" stroke-linecap="round" stroke-linejoin="round"/>' % GOLD,
        "e": '<path d="M 52 40 L 66 40 M 66 40 L 60 35 M 66 40 L 60 45" fill="none" stroke="%s" stroke-width="3" stroke-linecap="round" stroke-linejoin="round"/>' % GOLD,
        "w": '<path d="M 66 40 L 52 40 M 52 40 L 58 35 M 52 40 L 58 45" fill="none" stroke="%s" stroke-width="3" stroke-linecap="round" stroke-linejoin="round"/>' % GOLD,
    }
    parts = [
        f'<circle cx="40" cy="38" r="30" fill="none" stroke="{GOLD}" stroke-width="1.5" opacity="0.4"/>',
        stroke_char(letter, 14, 10, 52, INK, 5.5),
        arrows[direction],
    ]
    return svg(160, 160, "".join(parts), 80, 80)


def dragon_red() -> str:
    parts = [
        f'<rect x="22" y="24" width="36" height="34" rx="5" fill="none" stroke="{RED}" stroke-width="6"/>',
        f'<line x1="40" y1="16" x2="40" y2="66" stroke="{RED}" stroke-width="6" stroke-linecap="round"/>',
        f'<circle cx="40" cy="40" r="5" fill="{GOLD}"/>',
    ]
    return svg(160, 160, "".join(parts), 80, 80)


def dragon_green() -> str:
    parts = [
        f'<rect x="23" y="23" width="34" height="34" rx="6" fill="none" stroke="{GREEN}" stroke-width="5" transform="rotate(45 40 40)"/>',
        f'<path d="M 40 54 Q 40 38 48 30" fill="none" stroke="{GREEN}" stroke-width="4" stroke-linecap="round"/>',
        f'<ellipse cx="49" cy="31" rx="7" ry="4" fill="{GREEN}" transform="rotate(-35 49 31)"/>',
        f'<ellipse cx="35" cy="36" rx="7" ry="4" fill="{GREEN}" transform="rotate(35 35 36)"/>',
    ]
    return svg(160, 160, "".join(parts), 80, 80)


def dragon_white() -> str:
    parts = [
        f'<rect x="20" y="20" width="40" height="40" rx="7" fill="none" stroke="{BLUE}" stroke-width="4"/>',
        f'<rect x="29" y="29" width="22" height="22" rx="3" fill="none" stroke="{BLUE}" stroke-width="3" transform="rotate(45 40 40)"/>',
        f'<circle cx="40" cy="40" r="3.5" fill="{GOLD}"/>',
    ]
    return svg(160, 160, "".join(parts), 80, 80)


def petal(cx: float, cy: float, rx: float, ry: float, angle: float, fill: str, opacity: float = 1.0) -> str:
    return f'<ellipse cx="{cx}" cy="{cy}" rx="{rx}" ry="{ry}" fill="{fill}" opacity="{opacity}" transform="rotate({angle} {cx} {cy})"/>'


def flower_face(index: int) -> str:
    if index == 0:
        petals = "".join(petal(40, 38, 9, 17, a, PINK) for a in range(0, 360, 72))
        parts = [
            petals,
            f'<circle cx="40" cy="38" r="8" fill="{GOLD}"/>',
            f'<path d="M 40 52 Q 38 64 34 72" fill="none" stroke="{GREEN}" stroke-width="4" stroke-linecap="round"/>',
            f'<ellipse cx="31" cy="65" rx="7" ry="3.5" fill="{GREEN}" transform="rotate(-35 31 65)"/>',
            f'<ellipse cx="41" cy="68" rx="7" ry="3.5" fill="{GREEN}" transform="rotate(35 41 68)"/>',
        ]
    elif index == 1:
        parts = [
            petal(40, 34, 8, 17, -40, PURPLE),
            petal(40, 34, 8, 17, 0, PURPLE),
            petal(40, 34, 8, 17, 40, PURPLE),
            f'<circle cx="40" cy="35" r="6" fill="{GOLD}"/>',
            f'<path d="M 40 48 Q 44 62 40 73" fill="none" stroke="{GREEN}" stroke-width="3.5" stroke-linecap="round"/>',
            f'<ellipse cx="50" cy="58" rx="8" ry="3.5" fill="{GREEN}" transform="rotate(20 50 58)"/>',
            f'<ellipse cx="30" cy="62" rx="8" ry="3.5" fill="{GREEN}" transform="rotate(-20 30 62)"/>',
        ]
    elif index == 2:
        petals = "".join(petal(40, 36, 4, 16, a, GOLD, 0.95) for a in range(0, 360, 30))
        parts = [
            petals,
            f'<circle cx="40" cy="36" r="8" fill="{ORANGE}"/>',
            f'<circle cx="40" cy="36" r="3" fill="{CREAM}"/>',
            f'<path d="M 40 52 Q 36 64 30 72" fill="none" stroke="{GREEN}" stroke-width="4" stroke-linecap="round"/>',
            f'<ellipse cx="27" cy="62" rx="8" ry="3.5" fill="{GREEN}" transform="rotate(-35 27 62)"/>',
            f'<ellipse cx="43" cy="66" rx="8" ry="3.5" fill="{GREEN}" transform="rotate(30 43 66)"/>',
        ]
    else:
        parts = [
            f'<path d="M 40 70 Q 36 50 28 38" fill="none" stroke="{GREEN}" stroke-width="4" stroke-linecap="round"/>',
            f'<ellipse cx="27" cy="37" rx="10" ry="4" fill="{GREEN}" transform="rotate(-40 27 37)"/>',
            f'<ellipse cx="45" cy="45" rx="10" ry="4" fill="{GREEN}" transform="rotate(40 45 45)"/>',
            f'<ellipse cx="36" cy="55" rx="9" ry="3.5" fill="{GREEN}" transform="rotate(-30 36 55)"/>',
            "".join(
                f'<circle cx="{x}" cy="{y}" r="3" fill="#fffdf5"/>' for x, y in [(26, 27), (50, 34), (34, 48)]
            ),
            "".join(
                f'<circle cx="{x}" cy="{y}" r="5" fill="none" stroke="{GOLD}" stroke-width="1.5"/>' for x, y in [(26, 27), (50, 34), (34, 48)]
            ),
        ]
    return svg(160, 160, "".join(parts), 80, 80)


def season_face(index: int) -> str:
    if index == 0:
        parts = [
            f'<path d="M 40 70 Q 40 50 40 32" fill="none" stroke="{GREEN}" stroke-width="5" stroke-linecap="round"/>',
            f'<ellipse cx="27" cy="36" rx="12" ry="5" fill="{GREEN}" transform="rotate(-35 27 36)"/>',
            f'<ellipse cx="53" cy="44" rx="12" ry="5" fill="{GREEN}" transform="rotate(35 53 44)"/>',
            f'<circle cx="40" cy="27" r="5" fill="{GOLD}"/>',
        ]
    elif index == 1:
        rays = "".join(
            f'<line x1="{40 + 22 * math.cos(math.radians(a)):.2f}" y1="{40 + 22 * math.sin(math.radians(a)):.2f}" x2="{40 + 31 * math.cos(math.radians(a)):.2f}" y2="{40 + 31 * math.sin(math.radians(a)):.2f}" stroke="{GOLD}" stroke-width="4" stroke-linecap="round"/>'
            for a in range(0, 360, 45)
        )
        parts = [rays, f'<circle cx="40" cy="40" r="17" fill="{GOLD}"/>', f'<circle cx="40" cy="40" r="9" fill="#f5c86a"/>']
    elif index == 2:
        parts = [
            f'<path d="M 40 15 L 48 34 L 64 30 L 55 46 L 67 57 L 48 58 L 43 73 L 34 58 L 17 64 L 27 47 L 14 36 L 32 36 Z" fill="{ORANGE}"/>',
            f'<path d="M 40 30 L 40 72" fill="none" stroke="#8a4a20" stroke-width="3.5" stroke-linecap="round"/>',
            f'<path d="M 40 48 L 31 40 M 40 56 L 50 48" fill="none" stroke="#8a4a20" stroke-width="2.5" stroke-linecap="round"/>',
        ]
    else:
        spokes = "".join(
            f'<line x1="40" y1="40" x2="{40 + 30 * math.cos(math.radians(a)):.2f}" y2="{40 + 30 * math.sin(math.radians(a)):.2f}" stroke="{SNOW}" stroke-width="3" stroke-linecap="round"/>'
            + f'<line x1="{40 + 16 * math.cos(math.radians(a)):.2f}" y1="{40 + 16 * math.sin(math.radians(a)):.2f}" x2="{40 + 22 * math.cos(math.radians(a - 20)):.2f}" y2="{40 + 22 * math.sin(math.radians(a - 20)):.2f}" stroke="{SNOW}" stroke-width="2.5" stroke-linecap="round"/>'
            + f'<line x1="{40 + 16 * math.cos(math.radians(a)):.2f}" y1="{40 + 16 * math.sin(math.radians(a)):.2f}" x2="{40 + 22 * math.cos(math.radians(a + 20)):.2f}" y2="{40 + 22 * math.sin(math.radians(a + 20)):.2f}" stroke="{SNOW}" stroke-width="2.5" stroke-linecap="round"/>'
            for a in range(0, 360, 60)
        )
        parts = [spokes, f'<circle cx="40" cy="40" r="5" fill="{SNOW}"/>']
    return svg(160, 160, "".join(parts), 80, 80)


def generate_faces() -> None:
    for rank in range(1, 10):
        write(FACES / f"circle_{rank}.svg", circle_face(rank))
        write(FACES / f"bamboo_{rank}.svg", bamboo_face(rank))
        write(FACES / f"char_{rank}.svg", char_face(rank))
    for direction in ("e", "s", "w", "n"):
        write(FACES / f"wind_{direction}.svg", wind_face(direction))
    write(FACES / "dragon_red.svg", dragon_red())
    write(FACES / "dragon_green.svg", dragon_green())
    write(FACES / "dragon_white.svg", dragon_white())
    for index in range(4):
        write(FACES / f"flower_{index}.svg", flower_face(index))
        write(FACES / f"season_{index}.svg", season_face(index))


# ---------------------------------------------------------------------------
# UI icons
# ---------------------------------------------------------------------------

def icon(body: str) -> str:
    return svg(128, 128, body, 64, 64)


def generate_icons() -> None:
    write(UI / "icon_undo.svg", icon(
        f'<path d="M 20 34 C 20 19 34 12 46 19 L 50 23 M 50 23 L 39 23 M 50 23 L 50 12" fill="none" stroke="{CREAM}" stroke-width="5" stroke-linecap="round" stroke-linejoin="round"/>'
        f'<path d="M 16 42 L 16 30 L 28 30" fill="none" stroke="{CREAM}" stroke-width="5" stroke-linecap="round" stroke-linejoin="round"/>'
    ))
    write(UI / "icon_hint.svg", icon(
        f'<circle cx="32" cy="25" r="11" fill="none" stroke="{CREAM}" stroke-width="4.5"/>'
        f'<path d="M 27 38 L 37 38 M 28 44 L 36 44 M 31 50 L 33 50" stroke="{CREAM}" stroke-width="4.5" stroke-linecap="round"/>'
        f'<path d="M 32 6 L 32 1 M 12 25 L 7 25 M 57 25 L 52 25 M 18 11 L 14 7 M 46 11 L 50 7" stroke="{GOLD}" stroke-width="3.5" stroke-linecap="round"/>'
    ))
    write(UI / "icon_shuffle.svg", icon(
        f'<path d="M 10 20 H 22 L 42 44 H 54 M 10 44 H 22 L 42 20 H 54" fill="none" stroke="{CREAM}" stroke-width="4.5" stroke-linecap="round" stroke-linejoin="round"/>'
        f'<path d="M 48 14 L 56 20 L 48 26 M 48 38 L 56 44 L 48 50" fill="none" stroke="{GOLD}" stroke-width="4" stroke-linecap="round" stroke-linejoin="round"/>'
    ))
    write(UI / "icon_coin.svg", icon(
        f'<circle cx="32" cy="32" r="23" fill="{GOLD}"/>'
        f'<circle cx="32" cy="32" r="18" fill="none" stroke="#9c6f22" stroke-width="2.5"/>'
        + stroke_char("J", 24, 14, 34, "#6b4a14", 5.5)
    ))
    write(UI / "icon_settings.svg", icon(
        f'<circle cx="32" cy="32" r="12" fill="none" stroke="{CREAM}" stroke-width="4.5"/>'
        + "".join(
            f'<rect x="29.5" y="3" width="5" height="9" rx="1.5" fill="{CREAM}" transform="rotate({a} 32 32)"/>'
            for a in range(0, 360, 45)
        )
    ))
    write(UI / "icon_back.svg", icon(
        f'<path d="M 50 32 H 14 M 14 32 L 26 20 M 14 32 L 26 44" fill="none" stroke="{CREAM}" stroke-width="5" stroke-linecap="round" stroke-linejoin="round"/>'
    ))
    write(UI / "icon_pause.svg", icon(
        f'<rect x="18" y="12" width="9" height="40" rx="3" fill="{CREAM}"/>'
        f'<rect x="37" y="12" width="9" height="40" rx="3" fill="{CREAM}"/>'
    ))
    write(UI / "icon_play.svg", icon(
        f'<path d="M 22 12 L 54 32 L 22 52 Z" fill="{CREAM}"/>'
    ))
    write(UI / "icon_lock.svg", icon(
        f'<rect x="15" y="28" width="34" height="26" rx="6" fill="none" stroke="{CREAM}" stroke-width="4.5"/>'
        f'<path d="M 23 28 V 21 C 23 13 41 13 41 21 V 28" fill="none" stroke="{CREAM}" stroke-width="4.5" stroke-linecap="round"/>'
        f'<circle cx="32" cy="40" r="3.5" fill="{GOLD}"/>'
    ))
    write(UI / "icon_star.svg", icon(
        f'<path d="M 32 6 L 39.5 23.5 L 58 25.5 L 44 38.5 L 48 57 L 32 47 L 16 57 L 20 38.5 L 6 25.5 L 24.5 23.5 Z" fill="{GOLD}"/>'
    ))
    write(UI / "icon_store.svg", icon(
        f'<path d="M 12 24 H 52 L 48 56 H 16 Z" fill="none" stroke="{CREAM}" stroke-width="4.5" stroke-linejoin="round"/>'
        f'<path d="M 22 24 C 22 12 42 12 42 24" fill="none" stroke="{GOLD}" stroke-width="4.5" stroke-linecap="round"/>'
    ))
    write(UI / "icon_map.svg", icon(
        f'<path d="M 10 14 L 24 20 L 38 14 L 54 20 V 50 L 38 44 L 24 50 L 10 44 Z" fill="none" stroke="{CREAM}" stroke-width="4" stroke-linejoin="round"/>'
        f'<path d="M 24 20 V 50 M 38 14 V 44" stroke="{CREAM}" stroke-width="3" opacity="0.8"/>'
        f'<circle cx="40" cy="24" r="4" fill="{GOLD}"/>'
    ))
    write(UI / "icon_close.svg", icon(
        f'<path d="M 16 16 L 48 48 M 48 16 L 16 48" fill="none" stroke="{CREAM}" stroke-width="5" stroke-linecap="round"/>'
    ))
    write(UI / "icon_home.svg", icon(
        f'<path d="M 10 30 L 32 10 L 54 30 V 54 H 10 Z" fill="none" stroke="{CREAM}" stroke-width="4.5" stroke-linejoin="round"/>'
        f'<rect x="25" y="38" width="14" height="16" rx="3" fill="none" stroke="{GOLD}" stroke-width="3.5"/>'
    ))
    write(UI / "icon_help.svg", icon(
        f'<circle cx="32" cy="32" r="24" fill="none" stroke="{CREAM}" stroke-width="4.5"/>'
        + stroke_char("?", 20, 12, 28, "{CREAM}", 4.5)
    ))


# ---------------------------------------------------------------------------
# Backgrounds
# ---------------------------------------------------------------------------

def bg_warm() -> str:
    lines = []
    for x in range(-200, 1300, 120):
        lines.append(f'<path d="M {x} 0 L {x + 600} 1920" stroke="#d8c7a4" stroke-width="2" opacity="0.22"/>')
        lines.append(f'<path d="M {x} 1920 L {x + 600} 0" stroke="#d8c7a4" stroke-width="2" opacity="0.18"/>')
    body = f"""
    <defs>
      <linearGradient id="bg" x1="0" y1="0" x2="0" y2="1">
        <stop offset="0" stop-color="#fcf6e9"/>
        <stop offset="0.55" stop-color="#f6eedc"/>
        <stop offset="1" stop-color="#ecdcc0"/>
      </linearGradient>
    </defs>
    <rect width="1080" height="1920" fill="url(#bg)"/>
    <circle cx="540" cy="760" r="460" fill="#fff8e9" opacity="0.55"/>
    <circle cx="540" cy="760" r="360" fill="#ffffff" opacity="0.25"/>
    {''.join(lines)}
    <rect x="0" y="1680" width="1080" height="240" fill="#1d6b58" opacity="0.08"/>
    """
    return svg(1080, 1920, body)


def bg_bamboo() -> str:
    stalks = []
    for x in (110, 260, 820, 970):
        stalks.append(f'<rect x="{x}" y="0" width="24" height="1920" rx="12" fill="#5f9a6e" opacity="0.18"/>')
        for y in range(180, 1920, 260):
            stalks.append(f'<rect x="{x - 6}" y="{y}" width="36" height="12" rx="6" fill="#3f7752" opacity="0.16"/>')
    leaves = []
    for x, y, angle in [(150, 420, -35), (230, 660, 30), (850, 520, 35), (940, 820, -25), (200, 1220, 40), (900, 1360, -40)]:
        leaves.append(f'<ellipse cx="{x}" cy="{y}" rx="62" ry="16" fill="#3f7752" opacity="0.16" transform="rotate({angle} {x} {y})"/>')
    body = f"""
    <defs>
      <linearGradient id="bg" x1="0" y1="0" x2="0" y2="1">
        <stop offset="0" stop-color="#eff7eb"/>
        <stop offset="0.6" stop-color="#dfeedd"/>
        <stop offset="1" stop-color="#c6dcc5"/>
      </linearGradient>
    </defs>
    <rect width="1080" height="1920" fill="url(#bg)"/>
    <circle cx="540" cy="740" r="430" fill="#ffffff" opacity="0.28"/>
    {''.join(stalks)}
    {''.join(leaves)}
    <rect x="0" y="1720" width="1080" height="200" fill="#2f7d5c" opacity="0.08"/>
    """
    return svg(1080, 1920, body)


def bg_dusk() -> str:
    lanterns = []
    for x, y, r in [(170, 360, 16), (880, 300, 10), (760, 620, 8), (260, 700, 9), (920, 980, 12), (140, 1120, 7)]:
        lanterns.append(f'<circle cx="{x}" cy="{y}" r="{r * 2.4}" fill="#f0c46c" opacity="0.08"/>')
        lanterns.append(f'<circle cx="{x}" cy="{y}" r="{r}" fill="#f0c46c" opacity="0.8"/>')
        lanterns.append(f'<circle cx="{x}" cy="{y}" r="{max(3, r - 6)}" fill="#fff0c0" opacity="0.9"/>')
    waves = "".join(
        f'<path d="M -100 {y} Q 170 {y - 40} 440 {y} T 1180 {y}" fill="none" stroke="#3f8a74" stroke-width="4" opacity="0.16"/>'
        for y in (1420, 1500, 1580, 1660, 1740, 1820)
    )
    body = f"""
    <defs>
      <linearGradient id="bg" x1="0" y1="0" x2="0" y2="1">
        <stop offset="0" stop-color="#143f37"/>
        <stop offset="0.55" stop-color="#0e302a"/>
        <stop offset="1" stop-color="#081d1a"/>
      </linearGradient>
      <radialGradient id="moon" cx="0.5" cy="0.5" r="0.5">
        <stop offset="0" stop-color="#ffe9a8"/>
        <stop offset="0.65" stop-color="#f0c46c"/>
        <stop offset="1" stop-color="#f0c46c" stop-opacity="0"/>
      </radialGradient>
    </defs>
    <rect width="1080" height="1920" fill="url(#bg)"/>
    <circle cx="780" cy="430" r="210" fill="url(#moon)" opacity="0.35"/>
    <circle cx="780" cy="430" r="92" fill="#f7dfa2" opacity="0.9"/>
    <circle cx="750" cy="404" r="14" fill="#e5c47a" opacity="0.6"/>
    <circle cx="812" cy="452" r="20" fill="#e5c47a" opacity="0.5"/>
    {''.join(lanterns)}
    {waves}
    <rect x="0" y="1780" width="1080" height="140" fill="#061411" opacity="0.5"/>
    """
    return svg(1080, 1920, body)


def bg_sunrise() -> str:
    clouds = []
    for x, y, s in [(180, 560, 1.0), (820, 700, 0.8), (520, 940, 0.65), (160, 1220, 0.55)]:
        clouds.append(
            f'<g opacity="0.35"><ellipse cx="{x}" cy="{y}" rx="{110 * s:.1f}" ry="{34 * s:.1f}" fill="#ffffff"/>'
            f'<ellipse cx="{x + 70 * s:.1f}" cy="{y - 18 * s:.1f}" rx="{70 * s:.1f}" ry="{30 * s:.1f}" fill="#ffffff"/>'
            f'<ellipse cx="{x - 80 * s:.1f}" cy="{y + 6 * s:.1f}" rx="{60 * s:.1f}" ry="{24 * s:.1f}" fill="#ffffff"/></g>'
        )
    body = f"""
    <defs>
      <linearGradient id="bg" x1="0" y1="0" x2="0" y2="1">
        <stop offset="0" stop-color="#fdf0d8"/>
        <stop offset="0.45" stop-color="#f8d9b2"/>
        <stop offset="1" stop-color="#e9b18a"/>
      </linearGradient>
      <radialGradient id="sun" cx="0.5" cy="0.5" r="0.5">
        <stop offset="0" stop-color="#fff6cf"/>
        <stop offset="0.6" stop-color="#f8d27a"/>
        <stop offset="1" stop-color="#f8d27a" stop-opacity="0"/>
      </radialGradient>
    </defs>
    <rect width="1080" height="1920" fill="url(#bg)"/>
    <circle cx="540" cy="640" r="300" fill="url(#sun)" opacity="0.65"/>
    <circle cx="540" cy="640" r="130" fill="#ffe9a6" opacity="0.9"/>
    {''.join(clouds)}
    <path d="M 0 1580 Q 260 1480 540 1560 T 1080 1540 V 1920 H 0 Z" fill="#c97f5c" opacity="0.25"/>
    <path d="M 0 1700 Q 300 1600 620 1680 T 1080 1660 V 1920 H 0 Z" fill="#9d5c47" opacity="0.22"/>
    """
    return svg(1080, 1920, body)


def generate_backgrounds() -> None:
    write(BG / "bg_warm.svg", bg_warm())
    write(BG / "bg_bamboo.svg", bg_bamboo())
    write(BG / "bg_dusk.svg", bg_dusk())
    write(BG / "bg_sunrise.svg", bg_sunrise())


# ---------------------------------------------------------------------------
# App icon
# ---------------------------------------------------------------------------

def generate_app_icon() -> None:
    body = f"""
    <defs>
      <linearGradient id="bg" x1="0" y1="0" x2="1" y2="1">
        <stop offset="0" stop-color="#1d6b58"/>
        <stop offset="1" stop-color="#0b2a23"/>
      </linearGradient>
    </defs>
    <rect width="512" height="512" rx="112" fill="url(#bg)"/>
    <rect x="92" y="66" width="328" height="404" rx="54" fill="#071e18" opacity="0.55"/>
    <rect x="84" y="54" width="328" height="404" rx="54" fill="#efe3c8"/>
    <rect x="84" y="54" width="328" height="404" rx="54" fill="none" stroke="#1d6b58" stroke-width="14"/>
    <rect x="126" y="96" width="244" height="320" rx="28" fill="#fcf6e8"/>
    <circle cx="248" cy="238" r="72" fill="none" stroke="#b23a3a" stroke-width="18"/>
    <circle cx="248" cy="238" r="28" fill="#b23a3a"/>
    <path d="M 164 340 C 204 288 236 288 250 338 C 264 288 296 288 336 340" fill="none" stroke="#1d6b58" stroke-width="16" stroke-linecap="round"/>
    <circle cx="198" cy="138" r="11" fill="#d7a94b"/>
    <circle cx="298" cy="138" r="11" fill="#d7a94b"/>
    """
    write(ROOT / "icon.svg", svg(512, 512, body))


# ---------------------------------------------------------------------------
# Audio
# ---------------------------------------------------------------------------

RATE = 44100


def envelope(i: int, count: int, attack: float = 0.01, release: float = 0.2) -> float:
    t = i / RATE
    total = count / RATE
    if t < attack:
        return t / attack
    if t > total - release:
        return max(0.0, (total - t) / release)
    return 1.0


def tone(freq: float, seconds: float, volume: float = 0.35, wave_type: str = "sine", decay: float = 1.0) -> list[float]:
    count = int(RATE * seconds)
    data = []
    for i in range(count):
        t = i / RATE
        env = envelope(i, count, 0.006, seconds * 0.55) ** decay
        if wave_type == "sine":
            value = math.sin(2 * math.pi * freq * t)
        elif wave_type == "triangle":
            value = 2.0 * abs(2.0 * ((freq * t) % 1.0) - 1.0) - 1.0
        elif wave_type == "square":
            value = 1.0 if math.sin(2 * math.pi * freq * t) >= 0 else -1.0
        else:
            value = math.sin(2 * math.pi * freq * t)
        data.append(value * volume * env)
    return data


def mix(*tracks: list[float]) -> list[float]:
    length = max((len(t) for t in tracks), default=0)
    out = [0.0] * length
    for track in tracks:
        for i, value in enumerate(track):
            out[i] += value
    return out


def pad(data: list[float], seconds: float) -> list[float]:
    extra = int(RATE * seconds)
    return data + [0.0] * extra


def write_wav(path: Path, data: list[float]) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    peak = max((abs(v) for v in data), default=1.0)
    scale = 0.85 / peak if peak > 0.85 else 1.0
    with wave.open(str(path), "wb") as handle:
        handle.setnchannels(1)
        handle.setsampwidth(2)
        handle.setframerate(RATE)
        frames = bytearray()
        for value in data:
            sample = int(max(-1.0, min(1.0, value * scale)) * 32767)
            frames += struct.pack("<h", sample)
        handle.writeframes(bytes(frames))


def note(name: str) -> float:
    names = {"C": 0, "C#": 1, "D": 2, "D#": 3, "E": 4, "F": 5, "F#": 6, "G": 7, "G#": 8, "A": 9, "A#": 10, "B": 11}
    pitch, octave = name[:-1], int(name[-1])
    return 440.0 * (2 ** ((names[pitch] + (octave - 4) * 12 - 9) / 12.0))


def generate_audio() -> None:
    write_wav(SFX / "click.wav", tone(920, 0.045, 0.25, "sine", 2.0))
    write_wav(SFX / "select.wav", mix(tone(660, 0.07, 0.22), tone(990, 0.07, 0.12)))
    write_wav(SFX / "match.wav", pad(mix(
        tone(note("E5"), 0.18, 0.26),
        tone(note("A5"), 0.26, 0.2),
        tone(note("C6"), 0.3, 0.1),
    ), 0.03))
    write_wav(SFX / "invalid.wav", mix(tone(180, 0.16, 0.24, "triangle", 1.5), tone(140, 0.16, 0.18, "sine", 1.5)))
    noise = []
    rng_state = 123456789
    for i in range(int(RATE * 0.35)):
        rng_state = (1103515245 * rng_state + 12345) & 0x7FFFFFFF
        value = ((rng_state / 0x7FFFFFFF) * 2.0 - 1.0) * 0.18
        env = (1.0 - i / (RATE * 0.35)) ** 1.4
        noise.append(value * env)
    write_wav(SFX / "shuffle.wav", noise)
    write_wav(SFX / "coin.wav", pad(mix(
        tone(note("A5"), 0.12, 0.18),
        tone(note("E6"), 0.3, 0.14),
    ), 0.02))
    write_wav(SFX / "win.wav", pad(mix(
        tone(note("C5"), 0.35, 0.2),
        tone(note("E5"), 0.45, 0.16),
        tone(note("G5"), 0.55, 0.14),
        tone(note("C6"), 0.8, 0.12),
    ), 0.1))

    # A calm 16-second ambient loop: Cmaj7, Am7, Fmaj7, G6 pads with sparse plucks.
    chords = [
        ["C4", "E4", "G4", "B4"],
        ["A3", "C4", "E4", "G4"],
        ["F3", "A3", "C4", "E4"],
        ["G3", "B3", "D4", "E4"],
    ]
    duration = 4.0
    total_samples = int(RATE * duration * len(chords))
    pad_track = [0.0] * total_samples
    pluck_track = [0.0] * total_samples
    for chord_index, chord in enumerate(chords):
        start = int(RATE * duration * chord_index)
        for voice_index, name in enumerate(chord):
            freq = note(name)
            count = int(RATE * duration)
            for i in range(count):
                t = i / RATE
                env = math.sin(math.pi * min(1.0, t / 1.0)) ** 0.6
                fade = min(1.0, t / 0.7, (duration - t) / 0.7)
                value = (
                    math.sin(2 * math.pi * freq * t)
                    + 0.35 * math.sin(2 * math.pi * freq * 2 * t)
                    + 0.12 * math.sin(2 * math.pi * freq * 0.5 * t)
                ) * 0.045 * env * max(0.0, fade)
                pad_track[start + i] += value
        melody = chord[chord_index % len(chord)]
        for step in range(2):
            start_note = start + int(RATE * (0.8 + step * 1.8))
            freq = note(melody) * (2 if step == 1 else 1)
            for i in range(int(RATE * 1.2)):
                t = i / RATE
                env = math.exp(-4.0 * t)
                value = (math.sin(2 * math.pi * freq * t) + 0.4 * math.sin(2 * math.pi * freq * 2 * t)) * 0.035 * env
                if start_note + i < total_samples:
                    pluck_track[start_note + i] += value
    music = [a + b for a, b in zip(pad_track, pluck_track)]
    # Gentle 80 ms fades at the loop boundary.
    fade_samples = int(RATE * 0.08)
    for i in range(fade_samples):
        gain = i / fade_samples
        music[i] *= gain
        music[-(i + 1)] *= gain
    write_wav(MUSIC / "ambient.wav", music)


def main() -> None:
    for theme in THEMES:
        write(TILES / f"tile_base_{theme}.svg", tile_base(theme))
    generate_faces()
    generate_icons()
    generate_backgrounds()
    generate_app_icon()
    generate_audio()
    print(f"tile faces: {len(list(FACES.glob('*.svg')))}")
    print(f"ui icons:   {len(list(UI.glob('*.svg')))}")
    print(f"backgrounds:{len(list(BG.glob('*.svg')))}")
    print(f"audio files:{len(list(SFX.glob('*.wav'))) + len(list(MUSIC.glob('*.wav')))}")


if __name__ == "__main__":
    main()
