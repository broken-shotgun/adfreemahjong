#!/usr/bin/env python3
"""Generate the complete art set for Mahjong Jackpot Solitaire.

All art is original vector work. Tile faces are composed from simple shapes so
the set stays crisp at any resolution and needs no external font or license.
"""

from __future__ import annotations

import math
import struct
import sys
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

# Vegas vault palette used by the casino tile bases and backgrounds.
ANTIQUE_GOLD = "#c69c3a"
BRIGHT_GOLD = "#ffd75e"
CHAMPAGNE = "#f4e3b2"
EMERALD = "#0d5c43"
RUBY = "#a30f27"
SAPPHIRE = "#3d7bff"
VIOLET = "#a855f7"
HOT_PINK = "#ff61ad"
NEAR_BLACK = "#0b0812"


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
    # Originals, retuned toward dark gold while keeping their preview identities.
    "ivory": {"body": "#d8c49a", "face": "#fff8e8", "edge": "#0d5c43", "shadow": NEAR_BLACK, "gold": ANTIQUE_GOLD},
    "jade": {"body": "#8fc4ab", "face": "#f4fbf3", "edge": EMERALD, "shadow": "#0b1f19", "gold": ANTIQUE_GOLD},
    "slate": {"body": "#b6c4cf", "face": "#f4f8fd", "edge": "#35556b", "shadow": "#0b131d", "gold": "#cbb46f"},
    "porcelain": {"body": "#dbe9f3", "face": "#fbfdff", "edge": "#3d6fa8", "shadow": "#0b1728", "gold": ANTIQUE_GOLD},
    # Common
    "bronze": {"body": "#a76d3a", "face": "#f6e9d2", "edge": "#5b351f", "shadow": NEAR_BLACK, "gold": ANTIQUE_GOLD},
    "walnut": {"body": "#6b4328", "face": "#f2e6cf", "edge": "#332015", "shadow": NEAR_BLACK, "gold": ANTIQUE_GOLD},
    "chalk": {"body": "#d8d2c2", "face": "#fffdf5", "edge": "#4a463c", "shadow": NEAR_BLACK, "gold": ANTIQUE_GOLD},
    "steel": {"body": "#8796a6", "face": "#f3f7fb", "edge": "#354253", "shadow": NEAR_BLACK, "gold": ANTIQUE_GOLD},
    # Uncommon
    "emerald": {"body": EMERALD, "face": "#f2f8ee", "edge": "#063d2d", "shadow": NEAR_BLACK, "gold": ANTIQUE_GOLD},
    "ruby": {"body": RUBY, "face": "#fbede8", "edge": "#5c0918", "shadow": NEAR_BLACK, "gold": ANTIQUE_GOLD},
    "sapphire": {"body": SAPPHIRE, "face": "#eff5ff", "edge": "#1d3e9c", "shadow": NEAR_BLACK, "gold": ANTIQUE_GOLD},
    # Rare
    "diamond": {"body": "#c4d7e3", "face": "#f7fcff", "edge": "#55788f", "shadow": NEAR_BLACK, "gold": CHAMPAGNE},
    "champagne": {"body": "#e3cfa0", "face": "#fff8df", "edge": "#8a6f35", "shadow": NEAR_BLACK, "gold": CHAMPAGNE},
    "midnight": {"body": "#202044", "face": "#eef0ff", "edge": "#10102a", "shadow": NEAR_BLACK, "gold": BRIGHT_GOLD},
    # Epic
    "platinum": {"body": "#d8dade", "face": "#fbfcff", "edge": "#5c6068", "shadow": NEAR_BLACK, "gold": BRIGHT_GOLD},
    "neon": {"body": "#40174f", "face": "#fff1fb", "edge": VIOLET, "shadow": NEAR_BLACK, "gold": HOT_PINK},
    # Legendary
    "royalflush": {"body": "#2b0a1f", "face": "#fff6d8", "edge": "#7d1e3c", "shadow": NEAR_BLACK, "gold": BRIGHT_GOLD},
}


