"""Gera detalhes planos de chão (assets/tilesets/decals.png + decals.json) e o
fogo animado (assets/vfx/flame.png).

Decalques são desenhados no espaço do chão e projetados em iso, como os tiles;
ficam por cima do chão e por baixo de tudo que tem altura.
"""
from __future__ import annotations

import numpy as np

from common import ASSETS, RAMPS, crop_to_content, fbm, hash2, pack_atlas, save_json, save_png

DECALS: dict[str, np.ndarray] = {}
ANCHORS: dict[str, list[int]] = {}


def ground_canvas(size: int) -> tuple[np.ndarray, np.ndarray, np.ndarray]:
    """Losango de ``size`` x ``size`` unidades de chão: (u, v, dentro) por pixel."""
    width, height = size * 2, size
    py, px = np.mgrid[0:height, 0:width]
    sx, sy = px - width / 2 + 0.5, py + 0.5
    u, v = np.floor(sy + sx / 2), np.floor(sy - sx / 2)
    inside = (u >= 0) & (u < size) & (v >= 0) & (v < size)
    return u, v, inside


def paint(size: int, layers: list[tuple[np.ndarray, str, np.ndarray | int, int]]) -> np.ndarray:
    """Camadas (máscara, rampa, tom, alfa) -> RGBA."""
    image = np.zeros((size, size * 2, 4), dtype=np.uint8)
    for mask, ramp_name, tone, alpha in layers:
        ramp = np.array(RAMPS[ramp_name], dtype=np.uint8)
        tones = np.clip(np.broadcast_to(tone, mask.shape), 0, len(ramp) - 1).astype(np.int64)
        image[mask, :3] = ramp[tones[mask]]
        image[mask, 3] = alpha
    return image


