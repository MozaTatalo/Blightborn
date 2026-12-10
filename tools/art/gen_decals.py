"""Gera as miudezas do chão em perfil e a chama animada.

Saídas:

- assets/tilesets/decals.png + decals.json: mato seco, ossos, pedras e
  ferro largado, vistos de lado. A linha de baixo de cada um assenta no
  chão; o jogo espalha pelo mapa (ver MapGround);
- assets/vfx/flame*.png: a chama em laço dos braseiros, da fogueira e do
  farol (uma folha por cor) e assets/vfx/fire_glow.png, o clarão dela.
"""
from __future__ import annotations

from pathlib import Path

import numpy as np
from PIL import Image

from common import ASSETS, RAMPS, hash2, pack_atlas, save_json, save_png

#: Ferro largado desenhado no PixelLab (``decals_pixellab/<nome>.png``, 84 px,
#: lote único no estilo dark). Entra no lugar da miudeza de mesmo nome, já
#: reduzido para a escala do herói (uns 60 px de altura).
PIXELLAB_DECALS = Path(__file__).parent / "decals_pixellab"
PIXELLAB_DECAL_SCALE = {
    "sword_broken": 0.36, "shield_broken": 0.36, "helmet_fallen": 0.28, "spear_broken": 0.46, "arrows_stuck": 0.3,
    "shield_kite": 0.36, "gear_heap": 0.38, "halberd_stuck": 0.46, "axe_stuck": 0.4, "cuirass": 0.3,
    "helm_great": 0.25, "banner_torn": 0.52, "wheel_broken": 0.42, "maul_stuck": 0.36, "weapon_pile": 0.42,
    "greatsword_stuck": 0.42,
}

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
    bits.update(pixellab_bits())
    return bits


#: Peças que vieram escuras demais e somem na frente da ameia: clareadas.
PIXELLAB_DECAL_LIFT = {"helm_great": 1.35, "cuirass": 1.25, "weapon_pile": 1.35, "gear_heap": 1.2, "helmet_fallen": 1.25}


def pixellab_bits() -> dict[str, np.ndarray]:
    """Peças do PixelLab recortadas justo e reduzidas sem borrar."""
    from gen_props import _shrink
    bits: dict[str, np.ndarray] = {}
    for path in sorted(PIXELLAB_DECALS.glob("*.png")):
        image = Image.open(path).convert("RGBA")
        alpha = np.asarray(image)[..., 3]
        image = image.crop(Image.fromarray((alpha > 127).astype(np.uint8) * 255).getbbox())
        pixels = np.asarray(_shrink(image, PIXELLAB_DECAL_SCALE.get(path.stem, 0.36))).copy()
        pixels[..., 3] = np.where(pixels[..., 3] > 127, 255, 0)
        lift = PIXELLAB_DECAL_LIFT.get(path.stem, 1.0)
        if lift != 1.0:
            pixels[..., :3] = np.clip(pixels[..., :3].astype(np.float32) * lift + 6.0, 0, 255).astype(np.uint8)
        pixels[pixels[..., 3] == 0] = 0
        bits[path.stem] = pixels.astype(np.uint8)
    return bits


# --- Fogo ----------------------------------------------------------------------------

#: Quadros do laço e tamanho do quadro da chama (px).
FLAME_FRAMES = 12
FLAME_SIZE = (32, 48)
#: Rampas das chamas, do contorno escuro ao miolo. A cor muda de matiz junto
#: com a luz (escuro puxa para o frio, claro para o quente), como se pinta
#: fogo à mão; tingir uma chama laranja de uma cor só fica chapado.
FLAME_RAMPS = {
    "flame": ["#6b1a06", "#a03208", "#d2560c", "#f08a1c", "#fbc040", "#fff0a0"],
    # Praga tomada: do vinho ao sangue, miolo cor de brasa clara.
    "flame_blood": ["#3a0618", "#6e0a1c", "#a8121e", "#d82a22", "#f4683a", "#ffc890"],
    # Praga disputada: verde doente, miolo amarelo pálido.
    "flame_sick": ["#0e2a14", "#1c4a18", "#3a7a1c", "#6aa824", "#a8d048", "#ecf8a8"],
    # Praga contida: fogo quase morto, azul de cinza.
    "flame_ash": ["#1c2234", "#2e3a52", "#4a5c7a", "#7088a4", "#a4b8cc", "#e4eef6"],
}


def _loop_noise(px: np.ndarray, py: np.ndarray, cell: float, period: int, seed: int) -> np.ndarray:
    """Ruído suave que se repete a cada ``period`` células na vertical."""
    rng = np.random.default_rng(seed)
    table = rng.random((period, 64))
    gx, gy = px / cell, py / cell
    x0, y0 = np.floor(gx).astype(int), np.floor(gy).astype(int)
    fx, fy = gx - x0, gy - y0
    fx, fy = fx * fx * (3 - 2 * fx), fy * fy * (3 - 2 * fy)

    def at(ix, iy):
        return table[iy % period, ix % 64]

    top = at(x0, y0) * (1 - fx) + at(x0 + 1, y0) * fx
    bottom = at(x0, y0 + 1) * (1 - fx) + at(x0 + 1, y0 + 1) * fx
    return top * (1 - fy) + bottom * fy