def tile_base(theme: str) -> str:
    c = THEMES[theme]
    body = f"""
    <rect x="7" y="11" width="108" height="147" rx="15" fill="{c['shadow']}" opacity="0.52"/>
    <rect x="3" y="4" width="112" height="148" rx="16" fill="{c['edge']}"/>
    <rect x="7" y="0" width="108" height="144" rx="14" fill="{c['body']}"/>
    <rect x="10" y="3" width="102" height="138" rx="12" fill="none" stroke="{c['gold']}" stroke-width="1.1" opacity="0.38"/>
    <rect x="13" y="7" width="96" height="128" rx="10" fill="{c['face']}"/>
    <rect x="16" y="10" width="90" height="122" rx="8" fill="none" stroke="{c['gold']}" stroke-width="1.4" opacity="0.52"/>
    <path d="M 18 18 Q 18 12 26 12 L 94 12" fill="none" stroke="#ffffff" stroke-width="2.5" opacity="0.55" stroke-linecap="round"/>
    <path d="M 102 130 Q 102 136 94 136 L 26 136" fill="none" stroke="{c['gold']}" stroke-width="1.6" opacity="0.3" stroke-linecap="round"/>
    <circle cx="19" cy="19" r="1.7" fill="{c['gold']}" opacity="0.5"/>
    <circle cx="101" cy="19" r="1.7" fill="{c['gold']}" opacity="0.5"/>
    <circle cx="19" cy="129" r="1.7" fill="{c['gold']}" opacity="0.5"/>
    <circle cx="101" cy="129" r="1.7" fill="{c['gold']}" opacity="0.5"/>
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

def bg_vignette(accent: str = ANTIQUE_GOLD, opacity: float = 0.24) -> str:
    return f"""
    <rect x="0" y="0" width="1080" height="1920" fill="none" stroke="{accent}" stroke-width="6" opacity="{opacity:.2f}"/>
    <rect x="28" y="28" width="1024" height="1864" rx="30" fill="none" stroke="{accent}" stroke-width="2" opacity="{opacity * 0.65:.2f}"/>
    <path d="M 28 132 H 1052 M 28 1788 H 1052" fill="none" stroke="{accent}" stroke-width="2" opacity="{opacity * 0.45:.2f}"/>
    """


def bg_sparks(color: str, points: list[tuple[float, float, float]]) -> str:
    return "".join(
        f'<path d="M {x:.1f} {y - r:.1f} L {x + r * 0.35:.1f} {y:.1f} '
        f'L {x:.1f} {y + r:.1f} L {x - r * 0.35:.1f} {y:.1f} Z" '
        f'fill="{color}" opacity="0.55"/>'
        for x, y, r in points
    )


def annular_wedge(cx: float, cy: float, r_in: float, r_out: float, start_deg: float, end_deg: float, fill: str) -> str:
    a1 = math.radians(start_deg)
    a2 = math.radians(end_deg)
    x1 = cx + r_out * math.cos(a1)
    y1 = cy + r_out * math.sin(a1)
    x2 = cx + r_out * math.cos(a2)
    y2 = cy + r_out * math.sin(a2)
    x3 = cx + r_in * math.cos(a2)
    y3 = cy + r_in * math.sin(a2)
    x4 = cx + r_in * math.cos(a1)
    y4 = cy + r_in * math.sin(a1)
    return (
        f'<path d="M {x1:.2f} {y1:.2f} A {r_out:.2f} {r_out:.2f} 0 0 1 {x2:.2f} {y2:.2f} '
        f'L {x3:.2f} {y3:.2f} A {r_in:.2f} {r_in:.2f} 0 0 0 {x4:.2f} {y4:.2f} Z" fill="{fill}"/>'
    )


def bg_warm() -> str:
    lines = []
    for x in range(-200, 1300, 120):
        lines.append(f'<path d="M {x} 0 L {x + 600} 1920" stroke="{ANTIQUE_GOLD}" stroke-width="2" opacity="0.14"/>')
        lines.append(f'<path d="M {x} 1920 L {x + 600} 0" stroke="{CHAMPAGNE}" stroke-width="2" opacity="0.1"/>')
    body = f"""
    <defs>
      <linearGradient id="bg" x1="0" y1="0" x2="0" y2="1">
        <stop offset="0" stop-color="#2a1c12"/>
        <stop offset="0.55" stop-color="#160f0b"/>
        <stop offset="1" stop-color="{NEAR_BLACK}"/>
      </linearGradient>
      <radialGradient id="warmGlow" cx="0.5" cy="0.5" r="0.5">
        <stop offset="0" stop-color="{CHAMPAGNE}" stop-opacity="0.6"/>
        <stop offset="0.6" stop-color="{ANTIQUE_GOLD}" stop-opacity="0.22"/>
        <stop offset="1" stop-color="{ANTIQUE_GOLD}" stop-opacity="0"/>
      </radialGradient>
    </defs>
    <rect width="1080" height="1920" fill="url(#bg)"/>
    <circle cx="540" cy="760" r="520" fill="url(#warmGlow)"/>
    <circle cx="540" cy="760" r="350" fill="{ANTIQUE_GOLD}" opacity="0.08"/>
    {''.join(lines)}
    <rect x="0" y="1680" width="1080" height="240" fill="{EMERALD}" opacity="0.22"/>
    {bg_vignette(ANTIQUE_GOLD, 0.3)}
    """
    return svg(1080, 1920, body)


def bg_bamboo() -> str:
    stalks = []
    for x in (110, 260, 820, 970):
        stalks.append(f'<rect x="{x}" y="0" width="24" height="1920" rx="12" fill="#57b184" opacity="0.22"/>')
        for y in range(180, 1920, 260):
            stalks.append(f'<rect x="{x - 6}" y="{y}" width="36" height="12" rx="6" fill="{ANTIQUE_GOLD}" opacity="0.16"/>')
    leaves = []
    for x, y, angle in [(150, 420, -35), (230, 660, 30), (850, 520, 35), (940, 820, -25), (200, 1220, 40), (900, 1360, -40)]:
        leaves.append(f'<ellipse cx="{x}" cy="{y}" rx="62" ry="16" fill="{EMERALD}" opacity="0.34" transform="rotate({angle} {x} {y})"/>')
    body = f"""
    <defs>
      <linearGradient id="bg" x1="0" y1="0" x2="0" y2="1">
        <stop offset="0" stop-color="#123d33"/>
        <stop offset="0.6" stop-color="#0a2a23"/>
        <stop offset="1" stop-color="{NEAR_BLACK}"/>
      </linearGradient>
      <radialGradient id="bambooGlow" cx="0.5" cy="0.5" r="0.5">
        <stop offset="0" stop-color="{CHAMPAGNE}" stop-opacity="0.18"/>
        <stop offset="1" stop-color="{CHAMPAGNE}" stop-opacity="0"/>
      </radialGradient>
    </defs>
    <rect width="1080" height="1920" fill="url(#bg)"/>
    <circle cx="540" cy="740" r="480" fill="url(#bambooGlow)"/>
    {''.join(stalks)}
    {''.join(leaves)}
    <rect x="0" y="1720" width="1080" height="200" fill="{EMERALD}" opacity="0.32"/>
    {bg_vignette(ANTIQUE_GOLD, 0.24)}
    """
    return svg(1080, 1920, body)


def bg_dusk() -> str:
    lanterns = []
    for x, y, r in [(170, 360, 16), (880, 300, 10), (760, 620, 8), (260, 700, 9), (920, 980, 12), (140, 1120, 7)]:
        lanterns.append(f'<circle cx="{x}" cy="{y}" r="{r * 2.4}" fill="{ANTIQUE_GOLD}" opacity="0.09"/>')
        lanterns.append(f'<circle cx="{x}" cy="{y}" r="{r}" fill="{BRIGHT_GOLD}" opacity="0.82"/>')
        lanterns.append(f'<circle cx="{x}" cy="{y}" r="{max(3, r - 6)}" fill="{CHAMPAGNE}" opacity="0.92"/>')
    waves = "".join(
        f'<path d="M -100 {y} Q 170 {y - 40} 440 {y} T 1180 {y}" fill="none" stroke="{ANTIQUE_GOLD}" stroke-width="4" opacity="0.16"/>'
        for y in (1420, 1500, 1580, 1660, 1740, 1820)
    )
    body = f"""
    <defs>
      <linearGradient id="bg" x1="0" y1="0" x2="0" y2="1">
        <stop offset="0" stop-color="#30200f"/>
        <stop offset="0.55" stop-color="#17110d"/>
        <stop offset="1" stop-color="{NEAR_BLACK}"/>
      </linearGradient>
      <radialGradient id="moon" cx="0.5" cy="0.5" r="0.5">
        <stop offset="0" stop-color="{CHAMPAGNE}"/>
        <stop offset="0.65" stop-color="{ANTIQUE_GOLD}"/>
        <stop offset="1" stop-color="{ANTIQUE_GOLD}" stop-opacity="0"/>
      </radialGradient>
    </defs>
    <rect width="1080" height="1920" fill="url(#bg)"/>
    <circle cx="780" cy="430" r="210" fill="url(#moon)" opacity="0.38"/>
    <circle cx="780" cy="430" r="92" fill="{BRIGHT_GOLD}" opacity="0.88"/>
    <circle cx="750" cy="404" r="14" fill="{ANTIQUE_GOLD}" opacity="0.6"/>
    <circle cx="812" cy="452" r="20" fill="{ANTIQUE_GOLD}" opacity="0.5"/>
    {''.join(lanterns)}
    {waves}
    <rect x="0" y="1780" width="1080" height="140" fill="{NEAR_BLACK}" opacity="0.65"/>
    {bg_vignette(ANTIQUE_GOLD, 0.26)}
    """
    return svg(1080, 1920, body)


def bg_sunrise() -> str:
    clouds = []
    for x, y, s in [(180, 560, 1.0), (820, 700, 0.8), (520, 940, 0.65), (160, 1220, 0.55)]:
        clouds.append(
            f'<g opacity="0.18"><ellipse cx="{x}" cy="{y}" rx="{110 * s:.1f}" ry="{34 * s:.1f}" fill="{CHAMPAGNE}"/>'
            f'<ellipse cx="{x + 70 * s:.1f}" cy="{y - 18 * s:.1f}" rx="{70 * s:.1f}" ry="{30 * s:.1f}" fill="{CHAMPAGNE}"/>'
            f'<ellipse cx="{x - 80 * s:.1f}" cy="{y + 6 * s:.1f}" rx="{60 * s:.1f}" ry="{24 * s:.1f}" fill="{CHAMPAGNE}"/></g>'
        )
    body = f"""
    <defs>
      <linearGradient id="bg" x1="0" y1="0" x2="0" y2="1">
        <stop offset="0" stop-color="#44260f"/>
        <stop offset="0.45" stop-color="#27150e"/>
        <stop offset="1" stop-color="{NEAR_BLACK}"/>
      </linearGradient>
      <radialGradient id="sun" cx="0.5" cy="0.5" r="0.5">
        <stop offset="0" stop-color="{CHAMPAGNE}"/>
        <stop offset="0.6" stop-color="{BRIGHT_GOLD}"/>
        <stop offset="1" stop-color="{BRIGHT_GOLD}" stop-opacity="0"/>
      </radialGradient>
    </defs>
    <rect width="1080" height="1920" fill="url(#bg)"/>
    <circle cx="540" cy="640" r="320" fill="url(#sun)" opacity="0.68"/>
    <circle cx="540" cy="640" r="130" fill="{BRIGHT_GOLD}" opacity="0.92"/>
    {''.join(clouds)}
    <path d="M 0 1580 Q 260 1480 540 1560 T 1080 1540 V 1920 H 0 Z" fill="{RUBY}" opacity="0.28"/>
    <path d="M 0 1700 Q 300 1600 620 1680 T 1080 1660 V 1920 H 0 Z" fill="{ANTIQUE_GOLD}" opacity="0.24"/>
    {bg_vignette(BRIGHT_GOLD, 0.28)}
    """
    return svg(1080, 1920, body)


def bg_velvet() -> str:
    folds = []
    for i, x in enumerate(range(-60, 1140, 120)):
        shade = (RUBY, "#6b0a1d", "#3a0612")[i % 3]
        folds.append(
            f'<path d="M {x} 0 C {x + 34} 520 {x - 34} 1320 {x + 12} 1920 '
            f'L {x + 120} 1920 C {x + 86} 1320 {x + 150} 520 {x + 116} 0 Z" '
            f'fill="{shade}" opacity="0.92"/>'
        )
        folds.append(
            f'<path d="M {x + 60} 40 C {x + 26} 560 {x + 92} 1280 {x + 56} 1880" '
            f'fill="none" stroke="{ANTIQUE_GOLD}" stroke-width="3" opacity="0.2"/>'
        )
    valance = "M 0 0 H 1080 V 150 " + " ".join(
        f"Q {x + 90} 240 {x} 150" for x in reversed(range(0, 1080, 180))
    ) + " V 0 Z"
    body = f"""
    <defs>
      <linearGradient id="bg" x1="0" y1="0" x2="0" y2="1">
        <stop offset="0" stop-color="#240610"/>
        <stop offset="0.55" stop-color="#14040a"/>
        <stop offset="1" stop-color="{NEAR_BLACK}"/>
      </linearGradient>
      <radialGradient id="velvetGlow" cx="0.5" cy="0.5" r="0.5">
        <stop offset="0" stop-color="{CHAMPAGNE}" stop-opacity="0.42"/>
        <stop offset="0.6" stop-color="{ANTIQUE_GOLD}" stop-opacity="0.14"/>
        <stop offset="1" stop-color="{ANTIQUE_GOLD}" stop-opacity="0"/>
      </radialGradient>
    </defs>
    <rect width="1080" height="1920" fill="url(#bg)"/>
    <ellipse cx="540" cy="820" rx="340" ry="640" fill="url(#velvetGlow)" opacity="0.75"/>
    {''.join(folds)}
    <path d="M 0 0 H 360 C 320 560 350 1240 260 1920 H 0 Z" fill="#3a0612" opacity="0.72"/>
    <path d="M 1080 0 H 720 C 760 560 730 1240 820 1920 H 1080 Z" fill="#3a0612" opacity="0.72"/>
    <path d="{valance}" fill="#5c0918" opacity="0.96"/>
    <path d="{valance}" fill="none" stroke="{ANTIQUE_GOLD}" stroke-width="4" opacity="0.7"/>
    {bg_sparks(CHAMPAGNE, [(540, 300, 18), (450, 460, 10), (630, 520, 12), (540, 1180, 14)])}
    {bg_vignette(ANTIQUE_GOLD, 0.3)}
    """
    return svg(1080, 1920, body)


def bg_felt() -> str:
    speckles = []
    for i in range(110):
        x = (i * 137) % 1080
        y = (i * 311) % 1920
        r = 1.0 + (i % 3) * 0.7
        speckles.append(f'<circle cx="{x}" cy="{y}" r="{r:.1f}" fill="{CHAMPAGNE}" opacity="0.06"/>')
    nap = "".join(
        f'<line x1="540" y1="860" x2="{540 + 420 * math.cos(math.radians(a)):.1f}" '
        f'y2="{860 + 590 * math.sin(math.radians(a)):.1f}" stroke="{CHAMPAGNE}" stroke-width="2" opacity="0.05"/>'
        for a in range(0, 360, 15)
    )
    body = f"""
    <defs>
      <linearGradient id="bg" x1="0" y1="0" x2="0" y2="1">
        <stop offset="0" stop-color="#0d5c43"/>
        <stop offset="0.6" stop-color="#083b2f"/>
        <stop offset="1" stop-color="{NEAR_BLACK}"/>
      </linearGradient>
      <radialGradient id="feltGlow" cx="0.5" cy="0.5" r="0.5">
        <stop offset="0" stop-color="{CHAMPAGNE}" stop-opacity="0.14"/>
        <stop offset="1" stop-color="{CHAMPAGNE}" stop-opacity="0"/>
      </radialGradient>
    </defs>
    <rect width="1080" height="1920" fill="url(#bg)"/>
    <ellipse cx="540" cy="860" rx="470" ry="650" fill="#0d5c43" opacity="0.72"/>
    <ellipse cx="540" cy="860" rx="470" ry="650" fill="url(#feltGlow)"/>
    {nap}
    {''.join(speckles)}
    <ellipse cx="540" cy="860" rx="470" ry="650" fill="none" stroke="{ANTIQUE_GOLD}" stroke-width="7" opacity="0.58"/>
    <ellipse cx="540" cy="860" rx="438" ry="616" fill="none" stroke="{CHAMPAGNE}" stroke-width="2.5" stroke-dasharray="18 14" opacity="0.4"/>
    <ellipse cx="540" cy="860" rx="300" ry="430" fill="none" stroke="{ANTIQUE_GOLD}" stroke-width="2" opacity="0.22"/>
    <rect x="0" y="1720" width="1080" height="200" fill="{NEAR_BLACK}" opacity="0.45"/>
    {bg_vignette(ANTIQUE_GOLD, 0.26)}
    """
    return svg(1080, 1920, body)


def bg_chrome() -> str:
    panels = []
    for x in range(40, 1080, 160):
        panels.append(f'<rect x="{x}" y="90" width="120" height="1740" rx="10" fill="url(#panel)" opacity="0.55"/>')
        panels.append(f'<line x1="{x + 60}" y1="90" x2="{x + 60}" y2="1830" stroke="#ffffff" stroke-width="2" opacity="0.12"/>')
    reflections = "".join(
        f'<rect x="{x}" y="1580" width="22" height="340" rx="11" fill="{CHAMPAGNE}" opacity="0.08"/>'
        for x in range(80, 1040, 120)
    )
    body = f"""
    <defs>
      <linearGradient id="bg" x1="0" y1="0" x2="0" y2="1">
        <stop offset="0" stop-color="#1b1f24"/>
        <stop offset="0.55" stop-color="#0e1116"/>
        <stop offset="1" stop-color="{NEAR_BLACK}"/>
      </linearGradient>
      <linearGradient id="panel" x1="0" y1="0" x2="1" y2="0">
        <stop offset="0" stop-color="#12161b"/>
        <stop offset="0.25" stop-color="#5b6874"/>
        <stop offset="0.5" stop-color="#1b2229"/>
        <stop offset="0.75" stop-color="#83909b"/>
        <stop offset="1" stop-color="#0e1216"/>
      </linearGradient>
      <linearGradient id="goldLine" x1="0" y1="0" x2="1" y2="0">
        <stop offset="0" stop-color="{ANTIQUE_GOLD}"/>
        <stop offset="0.5" stop-color="{BRIGHT_GOLD}"/>
        <stop offset="1" stop-color="{ANTIQUE_GOLD}"/>
      </linearGradient>
    </defs>
    <rect width="1080" height="1920" fill="url(#bg)"/>
    {''.join(panels)}
    <rect x="0" y="250" width="1080" height="10" fill="url(#goldLine)" opacity="0.65"/>
    <rect x="0" y="1560" width="1080" height="12" fill="url(#goldLine)" opacity="0.6"/>
    <path d="M 250 780 A 290 290 0 0 1 830 780 V 1300 H 250 Z" fill="#080a0e" opacity="0.82"/>
    <path d="M 250 780 A 290 290 0 0 1 830 780 V 1300 H 250 Z" fill="none" stroke="url(#goldLine)" stroke-width="6" opacity="0.8"/>
    <path d="M 330 1300 V 900 A 210 210 0 0 1 750 900 V 1300" fill="none" stroke="{CHAMPAGNE}" stroke-width="2" opacity="0.3"/>
    {reflections}
    {bg_sparks(BRIGHT_GOLD, [(160, 430, 10), (920, 470, 12), (540, 1320, 14)])}
    {bg_vignette(BRIGHT_GOLD, 0.24)}
    """
    return svg(1080, 1920, body)


def bg_marquee() -> str:
    bulbs = []
    for x in range(120, 961, 70):
        for y in (150, 1770):
            color = BRIGHT_GOLD if ((x + y) // 70) % 2 == 0 else CHAMPAGNE
            bulbs.append(f'<circle cx="{x}" cy="{y}" r="30" fill="{color}" opacity="0.1"/>')
            bulbs.append(f'<circle cx="{x}" cy="{y}" r="12" fill="{color}" opacity="0.88"/>')
            bulbs.append(f'<circle cx="{x - 3}" cy="{y - 3}" r="4" fill="#ffffff" opacity="0.9"/>')
    for y in range(220, 1701, 70):
        for x in (90, 990):
            color = BRIGHT_GOLD if ((x + y) // 70) % 2 == 0 else CHAMPAGNE
            bulbs.append(f'<circle cx="{x}" cy="{y}" r="30" fill="{color}" opacity="0.1"/>')
            bulbs.append(f'<circle cx="{x}" cy="{y}" r="12" fill="{color}" opacity="0.88"/>')
            bulbs.append(f'<circle cx="{x - 3}" cy="{y - 3}" r="4" fill="#ffffff" opacity="0.9"/>')
    body = f"""
    <defs>
      <linearGradient id="bg" x1="0" y1="0" x2="0" y2="1">
        <stop offset="0" stop-color="#1a1020"/>
        <stop offset="0.55" stop-color="#0f0a16"/>
        <stop offset="1" stop-color="{NEAR_BLACK}"/>
      </linearGradient>
      <radialGradient id="marqueeGlow" cx="0.5" cy="0.5" r="0.5">
        <stop offset="0" stop-color="{BRIGHT_GOLD}" stop-opacity="0.22"/>
        <stop offset="1" stop-color="{BRIGHT_GOLD}" stop-opacity="0"/>
      </radialGradient>
    </defs>
    <rect width="1080" height="1920" fill="url(#bg)"/>
    <circle cx="540" cy="960" r="700" fill="url(#marqueeGlow)"/>
    <rect x="150" y="260" width="780" height="1400" rx="60" fill="{NEAR_BLACK}" opacity="0.72"/>
    <rect x="150" y="260" width="780" height="1400" rx="60" fill="none" stroke="{ANTIQUE_GOLD}" stroke-width="6" opacity="0.75"/>
    <rect x="190" y="300" width="700" height="1320" rx="44" fill="none" stroke="{CHAMPAGNE}" stroke-width="2" opacity="0.35"/>
    <path d="M 540 620 L 610 760 L 540 900 L 470 760 Z" fill="none" stroke="{BRIGHT_GOLD}" stroke-width="4" opacity="0.45"/>
    <circle cx="540" cy="760" r="46" fill="none" stroke="{BRIGHT_GOLD}" stroke-width="3" opacity="0.5"/>
    {''.join(bulbs)}
    {bg_vignette(BRIGHT_GOLD, 0.28)}
    """
    return svg(1080, 1920, body)


def bg_roulette() -> str:
    cx, cy, r_out, r_in = 540, 760, 430, 120
    colors = (EMERALD, NEAR_BLACK, RUBY, "#073b2f")
    wedges = [
        annular_wedge(cx, cy, r_in, r_out, i * 15, i * 15 + 15, colors[i % len(colors)])
        for i in range(24)
    ]
    spokes = "".join(
        f'<line x1="{cx + r_in * math.cos(math.radians(a)):.1f}" y1="{cy + r_in * math.sin(math.radians(a)):.1f}" '
        f'x2="{cx + r_out * math.cos(math.radians(a)):.1f}" y2="{cy + r_out * math.sin(math.radians(a)):.1f}" '
        f'stroke="{ANTIQUE_GOLD}" stroke-width="2" opacity="0.45"/>'
        for a in range(0, 360, 15)
    )
    pockets = "".join(
        f'<circle cx="{cx + (r_out - 28) * math.cos(math.radians(a)):.1f}" '
        f'cy="{cy + (r_out - 28) * math.sin(math.radians(a)):.1f}" r="7" fill="{CHAMPAGNE}" opacity="0.55"/>'
        for a in range(7, 360, 15)
    )
    body = f"""
    <defs>
      <linearGradient id="bg" x1="0" y1="0" x2="0" y2="1">
        <stop offset="0" stop-color="#0c1f19"/>
        <stop offset="0.6" stop-color="#081a15"/>
        <stop offset="1" stop-color="{NEAR_BLACK}"/>
      </linearGradient>
      <radialGradient id="wheelGlow" cx="0.5" cy="0.5" r="0.5">
        <stop offset="0" stop-color="{CHAMPAGNE}" stop-opacity="0.2"/>
        <stop offset="1" stop-color="{CHAMPAGNE}" stop-opacity="0"/>
      </radialGradient>
    </defs>
    <rect width="1080" height="1920" fill="url(#bg)"/>
    <rect x="0" y="1380" width="1080" height="540" fill="{EMERALD}" opacity="0.26"/>
    <circle cx="{cx}" cy="{cy}" r="470" fill="url(#wheelGlow)"/>
    <ellipse cx="{cx}" cy="{cy + 34}" rx="450" ry="450" fill="{NEAR_BLACK}" opacity="0.55"/>
    <circle cx="{cx}" cy="{cy}" r="{r_out + 16}" fill="#17130d" stroke="{ANTIQUE_GOLD}" stroke-width="6"/>
    <circle cx="{cx}" cy="{cy}" r="{r_out}" fill="{ANTIQUE_GOLD}" opacity="0.85"/>
    {''.join(wedges)}
    {spokes}
    {pockets}
    <circle cx="{cx}" cy="{cy}" r="{r_in}" fill="#15110c" stroke="{BRIGHT_GOLD}" stroke-width="5"/>
    <circle cx="{cx}" cy="{cy}" r="60" fill="{ANTIQUE_GOLD}" opacity="0.85"/>
    <circle cx="{cx}" cy="{cy}" r="28" fill="{CHAMPAGNE}" opacity="0.8"/>
    {bg_vignette(ANTIQUE_GOLD, 0.28)}
    """
    return svg(1080, 1920, body)


def chip_stack(x: float, y: float, count: int, colors: tuple[str, ...], scale: float = 1.0) -> str:
    parts = []
    w = 150 * scale
    h = 38 * scale
    step = 25 * scale
    for i in range(count):
        cy = y + i * step
        color = colors[i % len(colors)]
        parts.append(
            f'<rect x="{x - w / 2:.1f}" y="{cy:.1f}" width="{w:.1f}" height="{step + h * 0.55:.1f}" '
            f'rx="{h * 0.42:.1f}" fill="{color}" opacity="0.94"/>'
        )
        parts.append(f'<ellipse cx="{x:.1f}" cy="{cy:.1f}" rx="{w / 2:.1f}" ry="{h / 2:.1f}" fill="{color}"/>')
        parts.append(
            f'<ellipse cx="{x:.1f}" cy="{cy:.1f}" rx="{w * 0.32:.1f}" ry="{h * 0.3:.1f}" '
            f'fill="{CHAMPAGNE}" opacity="0.75"/>'
        )
        parts.append(
            f'<ellipse cx="{x:.1f}" cy="{cy:.1f}" rx="{w * 0.18:.1f}" ry="{h * 0.16:.1f}" '
            f'fill="{NEAR_BLACK}" opacity="0.55"/>'
        )
        for k in range(6):
            a = math.radians(k * 60)
            px = x + (w / 2 - 14 * scale) * math.cos(a)
            py = cy + (h / 2 - 4 * scale) * math.sin(a)
            parts.append(f'<circle cx="{px:.1f}" cy="{py:.1f}" r="{2.5 * scale:.1f}" fill="{CHAMPAGNE}" opacity="0.7"/>')
    return "".join(parts)


def bg_chipstack() -> str:
    stacks = "".join([
        chip_stack(260, 1300, 6, (EMERALD, ANTIQUE_GOLD), 0.95),
        chip_stack(820, 1340, 5, (RUBY, ANTIQUE_GOLD), 0.9),
        chip_stack(540, 1180, 8, (ANTIQUE_GOLD, SAPPHIRE), 1.0),
        chip_stack(400, 1580, 5, (RUBY, CHAMPAGNE), 1.05),
        chip_stack(720, 1620, 6, (EMERALD, BRIGHT_GOLD), 1.05),
    ])
    body = f"""
    <defs>
      <linearGradient id="bg" x1="0" y1="0" x2="0" y2="1">
        <stop offset="0" stop-color="#1b130d"/>
        <stop offset="0.55" stop-color="#100b09"/>
        <stop offset="1" stop-color="{NEAR_BLACK}"/>
      </linearGradient>
      <radialGradient id="chipGlow" cx="0.5" cy="0.5" r="0.5">
        <stop offset="0" stop-color="{BRIGHT_GOLD}" stop-opacity="0.26"/>
        <stop offset="1" stop-color="{BRIGHT_GOLD}" stop-opacity="0"/>
      </radialGradient>
    </defs>
    <rect width="1080" height="1920" fill="url(#bg)"/>
    <ellipse cx="540" cy="1480" rx="500" ry="360" fill="url(#chipGlow)"/>
    <ellipse cx="540" cy="1560" rx="480" ry="220" fill="{EMERALD}" opacity="0.3"/>
    <ellipse cx="540" cy="1560" rx="480" ry="220" fill="none" stroke="{ANTIQUE_GOLD}" stroke-width="5" opacity="0.55"/>
    {stacks}
    {bg_sparks(CHAMPAGNE, [(180, 420, 14), (900, 520, 12), (540, 820, 16)])}
    {bg_vignette(ANTIQUE_GOLD, 0.28)}
    """
    return svg(1080, 1920, body)


def cocktail_glass(x: float, y: float, scale: float, kind: str) -> str:
    if kind == "coupe":
        w = 140 * scale
        d = 82 * scale
        bowl = (
            f'M {x - w / 2:.1f} {y:.1f} L {x + w / 2:.1f} {y:.1f} '
            f'Q {x + w * 0.34:.1f} {y + d:.1f} {x:.1f} {y + d * 1.05:.1f} '
            f'Q {x - w * 0.34:.1f} {y + d:.1f} {x - w / 2:.1f} {y:.1f} Z'
        )
        liquid = (
            f'M {x - w * 0.42:.1f} {y + d * 0.32:.1f} '
            f'Q {x:.1f} {y + d * 0.86:.1f} {x + w * 0.42:.1f} {y + d * 0.32:.1f} '
            f'Q {x:.1f} {y + d * 0.52:.1f} {x - w * 0.42:.1f} {y + d * 0.32:.1f} Z'
        )
        return (
            f'<path d="{bowl}" fill="{CHAMPAGNE}" opacity="0.18" stroke="{CHAMPAGNE}" stroke-width="3"/>'
            f'<path d="{liquid}" fill="{BRIGHT_GOLD}" opacity="0.5"/>'
            f'<line x1="{x:.1f}" y1="{y + d * 1.05:.1f}" x2="{x:.1f}" y2="{y + d * 2.2:.1f}" '
            f'stroke="{CHAMPAGNE}" stroke-width="{5 * scale:.1f}" opacity="0.75"/>'
            f'<ellipse cx="{x:.1f}" cy="{y + d * 2.25:.1f}" rx="{w * 0.32:.1f}" ry="{7 * scale:.1f}" fill="{CHAMPAGNE}" opacity="0.7"/>'
            f'<circle cx="{x + w * 0.3:.1f}" cy="{y + d * 0.12:.1f}" r="{8 * scale:.1f}" fill="{RUBY}"/>'
        )
    w = 96 * scale
    h = 210 * scale
    bubbles = "".join(
        f'<circle cx="{x + (i % 3 - 1) * 18 * scale:.1f}" cy="{y + h * (0.35 + (i % 5) * 0.12):.1f}" '
        f'r="{3 * scale:.1f}" fill="{CHAMPAGNE}" opacity="0.6"/>'
        for i in range(10)
    )
    return (
        f'<rect x="{x - w / 2:.1f}" y="{y:.1f}" width="{w:.1f}" height="{h:.1f}" rx="{12 * scale:.1f}" '
        f'fill="{CHAMPAGNE}" opacity="0.16" stroke="{CHAMPAGNE}" stroke-width="3"/>'
        f'<rect x="{x - w / 2 + 6 * scale:.1f}" y="{y + h * 0.28:.1f}" width="{w - 12 * scale:.1f}" '
        f'height="{h * 0.64:.1f}" rx="{8 * scale:.1f}" fill="{BRIGHT_GOLD}" opacity="0.42"/>'
        f'{bubbles}'
    )


def bg_cocktail() -> str:
    glasses = "".join([
        cocktail_glass(240, 560, 1.1, "coupe"),
        cocktail_glass(620, 500, 0.9, "highball"),
        cocktail_glass(860, 760, 1.0, "coupe"),
        cocktail_glass(430, 900, 0.8, "highball"),
    ])
    body = f"""
    <defs>
      <linearGradient id="bg" x1="0" y1="0" x2="0" y2="1">
        <stop offset="0" stop-color="#1b0f2a"/>
        <stop offset="0.6" stop-color="#120a1c"/>
        <stop offset="1" stop-color="{NEAR_BLACK}"/>
      </linearGradient>
      <radialGradient id="barGlow" cx="0.5" cy="0.5" r="0.5">
        <stop offset="0" stop-color="{CHAMPAGNE}" stop-opacity="0.24"/>
        <stop offset="1" stop-color="{CHAMPAGNE}" stop-opacity="0"/>
      </radialGradient>
    </defs>
    <rect width="1080" height="1920" fill="url(#bg)"/>
    <circle cx="540" cy="820" r="620" fill="url(#barGlow)"/>
    <rect x="0" y="420" width="1080" height="12" fill="{ANTIQUE_GOLD}" opacity="0.6"/>
    <rect x="0" y="1020" width="1080" height="12" fill="{ANTIQUE_GOLD}" opacity="0.55"/>
    <rect x="0" y="1420" width="1080" height="500" fill="#0a0610" opacity="0.55"/>
    <ellipse cx="540" cy="1540" rx="460" ry="130" fill="{VIOLET}" opacity="0.12"/>
    {glasses}
    {bg_sparks(BRIGHT_GOLD, [(130, 300, 12), (940, 360, 14), (540, 1180, 10)])}
    {bg_vignette(BRIGHT_GOLD, 0.26)}
    """
    return svg(1080, 1920, body)


def bg_highroller() -> str:
    windows = []
    for i in range(28):
        x = 300 + (i % 7) * 62
        y = 600 + (i // 7) * 92
        windows.append(
            f'<rect x="{x}" y="{y}" width="14" height="20" fill="{BRIGHT_GOLD}" '
            f'opacity="{0.25 + (i % 4) * 0.12:.2f}"/>'
        )
    chandelier = "".join(
        f'<circle cx="{x}" cy="330" r="34" fill="{BRIGHT_GOLD}" opacity="0.1"/>'
        f'<circle cx="{x}" cy="330" r="10" fill="{CHAMPAGNE}" opacity="0.9"/>'
        for x in (420, 480, 540, 600, 660)
    )
    body = f"""
    <defs>
      <linearGradient id="bg" x1="0" y1="0" x2="0" y2="1">
        <stop offset="0" stop-color="#201835"/>
        <stop offset="0.55" stop-color="#120d1f"/>
        <stop offset="1" stop-color="{NEAR_BLACK}"/>
      </linearGradient>
      <radialGradient id="suiteGlow" cx="0.5" cy="0.5" r="0.5">
        <stop offset="0" stop-color="{CHAMPAGNE}" stop-opacity="0.2"/>
        <stop offset="1" stop-color="{CHAMPAGNE}" stop-opacity="0"/>
      </radialGradient>
      <clipPath id="archClip">
        <path d="M 250 780 A 290 290 0 0 1 830 780 V 1180 H 250 Z"/>
      </clipPath>
    </defs>
    <rect width="1080" height="1920" fill="url(#bg)"/>
    <circle cx="540" cy="760" r="620" fill="url(#suiteGlow)"/>
    <path d="M 250 780 A 290 290 0 0 1 830 780 V 1180 H 250 Z" fill="#0b1622" stroke="{ANTIQUE_GOLD}" stroke-width="6"/>
    <g clip-path="url(#archClip)">
      <rect x="250" y="900" width="580" height="280" fill="#050a12"/>
      {''.join(windows)}
      <path d="M 250 780 A 290 290 0 0 1 830 780" fill="none" stroke="{BRIGHT_GOLD}" stroke-width="2" opacity="0.4"/>
    </g>
    <path d="M 540 40 V 300" stroke="{ANTIQUE_GOLD}" stroke-width="4" opacity="0.8"/>
    <path d="M 440 330 Q 540 380 640 330 L 610 360 H 470 Z" fill="{ANTIQUE_GOLD}" opacity="0.9"/>
    {chandelier}
    <ellipse cx="540" cy="1740" rx="430" ry="120" fill="{RUBY}" opacity="0.16"/>
    <path d="M 180 1560 Q 180 1500 240 1500 H 840 Q 900 1500 900 1560 V 1690 H 180 Z" fill="#3a0b1c" stroke="{ANTIQUE_GOLD}" stroke-width="4"/>
    <path d="M 240 1540 H 840 M 360 1540 V 1690 M 720 1540 V 1690" stroke="{ANTIQUE_GOLD}" stroke-width="2" opacity="0.4"/>
    {bg_sparks(CHAMPAGNE, [(140, 260, 12), (940, 240, 14), (540, 1120, 12)])}
    {bg_vignette(ANTIQUE_GOLD, 0.3)}
    """
    return svg(1080, 1920, body)


def bg_vaultdoor() -> str:
    bolts = "".join(
        f'<circle cx="{540 + 392 * math.cos(math.radians(a)):.1f}" cy="{830 + 392 * math.sin(math.radians(a)):.1f}" '
        f'r="24" fill="{ANTIQUE_GOLD}"/>'
        f'<circle cx="{540 + 392 * math.cos(math.radians(a)):.1f}" cy="{830 + 392 * math.sin(math.radians(a)):.1f}" '
        f'r="12" fill="#15110c"/>'
        for a in range(0, 360, 30)
    )
    spokes = "".join(
        f'<line x1="{540 + 96 * math.cos(math.radians(a)):.1f}" y1="{830 + 96 * math.sin(math.radians(a)):.1f}" '
        f'x2="{540 + 330 * math.cos(math.radians(a)):.1f}" y2="{830 + 330 * math.sin(math.radians(a)):.1f}" '
        f'stroke="{ANTIQUE_GOLD}" stroke-width="14" opacity="0.6"/>'
        for a in range(0, 360, 45)
    )
    body = f"""
    <defs>
      <linearGradient id="bg" x1="0" y1="0" x2="0" y2="1">
        <stop offset="0" stop-color="#1a1d20"/>
        <stop offset="0.6" stop-color="#0f1114"/>
        <stop offset="1" stop-color="{NEAR_BLACK}"/>
      </linearGradient>
      <radialGradient id="steel" cx="0.4" cy="0.32" r="0.75">
        <stop offset="0" stop-color="#7d8994"/>
        <stop offset="0.5" stop-color="#2a3037"/>
        <stop offset="1" stop-color="#0b0e12"/>
      </radialGradient>
    </defs>
    <rect width="1080" height="1920" fill="url(#bg)"/>
    <rect x="0" y="220" width="1080" height="12" fill="{ANTIQUE_GOLD}" opacity="0.4"/>
    <rect x="0" y="1580" width="1080" height="12" fill="{ANTIQUE_GOLD}" opacity="0.4"/>
    <circle cx="540" cy="830" r="500" fill="#0c0e11" opacity="0.9"/>
    <circle cx="540" cy="830" r="440" fill="url(#steel)" stroke="{ANTIQUE_GOLD}" stroke-width="8"/>
    <circle cx="540" cy="830" r="372" fill="none" stroke="{BRIGHT_GOLD}" stroke-width="3" opacity="0.55"/>
    <circle cx="540" cy="830" r="320" fill="url(#steel)" stroke="{ANTIQUE_GOLD}" stroke-width="4"/>
    {spokes}
    {bolts}
    <circle cx="540" cy="830" r="110" fill="#14181d" stroke="{BRIGHT_GOLD}" stroke-width="5"/>
    <circle cx="540" cy="830" r="56" fill="{ANTIQUE_GOLD}"/>
    <path d="M 540 830 L 540 778 M 540 830 L 585 856 M 540 830 L 495 856" fill="none" stroke="#15110c" stroke-width="12" stroke-linecap="round"/>
    <circle cx="540" cy="830" r="18" fill="{CHAMPAGNE}"/>
    {bg_sparks(BRIGHT_GOLD, [(150, 460, 12), (930, 500, 14), (540, 1420, 16)])}
    {bg_vignette(ANTIQUE_GOLD, 0.3)}
    """
    return svg(1080, 1920, body)


def bg_neonstrip() -> str:
    lights = []
    for i, (x, color) in enumerate([
        (90, VIOLET), (240, HOT_PINK), (390, SAPPHIRE),
        (690, CHAMPAGNE), (840, VIOLET), (990, HOT_PINK),
    ]):
        top = 260 + (i % 3) * 110
        bottom = 1080 + (i % 2) * 90
        lights.append(
            f'<rect x="{x - 16}" y="{top}" width="32" height="{bottom - top}" rx="16" fill="{color}" opacity="0.18"/>'
            f'<rect x="{x - 5}" y="{top}" width="10" height="{bottom - top}" rx="5" fill="{color}" opacity="0.92"/>'
        )
        lights.append(
            f'<path d="M {x - 10} 1880 L {x + 10} 1880 L {560 + (x - 560) * 0.12:.1f} 980 '
            f'L {550 + (x - 560) * 0.12:.1f} 980 Z" fill="{color}" opacity="0.14"/>'
        )
    body = f"""
    <defs>
      <linearGradient id="bg" x1="0" y1="0" x2="0" y2="1">
        <stop offset="0" stop-color="#170b2a"/>
        <stop offset="0.5" stop-color="#0d0718"/>
        <stop offset="1" stop-color="{NEAR_BLACK}"/>
      </linearGradient>
      <radialGradient id="stripGlow" cx="0.5" cy="0.45" r="0.6">
        <stop offset="0" stop-color="{HOT_PINK}" stop-opacity="0.22"/>
        <stop offset="1" stop-color="{HOT_PINK}" stop-opacity="0"/>
      </radialGradient>
    </defs>
    <rect width="1080" height="1920" fill="url(#bg)"/>
    <circle cx="540" cy="860" r="620" fill="url(#stripGlow)"/>
    <path d="M 120 760 Q 540 240 960 760" fill="none" stroke="{VIOLET}" stroke-width="6" opacity="0.6"/>
    <path d="M 180 800 Q 540 340 900 800" fill="none" stroke="{HOT_PINK}" stroke-width="3" opacity="0.45"/>
    <path d="M 0 980 H 1080" stroke="{SAPPHIRE}" stroke-width="4" opacity="0.4"/>
    <path d="M 0 980 L 420 1920 H 660 L 1080 980 Z" fill="#08060e" opacity="0.8"/>
    <path d="M 420 1920 L 540 980 M 660 1920 L 540 980" stroke="{ANTIQUE_GOLD}" stroke-width="2" opacity="0.25"/>
    {''.join(lights)}
    {bg_sparks(CHAMPAGNE, [(540, 520, 16), (320, 380, 10), (760, 420, 12)])}
    {bg_vignette(HOT_PINK, 0.24)}
    """
    return svg(1080, 1920, body)


def bg_jackpotwheel() -> str:
    cx, cy, r = 540, 820, 390
    colors = (
        BRIGHT_GOLD, CHAMPAGNE, EMERALD, BRIGHT_GOLD, RUBY, CHAMPAGNE,
        BRIGHT_GOLD, VIOLET, CHAMPAGNE, HOT_PINK, BRIGHT_GOLD, EMERALD,
    )
    wedges = [
        annular_wedge(cx, cy, 40, r, i * 30, i * 30 + 30, colors[i % len(colors)])
        for i in range(12)
    ]
    burst = "".join(
        f'<line x1="{cx}" y1="{cy}" x2="{cx + 700 * math.cos(math.radians(a)):.1f}" '
        f'y2="{cy + 700 * math.sin(math.radians(a)):.1f}" stroke="{BRIGHT_GOLD}" stroke-width="3" opacity="0.12"/>'
        for a in range(0, 360, 15)
    )
    body = f"""
    <defs>
      <linearGradient id="bg" x1="0" y1="0" x2="0" y2="1">
        <stop offset="0" stop-color="#201307"/>
        <stop offset="0.55" stop-color="#120c08"/>
        <stop offset="1" stop-color="{NEAR_BLACK}"/>
      </linearGradient>
      <radialGradient id="jackpotGlow" cx="0.5" cy="0.5" r="0.5">
        <stop offset="0" stop-color="{BRIGHT_GOLD}" stop-opacity="0.3"/>
        <stop offset="1" stop-color="{BRIGHT_GOLD}" stop-opacity="0"/>
      </radialGradient>
    </defs>
    <rect width="1080" height="1920" fill="url(#bg)"/>
    <circle cx="{cx}" cy="{cy}" r="640" fill="url(#jackpotGlow)"/>
    {burst}
    <circle cx="{cx}" cy="{cy}" r="{r + 22}" fill="#15100a" stroke="{ANTIQUE_GOLD}" stroke-width="10"/>
    <circle cx="{cx}" cy="{cy}" r="{r}" fill="{ANTIQUE_GOLD}" opacity="0.9"/>
    {''.join(wedges)}
    <circle cx="{cx}" cy="{cy}" r="{r}" fill="none" stroke="{BRIGHT_GOLD}" stroke-width="5"/>
    <circle cx="{cx}" cy="{cy}" r="70" fill="#17120c" stroke="{CHAMPAGNE}" stroke-width="6"/>
    <circle cx="{cx}" cy="{cy}" r="28" fill="{BRIGHT_GOLD}"/>
    <path d="M 540 470 L 504 392 L 576 392 Z" fill="{BRIGHT_GOLD}" stroke="{ANTIQUE_GOLD}" stroke-width="4"/>
    <rect x="470" y="1210" width="140" height="280" rx="20" fill="#15100a" stroke="{ANTIQUE_GOLD}" stroke-width="6"/>
    <ellipse cx="540" cy="1510" rx="190" ry="42" fill="#15100a" stroke="{ANTIQUE_GOLD}" stroke-width="6"/>
    {bg_sparks(CHAMPAGNE, [(180, 300, 16), (900, 340, 14), (540, 1680, 18)])}
    {bg_vignette(BRIGHT_GOLD, 0.3)}
    """
    return svg(1080, 1920, body)


def gold_bar(x: float, y: float, w: float, h: float) -> str:
    return (
        f'<path d="M {x:.1f} {y:.1f} L {x + w * 0.18:.1f} {y - h * 0.22:.1f} '
        f'L {x + w:.1f} {y - h * 0.22:.1f} L {x + w * 0.82:.1f} {y:.1f} Z" fill="{BRIGHT_GOLD}" opacity="0.95"/>'
        f'<rect x="{x:.1f}" y="{y:.1f}" width="{w:.1f}" height="{h:.1f}" rx="5" fill="{ANTIQUE_GOLD}"/>'
        f'<rect x="{x:.1f}" y="{y:.1f}" width="{w:.1f}" height="{h * 0.18:.1f}" rx="3" fill="{BRIGHT_GOLD}" opacity="0.55"/>'
        f'<line x1="{x + w * 0.12:.1f}" y1="{y + h * 0.55:.1f}" x2="{x + w * 0.88:.1f}" y2="{y + h * 0.55:.1f}" '
        f'stroke="{CHAMPAGNE}" stroke-width="3" opacity="0.5"/>'
    )


def bg_goldroom() -> str:
    bars = []
    for y, count, scale in ((1340, 4, 0.9), (1520, 5, 0.95), (1710, 6, 1.0)):
        w = 150 * scale
        h = 80 * scale
        gap = 12 * scale
        total = count * w + (count - 1) * gap
        start = (1080 - total) / 2
        for i in range(count):
            bars.append(gold_bar(start + i * (w + gap), y, w, h))
    rays = "".join(
        f'<path d="M 540 240 L {x} 1920 L {x + 90} 1920 Z" fill="{BRIGHT_GOLD}" opacity="0.05"/>'
        for x in range(0, 1080, 180)
    )
    body = f"""
    <defs>
      <linearGradient id="bg" x1="0" y1="0" x2="0" y2="1">
        <stop offset="0" stop-color="#2c1e09"/>
        <stop offset="0.55" stop-color="#160f08"/>
        <stop offset="1" stop-color="{NEAR_BLACK}"/>
      </linearGradient>
      <radialGradient id="vaultGlow" cx="0.5" cy="0.5" r="0.5">
        <stop offset="0" stop-color="{CHAMPAGNE}" stop-opacity="0.5"/>
        <stop offset="0.6" stop-color="{ANTIQUE_GOLD}" stop-opacity="0.2"/>
        <stop offset="1" stop-color="{ANTIQUE_GOLD}" stop-opacity="0"/>
      </radialGradient>
    </defs>
    <rect width="1080" height="1920" fill="url(#bg)"/>
    <circle cx="540" cy="780" r="620" fill="url(#vaultGlow)"/>
    <rect x="120" y="280" width="840" height="1040" rx="40" fill="#0d0906" opacity="0.6" stroke="{ANTIQUE_GOLD}" stroke-width="8"/>
    <rect x="170" y="330" width="740" height="940" rx="28" fill="none" stroke="{BRIGHT_GOLD}" stroke-width="3" opacity="0.45"/>
    {rays}
    <rect x="0" y="1320" width="1080" height="600" fill="#0b0705" opacity="0.5"/>
    <ellipse cx="540" cy="1720" rx="500" ry="180" fill="{BRIGHT_GOLD}" opacity="0.08"/>
    {''.join(bars)}
    {bg_sparks(CHAMPAGNE, [(260, 480, 16), (820, 560, 14), (540, 1040, 18), (200, 1180, 12)])}
    {bg_vignette(BRIGHT_GOLD, 0.32)}
    """
    return svg(1080, 1920, body)


def generate_backgrounds() -> None:
    for name, generator in (
        ("warm", bg_warm),
        ("bamboo", bg_bamboo),
        ("dusk", bg_dusk),
        ("sunrise", bg_sunrise),
        ("velvet", bg_velvet),
        ("felt", bg_felt),
        ("chrome", bg_chrome),
        ("marquee", bg_marquee),
        ("roulette", bg_roulette),
        ("chipstack", bg_chipstack),
        ("cocktail", bg_cocktail),
        ("highroller", bg_highroller),
        ("vaultdoor", bg_vaultdoor),
        ("neonstrip", bg_neonstrip),
        ("jackpotwheel", bg_jackpotwheel),
        ("goldroom", bg_goldroom),
    ):
        write(BG / f"bg_{name}.svg", generator())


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
    placeholder_paths = [MUSIC / "ambient.wav"] + [
        SFX / f"{name}.wav" for name in ("click", "select", "match", "invalid", "shuffle", "coin", "win")
    ]
    if "--force-audio" not in sys.argv and all(path.exists() for path in placeholder_paths):
        print("audio: keeping existing licensed assets (pass --force-audio to regenerate placeholders)")
        return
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
