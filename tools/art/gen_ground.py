"""Gera os tiles de chão (losangos 64x32) em assets/tilesets/.

Cada terreno é uma textura contínua desenhada no espaço do chão e projetada em
isométrico; depois é cortada em tiles. Um bloco de N x N tiles se repete sem
emenda, então pedras atravessam a borda dos tiles e a grade não aparece.
"""
from __future__ import annotations

import numpy as np

from common import ASSETS, RAMPS, TILE_H, TILE_UNITS, TILE_W, fbm, hash2, save_json, save_png

DIRT_PERIOD = 128


def iso_block_coords(tiles: int) -> tuple[np.ndarray, np.ndarray, np.ndarray]:
    """Coordenadas de chão (inteiras) de cada pixel de um bloco de tiles x tiles."""
    width, height = tiles * TILE_W, tiles * TILE_H
    py, px = np.mgrid[0:height, 0:width]
    sx, sy = px - width / 2 + 0.5, py + 0.5
    u, v = sy + sx / 2, sy - sx / 2
    size = tiles * TILE_UNITS
    inside = (u > 0) & (u < size) & (v > 0) & (v < size)
    return np.floor(u).astype(np.int64), np.floor(v).astype(np.int64), inside


def colorize(layers: list[tuple[np.ndarray, str, np.ndarray]], shape: tuple[int, int]) -> np.ndarray:
    """Pinta camadas (máscara, rampa, tom) em ordem; as últimas cobrem as primeiras."""
    rgb = np.zeros((*shape, 3), dtype=np.uint8)
    for mask, ramp_name, tone in layers:
        ramp = np.array(RAMPS[ramp_name], dtype=np.uint8)
        tones = np.clip(np.broadcast_to(tone, shape), 0, len(ramp) - 1).astype(np.int64)
        rgb[mask] = ramp[tones[mask]]
    return rgb


# --- Terrenos -------------------------------------------------------------------