def flame_levels(frames: int = FLAME_FRAMES, width: int = FLAME_SIZE[0], height: int = FLAME_SIZE[1]) -> np.ndarray:
    """Chama em laço, em níveis (0 = vazio, 1..6 = do contorno ao miolo).

    O corpo é uma gota de base redonda (nasce de dentro do recipiente); por
    cima corre um ruído que sobe sem parar, e é ele que abre as línguas e
    solta os fiapos no topo. Fagulhas sobem em volta. Âncora na base, ao centro.
    """
    levels = np.zeros((frames, height, width), dtype=np.uint8)
    py, px = np.mgrid[0:height, 0:width]
    x = px - width / 2 + 0.5
    v = (height - 0.5 - py) / height  # 0 na base, 1 no topo
    rise = 36 // frames  # px que o ruído sobe por quadro (36 px = um laço)
    for frame in range(frames):
        phase = frame / frames * 2 * np.pi
        bulb = np.where(v < 0.16, np.sqrt(np.clip(v / 0.16, 0, 1)), np.clip(1 - (v - 0.16) / 0.78, 0, 1) ** 0.7)
        half = width * 0.40 * bulb
        sway = (np.sin(phase + v * 4.0) * 0.10 + np.sin(2 * phase - v * 7.0) * 0.05) * v * width
        body = 1 - (np.abs(x - sway) / np.maximum(half, 1e-3)) ** 1.6
        body = np.where(half > 0.3, body, -1.0)
        big = _loop_noise(px, py + frame * rise, 9.0, 4, 11)
        fine = _loop_noise(px + 40, py + frame * rise * 2, 4.5, 8, 23)
        noise = 0.62 * big + 0.38 * fine
        heat = body * (1.14 - 0.26 * v) - (1 - noise) * (0.24 + 1.20 * v) + 0.10
        cell = levels[frame]
        for level, threshold in enumerate((0.06, 0.20, 0.36, 0.54, 0.72, 0.88), start=1):
            cell[heat > threshold] = level
        # Pontas soltas de 1 px ficam sujas: some com elas.
        solid = cell > 0
        lonely = solid & ~(np.roll(solid, 1, 0) | np.roll(solid, -1, 0) | np.roll(solid, 1, 1) | np.roll(solid, -1, 1))
        cell[lonely] = 0
        # Fagulhas: sobem do meio da chama e apagam.
        for spark in range(5):
            life = (frame / frames + spark * 0.23) % 1.0
            sx = int(width / 2 + (spark - 2) * 3.2 + np.sin(life * 6.0 + spark) * 2.5)
            sy = int(height - 1 - (0.45 + 0.55 * life) * (height - 2))
            if 0 <= sx < width and 0 <= sy < height and cell[sy, sx] == 0 and life < 0.85:
                cell[sy, sx] = 5 if life < 0.3 else 4 if life < 0.6 else 2
    return levels


def flame_sheet(levels: np.ndarray, ramp: list[str]) -> np.ndarray:
    """Pinta os níveis de [flame_levels] com uma rampa de 6 tons."""
    frames, height, width = levels.shape
    tones = [tuple(int(tone[i:i + 2], 16) for i in (1, 3, 5)) for tone in ramp]
    sheet = np.zeros((height, width * frames, 4), dtype=np.uint8)
    for frame in range(frames):
        cell = sheet[:, frame * width:(frame + 1) * width]
        for level, tone in enumerate(tones, start=1):
            mask = levels[frame] == level
            cell[mask, :3] = tone
            cell[mask, 3] = 255
    return sheet


def glow_sprite(size: int = 64) -> np.ndarray:
    """Halo redondo e macio, somado por cima do fogo (o clarão da chama)."""
    py, px = np.mgrid[0:size, 0:size]
    reach = np.hypot(px - size / 2 + 0.5, py - size / 2 + 0.5) / (size / 2)
    glow = np.zeros((size, size, 4), dtype=np.uint8)
    glow[..., :3] = 255
    glow[..., 3] = (np.clip(1 - reach, 0, 1) ** 2.2 * 255).astype(np.uint8)
    return glow


def main(preview_dir=None) -> None:
    print("Miudezas do chão e fogo:")
    bits = ground_bits()
    atlas, rects = pack_atlas(bits, max_width=256)
    save_png(atlas, ASSETS / "tilesets" / "decals.png")
    save_json({"decals": {name: {"region": rects[name]} for name in sorted(bits)}}, ASSETS / "tilesets" / "decals.json")
    levels = flame_levels()
    for name, ramp in FLAME_RAMPS.items():
        save_png(flame_sheet(levels, ramp), ASSETS / "vfx" / f"{name}.png")
    flame = flame_sheet(levels, FLAME_RAMPS["flame"])
    save_png(glow_sprite(), ASSETS / "vfx" / "fire_glow.png")
    if preview_dir:
        save_png(atlas, preview_dir / "decals.png")


if __name__ == "__main__":
    import sys
    from pathlib import Path
    main(Path(sys.argv[1]) if len(sys.argv) > 1 else None)