def register(name: str, image: np.ndarray, size: int) -> None:
    image, anchor = crop_to_content(image, (size, size // 2))
    DECALS[name] = image
    ANCHORS[name] = list(anchor)


def blob(u: np.ndarray, v: np.ndarray, size: int, radius: float, seed: int, rough: float = 0.45) -> np.ndarray:
    """Distância normalizada ao centro com borda irregular (< 1 = dentro)."""
    c = size / 2
    wobble = fbm(u, v, radius * 0.7, seed=seed, octaves=2) - 0.5
    return np.hypot(u - c, v - c) / (radius * (1 + rough * 2 * wobble))


# --- Decalques ------------------------------------------------------------------

def blood_pool(seed: int, radius: float) -> None:
    size = int(radius * 3.4)
    u, v, inside = ground_canvas(size)
    d = blob(u, v, size, radius, seed)
    rng = np.random.default_rng(seed)
    drops = np.zeros_like(inside)
    for _ in range(9):
        angle, reach = rng.uniform(0, 6.28), rng.uniform(1.1, 1.55) * radius
        du, dv = size / 2 + reach * np.cos(angle), size / 2 + reach * np.sin(angle)
        drops |= np.hypot(u - du, v - dv) < rng.uniform(0.6, 1.6)
    pool = inside & (d < 1)
    register(f"blood_{seed}", paint(size, [
        (inside & drops, "blood", 1, 255),
        (pool, "blood", 1, 255),
        (pool & (d < 0.8), "blood", 2, 255),
        (pool & (d < 0.45) & (hash2(u, v, seed) < 0.7), "blood", 3, 255),
    ]), size)


def scorch(seed: int, radius: float) -> None:
    """Chão queimado de uma pira antiga: fuligem, cinza e restos."""
    size = int(radius * 2.8)
    u, v, inside = ground_canvas(size)
    d = blob(u, v, size, radius, seed, rough=0.3)
    dither = hash2(u, v, seed)
    soot = inside & (d < 1) & (dither > d * d * 0.9)
    ash = inside & (d < 0.55) & (dither < 0.25)
    bits = inside & (d < 0.7) & (hash2(u // 2, v, seed + 1) > 0.965)
    register("scorch", paint(size, [
        (soot, "iron", 0, 255),
        (soot & (d < 0.6), "iron", 1, 255),
        (ash, "chalk", 1, 255),
        (bits, "bone", 2, 255),
    ]), size)


def puddle(seed: int, radius: float) -> None:
    size = int(radius * 2.8)
    u, v, inside = ground_canvas(size)
    d = blob(u, v, size, radius, seed, rough=0.35)
    water = inside & (d < 1)
    glint = water & (d < 0.6) & (np.abs((u + v) - (size - 3)) < 1) & (np.abs(u - v - 2) < 4)
    register(f"puddle_{seed}", paint(size, [
        (water, "water", 1, 255), (water & (d < 0.75), "water", 2, 255), (glint, "water", 5, 255),
    ]), size)


def blight_veins(seed: int, reach: float) -> None:
    """Veias da praga espalhando pelo chão a partir de um ponto."""
    size = int(reach * 2.4)
    u, v, inside = ground_canvas(size)
    rng = np.random.default_rng(seed)
    thick = np.zeros(u.shape, dtype=bool)
    thin = np.zeros(u.shape, dtype=bool)
    pustules = np.zeros(u.shape, dtype=bool)

    def crawl(pu: float, pv: float, angle: float, steps: int, width: float) -> None:
        for step in range(steps):
            angle += rng.normal(0, 0.35)
            pu, pv = pu + np.cos(angle) * 1.5, pv + np.sin(angle) * 1.5
            near = np.hypot(u - pu, v - pv)
            (thick if width > 1 else thin).__ior__(near < width)
            if width > 1 and rng.random() < 0.14:
                crawl(pu, pv, angle + rng.choice([-1, 1]) * rng.uniform(0.6, 1.2), steps - step, width * 0.6)
            width = max(0.7, width * 0.97)
        if rng.random() < 0.6:
            pustules.__ior__(np.hypot(u - pu, v - pv) < 1.4)

    for angle in np.linspace(0, 6.28, 6, endpoint=False) + rng.uniform(0, 1):
        crawl(size / 2, size / 2, angle, int(reach / 1.5), 1.8)
    core = np.hypot(u - size / 2, v - size / 2) < reach * 0.22
    register(f"veins_{seed}", paint(size, [
        (inside & thin, "blight", 1, 255),
        (inside & thick, "blight", 2, 255),
        (inside & core, "blight", 1, 255),
        (inside & core & (hash2(u, v, seed) < 0.3), "blight", 3, 255),
        (inside & pustules, "pustule", 3, 255),
    ]), size)


def crack(seed: int, length: int) -> None:
    size = length
    u, v, inside = ground_canvas(size)
    rng = np.random.default_rng(seed)
    line = np.zeros(u.shape, dtype=bool)
    pu, pv, angle = size * 0.1, size * rng.uniform(0.3, 0.7), rng.uniform(-0.3, 0.3)
    while 0 < pu < size * 0.92 and 0 < pv < size:
        angle = np.clip(angle + rng.normal(0, 0.4), -1.1, 1.1)
        pu, pv = pu + np.cos(angle), pv + np.sin(angle)
        line |= (np.floor(pu) == u) & (np.floor(pv) == v)
    register(f"crack_{seed}", paint(size, [(inside & line, "stone", 0, 255)]), size)


def ritual_circle(radius: float = 30) -> None:
    """Círculo de contenção riscado a giz, já meio apagado. Não segurou a praga."""
    size = int(radius * 2.3)
    u, v, inside = ground_canvas(size)
    c = size / 2
    r = np.hypot(u - c, v - c)
    angle = np.arctan2(v - c, u - c)
    faded = hash2(u, v, 5) < 0.75 - 0.35 * fbm(u, v, 12, seed=7)
    rings = (np.abs(r - radius) < 0.8) | (np.abs(r - radius * 0.82) < 0.6)
    spokes = (np.abs(np.sin(angle * 3.5)) < 1.2 / np.maximum(r, 1)) & (r < radius * 0.82) & (r > radius * 0.3)
    runes = (np.abs(r - radius * 0.91) < 1.6) & (hash2(np.floor(angle * 9), np.floor(r), 3) < 0.45) & (np.floor(angle * 18) % 2 == 0)
    inner = (np.abs(r - radius * 0.3) < 0.7)
    register("ritual_circle", paint(size, [
        (inside & faded & (rings | spokes | inner), "chalk", 4, 255),
        (inside & faded & runes, "chalk", 5, 255),
    ]), size)


def pebbles(seed: int, radius: float) -> None:
    size = int(radius * 2.6)
    u, v, inside = ground_canvas(size)
    rng = np.random.default_rng(seed)
    layers = []
    for _ in range(int(radius * 1.2)):
        angle, reach = rng.uniform(0, 6.28), rng.uniform(0, 1) ** 0.7 * radius
        pu, pv = size / 2 + reach * np.cos(angle), size / 2 + reach * np.sin(angle)
        r = rng.uniform(0.7, 1.9)
        stone = inside & (np.abs(u - pu) < r) & (np.abs(v - pv) < r)
        ramp = str(rng.choice(["stone", "stone_warm"]))
        layers.append((stone, ramp, 3, 255))
        layers.append((stone & (u - pu < 0) & (v - pv < 0), ramp, 5, 255))
    register(f"pebbles_{seed}", paint(size, layers), size)


#: Miudezas desenhadas pixel a pixel. Letra -> (rampa, tom).
INK = {"b": ("bone", 3), "B": ("bone", 5), "d": ("bone", 1), "k": ("iron", 0), "r": ("blood", 2),
       "w": ("wood", 3), "W": ("wood", 5), "m": ("moss", 3), "g": ("grass_dead", 4), "G": ("grass_dead", 2),
       "s": ("steel", 3), "S": ("steel", 5), "l": ("leather", 3)}
PIXEL_ART = {
    "skull": ["..bBBb..", ".bBBBBb.", ".BkBBkB.", ".bBBBBb.", "..bdbd..", "...bb..."],
    "bones_0": ["B.......b", ".Bb...bb.", "..bBbbd..", "...bBb...", ".bb..bBb.", "b......dB"],
    "bones_1": ["..bBb.....", ".B...b..b.", "bB.b.B.bB.", ".b.B.b.B..", "..bBbBbb..", "....d....."],
    "ribs": [".b.B.B.b..", "bBbBbBbBb.", ".b.B.B.b.B", "..dbdbd..b", "....r....."],
    "bones_2": ["b...", ".Bb.", "..bB", "...d"],
    "sword_broken": ["S.......", ".Ss.....", "..sS....", "...ssl..", "....lwl.", ".....l.."],
    "planks": ["..wWWw......", "wWwwwWWw....", ".wwWWwwwWWw.", "....wwWwwwWW", "......wwww.."],
    "weeds_0": ["g..g.", ".gGg.", "GgGgG", ".GmG."],
    "weeds_1": [".g...g.", "g.gGg.g", ".GgGgG.", "mGmGmGm"],
    "shield_broken": ["..sSSs..", ".swwWws.", "swWwwWws", "sw.wWws.", ".s..ws..", "....s..."],
}


def pixel_art() -> None:
    for name, rows in PIXEL_ART.items():
        height, width = len(rows), max(len(row) for row in rows)
        image = np.zeros((height, width, 4), dtype=np.uint8)
        for y, row in enumerate(rows):
            for x, char in enumerate(row):
                if char in INK:
                    ramp, tone = INK[char]
                    image[y, x] = (*RAMPS[ramp][tone], 255)
        DECALS[name] = image
        ANCHORS[name] = [width // 2, height // 2]


# --- Fogo ----------------------------------------------------------------------------

def flame_sheet(frames: int = 8, width: int = 16, height: int = 20) -> np.ndarray:
    """Chama em laço: gota de fogo com línguas que sobem. Âncora na base, ao centro."""
    sheet = np.zeros((height, width * frames, 4), dtype=np.uint8)
    ramp = RAMPS["fire"]
    py, px = np.mgrid[0:height, 0:width]
    x = (px - width / 2 + 0.5) / (width / 2)
    y = (height - 0.5 - py) / height  # 0 na base, 1 no topo
    for frame in range(frames):
        phase = frame / frames * 2 * np.pi
        sway = 0.22 * np.sin(phase + y * 4.0) * y + 0.1 * np.sin(2 * phase + y * 9.0) * y
        lick = 0.12 * np.sin(3 * phase + px * 1.3)
        top = 0.78 + 0.12 * np.sin(phase * 2 + 1.0) + lick
        half_width = 0.72 * np.sqrt(np.clip(1 - (y / top) ** 1.6, 0, 1)) * (0.55 + 0.45 * np.clip(y * 5, 0, 1))
        heat = 1 - np.abs(x - sway) / np.maximum(half_width, 1e-3)
        heat = np.where(y < top, heat, -1) - y * 0.35
        flicker = (hash2(px + frame * 7, py, 3) - 0.5) * 0.18
        level = heat + flicker
        cell = sheet[:, frame * width:(frame + 1) * width]
        for threshold, tone in ((0.0, 2), (0.18, 3), (0.38, 4), (0.58, 5), (0.78, 6)):
            mask = level > threshold
            cell[mask, :3] = ramp[tone]
            cell[mask, 3] = 255
        # Fagulhas soltas acima da chama.
        spark = (hash2(px + frame * 3, (py + frame * 2) // 1, 9) > 0.992) & (y > 0.55) & (np.abs(x) < 0.5)
        cell[spark & (cell[..., 3] == 0)] = (*ramp[4], 255)
    return sheet


def main(preview_dir=None) -> None:
    print("Decalques e fogo:")
    for seed, radius in ((1, 7), (2, 11), (3, 16)):
        blood_pool(seed, radius)
    scorch(4, 20)
    puddle(5, 9)
    puddle(6, 14)
    blight_veins(7, 20)
    blight_veins(8, 30)
    crack(9, 34)
    crack(10, 52)
    ritual_circle()
    pebbles(11, 7)
    pebbles(12, 12)
    pixel_art()
    atlas, rects = pack_atlas(DECALS, max_width=256)
    meta = {name: {"region": rects[name], "anchor": ANCHORS[name]} for name in sorted(DECALS)}
    save_png(atlas, ASSETS / "tilesets" / "decals.png")
    save_json({"decals": meta}, ASSETS / "tilesets" / "decals.json")
    flame = flame_sheet()
    save_png(flame, ASSETS / "vfx" / "flame.png")
    if preview_dir:
        save_png(atlas, preview_dir / "decals.png")
        save_png(flame, preview_dir / "flame.png")


if __name__ == "__main__":
    import sys
    from pathlib import Path
    main(Path(sys.argv[1]) if len(sys.argv) > 1 else None)
