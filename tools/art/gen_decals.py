"""Gera as miudezas do chão em perfil e a chama animada.

Saídas:

- assets/tilesets/decals.png + decals.json: mato seco, ossos, pedras e
  ferro largado, vistos de lado. A linha de baixo de cada um assenta no
  chão; o jogo espalha pelo mapa (ver MapGround);
- assets/vfx/flame.png: a chama em laço dos braseiros e da fogueira.
"""
from __future__ import annotations

import numpy as np

from common import ASSETS, RAMPS, hash2, pack_atlas, save_json, save_png

#: Letra -> (rampa, tom).
INK = {"b": ("bone", 3), "B": ("bone", 5), "d": ("bone", 1), "k": ("iron", 0), "r": ("blood", 2),
       "w": ("wood", 3), "W": ("wood", 5), "m": ("moss", 3), "g": ("grass_dead", 4), "G": ("grass_dead", 2),
       "s": ("steel", 3), "S": ("steel", 5), "l": ("leather", 3), "o": ("stone", 3), "O": ("stone", 5),
       "q": ("stone", 1)}
#: Desenhados pixel a pixel, de lado. A última linha é a que toca o chão.
PIXEL_ART = {
    "weeds_0": ["....g....", ".g..g..g.", ".g.gG.g..", "..gGgGg..", ".GgGgGgG.", "..GGgGG..", "..mGGGm.."],
    "weeds_1": [".....g.....", "..g..g...g.", "..g.gG..g..", "...gGg.gG..", ".g.GgGgG...", "..gGgGgGg.g",
                "..GgGGgGgG.", "...GGgGGG..", "..mGGmGGm.."],
    "weeds_2": ["...g...", "...g..g", ".g.G..g", ".g.G.g.", ".G.g.G.", ".G.gGG.", "..GgG..", "..GgG.g", ".gGGG.G",
                "..GGGG.", "..GmGG.", ".mGGGm."],
    "bones_0": ["Bb........bB", ".BBBBbbbbbb.", "Bd........db"],
    "bones_1": ["B........b.", "bB.....bBb.", "..BBbbBb...", ".bBbbBBbd..", "Bb.....dbB."],
    "bones_2": ["B....b", "dBbbbd"],
    "skull": ["..bBBb..", ".bBBBBb.", ".BBBBBBb", ".BBkkBkb", ".bBBBbb.", "..bdbdb.", "...b.b.."],
    "ribs": ["..b..B..B..b.", ".b..B..B..b..", ".B..B..B..b..", ".B..B..B..b..", ".B..b..b..d..", ".bbbBbbBbbd..",
             "..d..d..d....", "...r....r...."],
    "pebbles_11": ["..oO.....", ".oOoo.oO.", "qooqoqooq"],
    "pebbles_12": [".....oOO.......", ".oO.oOOoo...oO.", "oOooooooqo.oOoo", "qoqqooqqoqqoooq"],
    "planks": ["..........wW....", "........wWw.....", "wWWWwwWWWWwwWw..", "wwwwkwwwwwwkwww."],
    "sword_broken": ["...l...", "..lll..", "...l...", ".sssss.", "...S...", "...Ss..", "...Ss..", "...Ss..", "...Ss..",
                     "...Ss..", "...Ss..", "...ss..", "..rSs.."],
    "shield_broken": ["...sSSs....", "..swWWws...", ".swWwwWWs..", ".sWwSSwWws.", "swWwSswwWs.", "swwWwwwWws.",
                      ".swwWw.wws.", ".sswww..s..", "..ssss....."],
}


def ground_bits() -> dict[str, np.ndarray]:
    bits: dict[str, np.ndarray] = {}
    for name, rows in PIXEL_ART.items():
        height, width = len(rows), max(len(row) for row in rows)
        image = np.zeros((height, width, 4), dtype=np.uint8)
        for y, row in enumerate(rows):
            for x, char in enumerate(row):
                if char in INK:
                    ramp, tone = INK[char]
                    image[y, x] = (*RAMPS[ramp][tone], 255)
        bits[name] = image
    return bits


# --- Fogo ----------------------------------------------------------------------------

def flame_sheet(frames: int = 8, width: int = 32, height: int = 44) -> np.ndarray:
    """Chama em laço: gota de fogo com línguas que sobem. Âncora na base, ao centro."""
    sheet = np.zeros((height, width * frames, 4), dtype=np.uint8)
    ramp = RAMPS["fire"]
    py, px = np.mgrid[0:height, 0:width]
    x = (px - width / 2 + 0.5) / (width / 2)
    y = (height - 0.5 - py) / height  # 0 na base, 1 no topo
    for frame in range(frames):
        phase = frame / frames * 2 * np.pi
        sway = 0.22 * np.sin(phase + y * 4.0) * y + 0.1 * np.sin(2 * phase + y * 9.0) * y
        lick = 0.12 * np.sin(3 * phase + px * 0.65) + 0.05 * np.sin(phase - px * 1.7)
        top = 0.78 + 0.12 * np.sin(phase * 2 + 1.0) + lick
        half_width = 0.72 * np.sqrt(np.clip(1 - (y / top) ** 1.6, 0, 1)) * (0.8 + 0.2 * np.clip(y * 6, 0, 1))
        heat = 1 - np.abs(x - sway) / np.maximum(half_width, 1e-3)
        heat = np.where(y < top, heat, -1) - y * 0.35
        flicker = (hash2(px + frame * 7, py, 3) - 0.5) * 0.14
        level = heat + flicker
        cell = sheet[:, frame * width:(frame + 1) * width]
        for threshold, tone in ((0.0, 2), (0.18, 3), (0.38, 4), (0.58, 5), (0.78, 6)):
            mask = level > threshold
            cell[mask, :3] = ramp[tone]
            cell[mask, 3] = 255
        # Fagulhas soltas acima da chama.
        spark = (hash2(px + frame * 3, (py + frame * 2) // 1, 9) > 0.996) & (y > 0.6) & (np.abs(x) < 0.5)
        cell[spark & (cell[..., 3] == 0)] = (*ramp[4], 255)
    return sheet


def main(preview_dir=None) -> None:
    print("Miudezas do chão e fogo:")
    bits = ground_bits()
    atlas, rects = pack_atlas(bits, max_width=128)
    save_png(atlas, ASSETS / "tilesets" / "decals.png")
    save_json({"decals": {name: {"region": rects[name]} for name in sorted(bits)}}, ASSETS / "tilesets" / "decals.json")
    flame = flame_sheet()
    save_png(flame, ASSETS / "vfx" / "flame.png")
    if preview_dir:
        save_png(atlas, preview_dir / "decals.png")


if __name__ == "__main__":
    import sys
    from pathlib import Path
    main(Path(sys.argv[1]) if len(sys.argv) > 1 else None)