def dirt_tone(u: np.ndarray, v: np.ndarray) -> np.ndarray:
    """Terra batida: manchas largas + granulado. Periódica em DIRT_PERIOD."""
    um, vm = u % DIRT_PERIOD, v % DIRT_PERIOD
    broad = fbm(um, vm, 32, DIRT_PERIOD, seed=11, octaves=3)
    tone = 1 + np.floor(broad * 3.2).astype(np.int64)
    grain = hash2(um, vm, 5)
    tone = tone - (grain < 0.10) + (grain > 0.93)
    pebble = hash2(um // 2, vm // 2, 9) > 0.985
    return np.where(pebble, tone + 2, tone)


def flagstone_layout(size: int, seed: int) -> dict[str, np.ndarray]:
    """Calçamento de lajes irregulares em fiadas, periódico em ``size`` unidades."""
    rng = np.random.default_rng(seed)

    def split(total: int, choices: list[int]) -> list[int]:
        parts: list[int] = []
        while sum(parts) < total:
            parts.append(int(rng.choice(choices)))
        overflow = sum(parts) - total
        parts[-1] -= overflow
        if parts[-1] < min(choices) // 2 and len(parts) > 1:
            tail = parts.pop()
            parts[-1] += tail
        return parts

    stone = np.zeros((size, size), dtype=np.int64)
    bounds: list[tuple[int, int, int, int]] = []
    v0 = 0
    for band in split(size, [9, 11, 12, 14, 16, 19]):
        offset = int(rng.integers(0, 16))
        u0 = offset
        for length in split(size, [11, 14, 16, 18, 22, 26, 31]):
            us = np.arange(u0, u0 + length) % size
            stone[np.ix_(us, np.arange(v0, v0 + band))] = len(bounds)
            bounds.append((u0 % size, length, v0, band))
            u0 += length
        v0 += band
    data = np.array(bounds)
    return {"stone": stone, "u0": data[:, 0], "len_u": data[:, 1], "v0": data[:, 2], "len_v": data[:, 3]}


def courtyard(tiles: int = 8, seed: int = 4) -> np.ndarray:
    """Pátio de lajes gastas: trechos intactos, lajes faltando, terra e musgo."""
    size = tiles * TILE_UNITS
    cu, cv, inside = iso_block_coords(tiles)
    u, v = cu % size, cv % size
    layout = flagstone_layout(size, seed)
    sid = layout["stone"][u, v]
    count = len(layout["u0"])
    ids = np.arange(count)

    # Distância (em unidades) até cada borda da laje.
    near_u = (u - layout["u0"][sid]) % size
    far_u = layout["len_u"][sid] - 1 - near_u
    near_v = v - layout["v0"][sid]
    far_v = layout["len_v"][sid] - 1 - near_v

    center_u = (layout["u0"] + layout["len_u"] / 2) % size
    center_v = layout["v0"] + layout["len_v"] / 2
    wear = fbm(center_u, center_v, 64, size, seed=21, octaves=2)
    luck = hash2(ids, ids * 7 + 3, 31)
    missing = (wear > 0.60) | (luck < 0.03)
    broken = (~missing) & ((wear > 0.54) | (luck > 0.93))

    base = 3 + np.round((hash2(ids, ids + 1, 41) - 0.5) * 2.6).astype(np.int64)
    kind = hash2(ids, ids * 3 + 5, 51)
    chip = np.where(broken, 3 + (hash2(ids, ids, 61) * 4).astype(np.int64), (hash2(ids, ids, 71) * 2.2).astype(np.int64))

    gap = (far_u == 0) | (far_v == 0)
    corner = np.minimum.reduce([near_u + near_v, far_u + far_v, near_u + far_v, far_u + near_v])
    chipped = corner < chip[sid]
    # Lajes quebradas perdem um canto inteiro, com borda irregular.
    bite = broken[sid] & ((near_u + far_v + (hash2(u // 2, v // 2, 81) * 3).astype(np.int64)) < layout["len_v"][sid] * 0.7)
    is_stone = ~missing[sid] & ~gap & ~chipped & ~bite

    tone = base[sid].copy()
    tone = tone + (near_u == 0) - ((far_u == 1) | (far_v == 1)).astype(np.int64) * (hash2(u, v, 3) < 0.5)
    grain = hash2(u, v, 91)
    tone = tone - (grain < 0.08) + (grain > 0.95)
    tone = tone - (fbm(u, v, 20, size, seed=101, octaves=2) > 0.62)
    # Rachaduras em algumas lajes.
    cracked = hash2(ids, ids * 5, 111) < 0.16
    slope = (hash2(ids, ids, 121) - 0.5)[sid] * 1.6
    wobble = 1.5 * np.sin(near_v * 0.9 + sid)
    crack = cracked[sid] & (np.abs((near_u - layout["len_u"][sid] / 2) + slope * (near_v - layout["len_v"][sid] / 2) + wobble) < 0.8)
    tone = np.where(crack, tone - 2, tone)

    # Terra onde não há pedra; mais escura à sombra das lajes vizinhas.
    dirt = dirt_tone(u, v)
    damp = fbm(u, v, 48, size, seed=131, octaves=2)
    mossy_gap = ~is_stone & (damp > 0.52) & (hash2(u, v, 141) < 0.75)
    moss_creep = is_stone & (damp > 0.60) & (np.minimum.reduce([near_u, far_u, near_v, far_v]) <= 2) & (hash2(u, v, 151) < 0.45)
    gap_tone = np.where(missing[sid] | bite, dirt, np.minimum(dirt, 1))

    warm = (kind < 0.22)[sid]
    dark = (kind > 0.90)[sid]
    shape = cu.shape
    rgb = colorize(
        [
            (~is_stone, "dirt", gap_tone),
            (mossy_gap, "moss", 1 + (hash2(u, v, 161) * 2.4).astype(np.int64)),
            (is_stone & ~warm & ~dark, "stone", tone),
            (is_stone & warm, "stone_warm", tone),
            (is_stone & dark, "stone_dark", tone + 1),
            (moss_creep, "moss", 2 + (hash2(u, v, 171) * 2).astype(np.int64)),
        ],
        shape,
    )
    rgb = _grass_tufts(rgb, u, v, ~is_stone & (missing[sid] | bite), density=0.02, seed=181)
    return _finish(rgb, inside)


def earth(tiles: int = 4) -> np.ndarray:
    """Terra morta fora dos muros: barro escuro, capim seco e raízes."""
    size = tiles * TILE_UNITS
    cu, cv, inside = iso_block_coords(tiles)
    u, v = cu % size, cv % size
    tone = dirt_tone(u, v) - 1
    patch = fbm(u, v, 40, size, seed=201, octaves=2)
    dry = (patch > 0.57) & (hash2(u, v, 211) < 0.55)
    root = np.abs(np.sin(u * 0.11 + 3 * fbm(u, v, 24, size, seed=221)) - 0.2) < 0.035
    rgb = colorize(
        [
            (np.ones_like(inside), "dirt", tone),
            (dry, "grass_dead", 1 + (hash2(u, v, 231) * 2).astype(np.int64)),
            (root & (patch < 0.5), "wood", 1),
        ],
        cu.shape,
    )
    rgb = _grass_tufts(rgb, u, v, patch > 0.5, density=0.05, seed=241)
    return _finish(rgb, inside)


def chapel(tiles: int = 4, seed: int = 9) -> np.ndarray:
    """Piso da capela: ladrilhos em xadrez, gastos, alguns partidos."""
    size = tiles * TILE_UNITS
    cu, cv, inside = iso_block_coords(tiles)
    u, v = cu % size, cv % size
    cell = 16
    tu, tv = u // cell, v // cell
    lu, lv = u % cell, v % cell
    light = (tu + tv) % 2 == 0
    luck = hash2(tu, tv, seed)
    gone = luck < 0.07
    gap = (lu == cell - 1) | (lv == cell - 1)
    chip = np.minimum.reduce([lu + lv, (cell - 1 - lu) + (cell - 1 - lv)]) < (hash2(tu, tv, seed + 1) * 4).astype(np.int64)
    is_tile = ~gone & ~gap & ~chip
    tone = np.where(light, 4, 2) + (lu == 0) - (hash2(u, v, seed + 2) < 0.09) + (hash2(u, v, seed + 3) > 0.96)
    tone = tone - (fbm(u, v, 24, size, seed=seed + 4, octaves=2) > 0.6)
    # Losango gravado no centro dos ladrilhos claros.
    ring = np.maximum(np.abs(lu - 7), np.abs(lv - 7))
    inlay = light & (ring == 3)
    crack = (luck > 0.82) & (np.abs(lu - lv + 2 * np.sin(lv * 0.8 + tu)) < 0.8)
    tone = np.where(crack | inlay, tone - 2, tone)
    rgb = colorize(
        [
            (~is_tile, "dirt", np.minimum(dirt_tone(u, v), 1 + gone.astype(np.int64) * 2)),
            (is_tile & light, "stone_warm", tone),
            (is_tile & ~light, "stone_dark", tone + 1),
        ],
        cu.shape,
    )
    return _finish(rgb, inside)


def _grass_tufts(rgb: np.ndarray, u: np.ndarray, v: np.ndarray, where: np.ndarray, density: float, seed: int) -> np.ndarray:
    """Capim seco: traços verticais de 2-3 px (na tela), só onde ``where``."""
    ramp = RAMPS["grass_dead"]
    roots = where & (hash2(u, v, seed) < density)
    out = rgb.copy()
    for y, x in zip(*np.nonzero(roots)):
        blades = 2 + int(hash2(x, y, seed + 1) * 2)
        for step in range(blades):
            if y - step >= 0:
                out[y - step, x] = ramp[1 + step]
    return out


def _finish(rgb: np.ndarray, inside: np.ndarray) -> np.ndarray:
    rgba = np.dstack([rgb, np.where(inside, 255, 0).astype(np.uint8)])
    rgba[~inside] = 0
    return rgba


# --- Corte em tiles ---------------------------------------------------------------

def slice_tiles(block: np.ndarray, tiles: int) -> np.ndarray:
    """Bloco iso -> atlas em grade: o tile (x, y) fica na célula (coluna x, linha y)."""
    atlas = np.zeros((tiles * TILE_H, tiles * TILE_W, 4), dtype=np.uint8)
    cu, cv, inside = iso_block_coords(tiles)
    for ty in range(tiles):
        for tx in range(tiles):
            mask = inside & (cu // TILE_UNITS == tx) & (cv // TILE_UNITS == ty)
            ys, xs = np.nonzero(mask)
            left = (tx - ty) * (TILE_W // 2) + tiles * TILE_W // 2 - TILE_W // 2
            top = (tx + ty) * (TILE_H // 2)
            atlas[ys - top + ty * TILE_H, xs - left + tx * TILE_W] = block[ys, xs]
    return atlas


TERRAINS = {
    "courtyard": (courtyard, 8),
    "earth": (earth, 4),
    "chapel": (chapel, 4),
}


def main(preview_dir=None) -> None:
    print("Chão:")
    meta = {"tile_size": [TILE_W, TILE_H], "terrains": {}}
    for name, (builder, tiles) in TERRAINS.items():
        block = builder(tiles)
        save_png(slice_tiles(block, tiles), ASSETS / "tilesets" / f"ground_{name}.png")
        meta["terrains"][name] = {"texture": f"ground_{name}.png", "period": tiles}
        if preview_dir:
            save_png(block, preview_dir / f"ground_{name}_block.png")
    save_json(meta, ASSETS / "tilesets" / "ground.json")


if __name__ == "__main__":
    import sys
    from pathlib import Path
    main(Path(sys.argv[1]) if len(sys.argv) > 1 else None)
