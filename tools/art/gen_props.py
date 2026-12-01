"""Gera os props do cenário em visão lateral (assets/tilesets/props.png + props.json).

Cada peça é um modelo de voxels (ver voxel.py), desenhado de frente com o
topo achatado. O JSON guarda, por peça, o recorte no atlas, a âncora (pixel
que fica na linha do chão, no meio da frente da base) e o tamanho da base
(largura, profundidade).
"""
from __future__ import annotations

import numpy as np

from common import ASSETS, OUTLINE, RAMPS, crop_to_content, hash2, pack_atlas, save_json, save_png, value_noise
from voxel import LEFT, RIGHT, TOP, VoxelModel, capsule, cylinder, ellipsoid

#: Lado (em unidades de chão) da célula de parede: meio tile.
CELL = 16
#: Os modelos foram feitos para heróis de ~32 px; hoje eles têm ~64 px.
SCALE = 2
PROPS: dict[str, dict] = {}
SPRITES: dict[str, np.ndarray] = {}


def register(name: str, model: VoxelModel, footprint: tuple[int, int] | None, kind: str = "prop",
             center: tuple[float, float] | None = None, outline: bool = True, light: dict | None = None,
             shadow: bool = True) -> None:
    """Renderiza o modelo e registra a peça. ``footprint`` = (u, v) da colisão."""
    size_u, size_v, _ = model.size
    center = center or (size_u / 2, size_v / 2)
    model = detailed(model.scaled(SCALE), len(PROPS))
    image = model.render_front(ground_shadow=shadow)
    if outline:
        image = add_outline(image)
    image, anchor = crop_to_content(image, model.anchor_front(center[0] * SCALE, size_v * SCALE))
    SPRITES[name] = image
    PROPS[name] = {
        "anchor": list(anchor),
        "footprint": [footprint[0] * SCALE, footprint[1] * SCALE] if footprint else None,
        "height": int(np.nonzero(model.mat.any(axis=(0, 1)))[0].max() + 1),
        "kind": kind,
    }
    if light:
        PROPS[name]["light"] = {**light, "height": light.get("height", 0) * SCALE, "radius": round(light["radius"] * 1.4)}


def detailed(model: VoxelModel, seed: int) -> VoxelModel:
    """Quebra os blocos 2x2 da ampliação: grão fino de tom e quinas roídas."""
    u, v, z = int_grid(model)
    grain = hash2(u * 7 + z * 13, v * 5 + z * 3, seed + 90)
    delta = (grain > 0.86).astype(np.int16) - (grain < 0.14).astype(np.int16)
    for face in (TOP, LEFT, RIGHT):
        model.add_tone(face, delta)
    # Quinas: tira um voxel das arestas expostas, aqui e ali.
    solid = np.pad(model.mat > 0, 1)
    neighbors = sum(solid[1 + du:solid.shape[0] - 1 + du, 1 + dv:solid.shape[1] - 1 + dv, 1 + dz:solid.shape[2] - 1 + dz].astype(np.int8)
                    for du, dv, dz in ((1, 0, 0), (-1, 0, 0), (0, 1, 0), (0, -1, 0), (0, 0, 1), (0, 0, -1)))
    corner = (neighbors <= 3) & (hash2(u + z * 31, v + z * 17, seed + 91) < 0.5) & (z > 0)
    emissive = np.isin(model.mat, list(model.emissive)) if model.emissive else np.zeros_like(corner)
    model.mat[corner & ~emissive] = 0
    return model


def add_outline(image: np.ndarray) -> np.ndarray:
    """Contorno escuro de 1 px em volta da silhueta (não cobre a sombra)."""
    solid = image[..., 3] == 255
    padded = np.pad(solid, 1)
    near = padded[:-2, 1:-1] | padded[2:, 1:-1] | padded[1:-1, :-2] | padded[1:-1, 2:]
    out = image.copy()
    out[near & ~solid] = (*OUTLINE, 255)
    return out


def int_grid(model: VoxelModel) -> tuple[np.ndarray, np.ndarray, np.ndarray]:
    return np.meshgrid(*(np.arange(n) for n in model.size), indexing="ij")


# --- Texturas ---------------------------------------------------------------------

def brick_texture(model: VoxelModel, seed: int, course: int = 5, length: int = 8) -> None:
    """Fiadas de pedra nas faces e juntas no topo. Repete a cada ``length``."""
    u, v, z = int_grid(model)
    row = z // course
    mortar = z % course == course - 1
    for face, along in ((LEFT, u), (RIGHT, v)):
        shifted = along + (row % 2) * (length // 2)
        joint = shifted % length == length - 1
        brick = hash2(shifted // length + seed * 13, row * 7 + face, seed)
        tone = np.round((brick - 0.5) * 2.2).astype(np.int16)
        tone = np.where(mortar | joint, -2, tone)
        tone = tone - (hash2(along + z * 31, z + face * 5, seed + 1) < 0.07)
        model.add_tone(face, tone)
    top = -((u % length == length - 1) | (v % length == length - 1)).astype(np.int16)
    top = top - (hash2(u, v, seed + 2) < 0.1)
    model.add_tone(TOP, top)


def grain_texture(model: VoxelModel, seed: int, plank: int = 4) -> None:
    """Madeira: tábuas verticais com veio."""
    u, v, z = int_grid(model)
    for face, along in ((LEFT, u), (RIGHT, v)):
        tone = np.round((hash2(along // plank, face, seed) - 0.5) * 2).astype(np.int16)
        tone = np.where(along % plank == plank - 1, -2, tone) - (hash2(along, z // 3, seed + 1) < 0.12)
        model.add_tone(face, tone)
    model.add_tone(TOP, -(u % plank == plank - 1).astype(np.int16))


def speckle(model: VoxelModel, seed: int, amount: float = 0.1, strength: int = 1) -> None:
    u, v, z = int_grid(model)
    for face in (TOP, LEFT, RIGHT):
        noise = hash2(u + z * 17 + face * 3, v + z * 29, seed)
        model.add_tone(face, strength * ((noise > 1 - amount / 2).astype(np.int16) - (noise < amount).astype(np.int16)))


def moss_patches(model: VoxelModel, seed: int, line: float = 8.0, amount: float = 0.5) -> None:
    """Musgo subindo da base e deitado nos topos."""
    u, v, z = int_grid(model)
    creep = line * value_noise(u + v, z * 0 + seed, 6, seed=seed) + 2
    mask = (model.mat > 0) & (z < creep) & (hash2(u + z * 13, v + z * 7, seed) < amount)
    model.fill(mask, "moss", -1)


def stone_gradient(model: VoxelModel) -> None:
    """Paredes altas ficam um pouco mais claras no alto (luz) e sujas embaixo."""
    _, _, z = int_grid(model)
    for face in (LEFT, RIGHT):
        model.add_tone(face, -(z < 6).astype(np.int16))


# --- Paredes ------------------------------------------------------------------------

def wall(height: int, seed: int, ruined: bool, mossy: bool = False, material: str = "stone") -> VoxelModel:
    model = VoxelModel(CELL, CELL, height + 6)
    model.box(0, 0, 0, CELL, CELL, height, material)
    brick_texture(model, seed)
    stone_gradient(model)
    u, v, z = int_grid(model)
    if ruined:
        # Topo quebrado em degraus de meia pedra.
        column = hash2(u // 4 + seed, v // 4, seed + 5)
        slope = value_noise(u + seed * 9, v, 10, seed=seed)
        top = height - np.round((column * 0.6 + slope * 0.8) * 9).astype(np.int64)
        model.mat[z >= np.maximum(top, 3)] = 0
    else:
        # Remate: fiada de cima um pouco saliente em tom.
        cap = z >= height - 3
        for face in (LEFT, RIGHT):
            model.add_tone(face, cap.astype(np.int16))
    if mossy:
        moss_patches(model, seed, line=height * 0.45)
    speckle(model, seed + 3, 0.05)
    return model


def build_walls() -> None:
    specs = [("wall_full", 42, False), ("wall_high", 34, True), ("wall_mid", 24, True),
             ("wall_low", 14, True), ("wall_stub", 7, True)]
    for name, height, ruined in specs:
        for variant in range(3):
            seed = sum(ord(c) for c in name) + variant * 11
            material = "stone_warm" if variant == 2 else "stone"
            model = wall(height, seed, ruined, mossy=variant == 1, material=material)
            register(f"{name}_{variant}", model, (CELL, CELL), kind="wall", outline=False)


def palisade(axis: int, seed: int, broken: bool) -> VoxelModel:
    """Paliçada de estacas ao longo de u (axis 0) ou v (axis 1)."""
    model = VoxelModel(CELL, CELL, 30)
    grid = model.grid()
    for i in range(4):
        along = 2 + i * 4
        luck = float(hash2(i, seed, 7))
        height = 21 + int(luck * 6)
        if broken and luck < 0.55:
            height = 5 + int(luck * 14)
        lean = (float(hash2(i, seed, 9)) - 0.5) * (4 if broken else 1.5)
        a = (along, 8, 0) if axis == 0 else (8, along, 0)
        b = (along + lean, 8 + lean * 0.3, height) if axis == 0 else (8 + lean * 0.3, along + lean, height)
        model.fill(capsule(grid, a, b, 2.1, 1.0 if not broken or luck >= 0.55 else 1.8), "wood", int(luck * 2) - 1)
    # Travessa amarrando as estacas.
    rail = (slice(0, CELL), slice(8, 10), slice(10, 12)) if axis == 0 else (slice(8, 10), slice(0, CELL), slice(10, 12))
    if not broken:
        model.mat[rail] = model.material("leather")
    speckle(model, seed, 0.12)
    return model


def build_palisades() -> None:
    for axis, tag in ((0, "u"), (1, "v")):
        for variant in range(2):
            register(f"palisade_{tag}_{variant}", palisade(axis, 3 + variant * 5, False), (CELL, 6) if axis == 0 else (6, CELL), kind="wall", outline=False)
        register(f"palisade_{tag}_broken", palisade(axis, 23, True), (CELL, 6) if axis == 0 else (6, CELL), kind="wall", outline=False)


# --- Colunas e pedra ------------------------------------------------------------------

def pillar(height: int, seed: int, broken: bool) -> VoxelModel:
    model = VoxelModel(CELL, CELL, height + 4)
    grid = model.grid()
    u, v, z = int_grid(model)
    model.box(1, 1, 0, 15, 15, 4, "stone")
    model.box(2, 2, 4, 14, 14, 6, "stone", 1)
    model.fill(cylinder(grid, 8, 8, 5.0, 6, height), "stone")
    # Caneluras: tom alterna em volta do fuste.
    angle = np.arctan2(v - 7.5, u - 7.5)
    flute = (np.floor(angle / (np.pi / 5)) % 2 == 0) & (z >= 6)
    for face in (LEFT, RIGHT):
        model.add_tone(face, -flute.astype(np.int16))
    for ring in range(14, height - 4, 12):
        for face in (LEFT, RIGHT):
            model.add_tone(face, -2 * (z == ring).astype(np.int16))
    if broken:
        cut = height - 6 + np.round(5 * value_noise(u + seed, v, 4, seed=seed)).astype(np.int64)
        model.mat[z >= cut] = 0
    else:
        model.box(2, 2, height - 6, 14, 14, height - 4, "stone", 1)
        model.box(1, 1, height - 4, 15, 15, height, "stone", 1)
    speckle(model, seed, 0.08)
    moss_patches(model, seed, line=7, amount=0.35)
    return model


def pillar_fallen(seed: int) -> VoxelModel:
    model = VoxelModel(40, 16, 14)
    grid = model.grid()
    model.fill(capsule(grid, (6, 8, 5), (20, 8, 5), 5.0), "stone")
    model.fill(capsule(grid, (25, 9, 5), (34, 7, 5), 5.0), "stone", -1)
    u, v, z = int_grid(model)
    model.mat[z >= 10] = 0
    for face in (LEFT, RIGHT, TOP):
        model.add_tone(face, -2 * ((u == 13) | (u == 29)).astype(np.int16))
    speckle(model, seed, 0.1)
    moss_patches(model, seed, line=5, amount=0.4)
    return model


def rubble(seed: int, size: int = 18, peak: float = 6.0) -> VoxelModel:
    """Monte de pedras soltas."""
    model = VoxelModel(size, size, int(peak) + 4)
    grid = model.grid()
    rng = np.random.default_rng(seed)
    for _ in range(9):
        r = rng.uniform(1.6, 3.6)
        cu, cv = rng.uniform(r + 1, size - r - 1, 2)
        spread = np.hypot(cu - size / 2, cv - size / 2) / (size / 2)
        cz = max(0.0, (1 - spread) * peak * rng.uniform(0.4, 1.0) - 1)
        material = rng.choice(["stone", "stone", "stone_warm", "stone_dark"])
        box = (np.abs(grid[0] - cu) < r) & (np.abs(grid[1] - cv) < r * rng.uniform(0.6, 1.0)) & (grid[2] >= 0) & (grid[2] < cz + r)
        model.fill(box, str(material), int(rng.integers(-1, 2)))
    speckle(model, seed, 0.1)
    return model


def gravestone(kind: str, seed: int) -> VoxelModel:
    model = VoxelModel(16, 12, 26)
    grid = model.grid()
    u, v, z = int_grid(model)
    if kind == "cross":
        model.box(6, 5, 0, 10, 8, 22, "stone")
        model.box(2, 5, 13, 14, 8, 17, "stone")
        model.box(4, 4, 0, 12, 9, 3, "stone_dark", 1)
    elif kind == "slab":
        model.box(3, 5, 0, 13, 8, 15, "stone")
        model.fill(cylinder(grid, 8, 6.5, 5.0, 0, 30) & (grid[1] > 5) & (grid[1] < 8) & (ellipsoid(grid, (8, 6.5, 14), (5, 9, 5))), "stone")
        for face in (LEFT, RIGHT):
            model.add_tone(face, -2 * ((z == 9) | (z == 12)).astype(np.int16) * ((u > 4) & (u < 12)))
    else:  # tombada
        model.fill(capsule(grid, (4, 6, 0), (11, 7, 12), 2.2) | ((np.abs(grid[1] - 6.5 - (grid[2] * 0.08)) < 1.6) & (np.abs(grid[0] - 5 - grid[2] * 0.45) < 4.5) & (grid[2] < 14)), "stone", -1)
    speckle(model, seed, 0.1)
    moss_patches(model, seed, line=6, amount=0.45)
    return model


def grave_mound(seed: int) -> VoxelModel:
    model = VoxelModel(30, 16, 6)
    grid = model.grid()
    model.fill(ellipsoid(grid, (15, 8, -1), (13, 6.5, 5.5)), "dirt", 1)
    speckle(model, seed, 0.25)
    return model


def well(seed: int) -> VoxelModel:
    model = VoxelModel(30, 30, 40)
    grid = model.grid()
    u, v, z = int_grid(model)
    ring = cylinder(grid, 15, 15, 13, 0, 10) & ~cylinder(grid, 15, 15, 9, 3, 40)
    model.fill(ring, "stone")
    brick_texture(model, seed, course=5, length=6)
    model.fill(cylinder(grid, 15, 15, 9, 0, 3), "water", -2)
    # Armação de madeira quebrada: um poste inteiro, um partido, e a trave caída.
    model.fill(capsule(grid, (3, 15, 8), (3, 15, 34), 1.5), "wood")
    model.fill(capsule(grid, (27, 15, 8), (27, 15, 19), 1.5), "wood", -1)
    model.fill(capsule(grid, (3, 15, 33), (20, 15, 27), 1.3), "wood", 1)
    model.fill(capsule(grid, (12, 15, 30), (12, 15, 20), 0.6), "leather")
    speckle(model, seed + 1, 0.08)
    moss_patches(model, seed, line=8, amount=0.5)
    return model


def statue(seed: int, headless: bool) -> VoxelModel:
    """Santa encapuzada sem rosto, sobre pedestal. A fé daqui não salvou ninguém."""
    model = VoxelModel(20, 20, 60)
    grid = model.grid()
    u, v, z = int_grid(model)
    model.box(2, 2, 0, 18, 18, 4, "stone_dark", 1)
    model.box(4, 4, 4, 16, 16, 14, "stone")
    model.box(3, 3, 14, 17, 17, 16, "stone", 1)
    robe = capsule(grid, (10, 10, 16), (10, 10, 38), 6.0, 3.6)
    model.fill(robe, "stone")
    # Dobras do manto.
    fold = ((u + v) % 3 == 0) & (z > 16) & (z < 36)
    for face in (LEFT, RIGHT):
        model.add_tone(face, -fold.astype(np.int16))
    model.fill(capsule(grid, (7, 13, 36), (10.5, 14.5, 30), 1.7), "stone", 1)   # braços cruzados
    model.fill(capsule(grid, (13, 7, 36), (14.5, 10.5, 30), 1.7), "stone", 1)
    model.fill(ellipsoid(grid, (10, 10, 39), (5.2, 5.2, 3.2)), "stone")           # ombros
    if not headless:
        model.fill(ellipsoid(grid, (10, 10, 45), (4.2, 4.2, 4.8)), "stone", 1)   # capuz
        model.fill(ellipsoid(grid, (12, 12, 44.5), (2.6, 2.6, 3.0)), "stone_dark", -2)  # rosto vazio
    else:
        model.mat[(z >= 41 + np.round(2 * hash2(u, v, seed)).astype(np.int64))] = 0
    speckle(model, seed, 0.1)
    moss_patches(model, seed, line=22, amount=0.3)
    # Lágrimas de sangue seco escorrendo do rosto.
    if not headless:
        model.fill((model.mat > 0) & (np.abs(u - v) <= 1) & (u + v >= 23) & (z > 30) & (z < 43) & (hash2(u, z, seed) < 0.6), "blood", 1)
    return model


def altar(seed: int) -> VoxelModel:
    model = VoxelModel(34, 18, 24)
    grid = model.grid()
    u, v, z = int_grid(model)
    model.box(1, 1, 0, 33, 17, 3, "stone_dark", 1)
    model.box(4, 4, 3, 30, 14, 11, "stone")
    brick_texture(model, seed, course=4, length=9)
    model.box(2, 2, 11, 32, 16, 14, "stone_warm", 1)
    # Sangue velho escorrendo da mesa.
    spill = (model.mat > 0) & (value_noise(u, v, 5, seed=seed) > 0.52) & (z >= 6 + np.round(5 * hash2(u, v, seed)).astype(np.int64)) & (u > 9) & (u < 26)
    model.fill(spill, "blood", 0)
    for cu, cv, height in ((5, 5, 5), (7, 12, 3), (28, 6, 6), (29, 12, 4)):
        model.fill(cylinder(grid, cu, cv, 1.1, 14, 14 + height), "bone", 0)
        model.fill(cylinder(grid, cu, cv, 1.1, 14 + height, 15 + height), "fire", 2, emissive=True)
    model.fill(ellipsoid(grid, (17, 9, 16), (3, 3, 2.6)), "bone", 0)  # crânio sobre o altar
    model.mat[16, 11:13, 15:17] = model.material("stone_dark")
    model.mat[19, 11:13, 15:17] = model.material("stone_dark")
    return model


# --- Madeira e ferro --------------------------------------------------------------------

def barrel(seed: int, broken: bool) -> VoxelModel:
    model = VoxelModel(14, 14, 18)
    grid = model.grid()
    u, v, z = int_grid(model)
    bulge = 5.6 + 0.9 * np.sin(np.clip(grid[2] / 14, 0, 1) * np.pi)
    body = ((grid[0] - 7) ** 2 + (grid[1] - 7) ** 2 <= bulge ** 2) & (grid[2] < 14)
    model.fill(body, "wood")
    stave = ((np.arctan2(v - 6.5, u - 6.5) / (np.pi / 6)).astype(np.int64) % 2 == 0)
    for face in (LEFT, RIGHT):
        model.add_tone(face, -stave.astype(np.int16))
    model.fill(body & ((z == 3) | (z == 10)), "iron", 2)
    model.fill(cylinder(grid, 7, 7, 4.6, 13, 14), "wood", -2)
    if broken:
        model.mat[(z > 5 + np.round(6 * hash2(u // 2, v // 2, seed)).astype(np.int64))] = 0
        model.fill(cylinder(grid, 7, 7, 4.2, 0, 4), "wood", -2)
    speckle(model, seed, 0.08)
    return model


def crate(seed: int) -> VoxelModel:
    model = VoxelModel(14, 14, 14)
    u, v, z = int_grid(model)
    model.box(1, 1, 0, 13, 13, 11, "wood")
    grain_texture(model, seed, plank=4)
    frame = (z == 0) | (z == 10)
    for face, along in ((LEFT, u), (RIGHT, v)):
        edge = frame | (along == 1) | (along == 12) | (np.abs((along - 1) - z) < 1)
        model.add_tone(face, 2 * edge.astype(np.int16))
    rim = (u == 1) | (u == 12) | (v == 1) | (v == 12)
    model.add_tone(TOP, rim.astype(np.int16))
    speckle(model, seed, 0.06)
    return model


def dead_tree(seed: int, height: int = 54) -> VoxelModel:
    size = 44
    model = VoxelModel(size, size, height + 8)
    grid = model.grid()
    rng = np.random.default_rng(seed)
    c = size / 2
    top = (c + rng.uniform(-3, 3), c + rng.uniform(-3, 3), height * 0.62)
    model.fill(capsule(grid, (c, c, 0), top, 3.6, 2.0), "wood", -1)
    for angle in rng.uniform(0, 2 * np.pi, 4):  # raízes
        model.fill(capsule(grid, (c, c, 2), (c + 7 * np.cos(angle), c + 7 * np.sin(angle), 0), 1.8, 0.8), "wood", -1)

    def branch(start: tuple[float, float, float], direction: np.ndarray, length: float, radius: float, depth: int) -> None:
        end = tuple(np.array(start) + direction * length)
        model.fill(capsule(grid, start, end, radius, max(radius * 0.55, 0.55)), "wood", -1 if depth < 2 else -2)
        if depth >= 3:
            return
        for _ in range(2):
            turn = direction + rng.normal(0, 0.55, 3)
            turn[2] = abs(turn[2]) * 0.8 + 0.25
            branch(end, turn / np.linalg.norm(turn), length * rng.uniform(0.55, 0.8), radius * 0.6, depth + 1)

    for angle in rng.uniform(0, 2 * np.pi, 3) + np.array([0.0, 2.1, 4.2]):
        heading = np.array([np.cos(angle), np.sin(angle), 0.9])
        branch(top, heading / np.linalg.norm(heading), height * 0.28, 1.5, 0)
    speckle(model, seed, 0.2)
    return model


def stump(seed: int) -> VoxelModel:
    model = VoxelModel(16, 16, 10)
    grid = model.grid()
    u, v, z = int_grid(model)
    model.fill(cylinder(grid, 8, 8, 4.5, 0, 7), "wood", -1)
    for angle in (0.4, 2.3, 4.4):
        model.fill(capsule(grid, (8, 8, 2), (8 + 7 * np.cos(angle), 8 + 7 * np.sin(angle), 0), 1.8, 0.8), "wood", -1)
    model.mat[z >= 5 + np.round(2 * hash2(u // 2, v, seed)).astype(np.int64)] = 0
    model.add_tone(TOP, 2 * (((u - 8) ** 2 + (v - 8) ** 2) < 12).astype(np.int16))
    speckle(model, seed, 0.15)
    return model


def skull(model: VoxelModel, grid: tuple, center: tuple[float, float, float], facing: tuple[int, int] = (1, 1)) -> None:
    """Crânio pequeno (3 de raio) olhando para a câmera."""
    cu, cv, cz = center
    model.fill(ellipsoid(grid, center, (2.8, 2.8, 2.6)), "bone")
    model.fill(ellipsoid(grid, (cu + 0.8 * facing[0], cv + 0.8 * facing[1], cz - 2.2), (1.9, 1.9, 1.4)), "bone", -1)
    dark = model.material("iron")
    iu, iv, iz = int(cu), int(cv), int(cz)
    # Órbitas: uma em cada face visível.
    model.mat[iu + 2, iv - 1:iv + 1, iz - 1:iz + 1] = dark
    model.mat[iu - 1:iu + 1, iv + 2, iz - 1:iz + 1] = dark
    model.tone[:, iu + 2, iv - 1:iv + 1, iz - 1:iz + 1] = -2
    model.tone[:, iu - 1:iu + 1, iv + 2, iz - 1:iz + 1] = -2


def skull_pile(seed: int) -> VoxelModel:
    model = VoxelModel(24, 24, 18)
    grid = model.grid()
    rng = np.random.default_rng(seed)
    model.fill(ellipsoid(grid, (12, 12, 0), (10, 10, 7)), "bone", -2)
    spots = [(12, 12, 9), (7, 13, 5), (15, 8, 5), (16, 15, 5), (9, 8, 4), (12, 18, 3), (18, 11, 3), (6, 17, 2)]
    for cu, cv, cz in spots:
        skull(model, grid, (cu + rng.uniform(-0.5, 0.5), cv + rng.uniform(-0.5, 0.5), cz + 2))
    speckle(model, seed, 0.12)
    return model


def stake(seed: int, with_body: bool) -> VoxelModel:
    """Estaca com crânio: aviso deixado por quem veio antes."""
    model = VoxelModel(16, 16, 40)
    grid = model.grid()
    lean = 1.5 if seed % 2 else -1.5
    model.fill(capsule(grid, (8, 8, 0), (8 + lean, 8, 30), 1.4, 0.9), "wood", -1)
    skull(model, grid, (8 + lean, 8, 32))
    if with_body:
        model.fill(capsule(grid, (8 + lean * 0.6, 8, 17), (8 + lean * 0.8, 8.5, 26), 3.0, 2.4), "rags", 0)
        model.fill(capsule(grid, (6, 9, 22), (4.5, 10.5, 12), 1.0), "bone", -1)
        model.fill(capsule(grid, (10.5, 7.5, 22), (12, 6, 13), 1.0), "bone", -1)
        model.fill(capsule(grid, (8, 8.5, 17), (7, 9, 8), 1.0), "bone", -2)
    speckle(model, seed, 0.12)
    return model


def gibbet(seed: int) -> VoxelModel:
    """Forca com gaiola de ferro. Alguém ainda está lá dentro."""
    model = VoxelModel(30, 16, 66)
    grid = model.grid()
    u, v, z = int_grid(model)
    model.box(4, 5, 0, 10, 11, 3, "stone_dark", 1)
    model.fill(capsule(grid, (7, 8, 0), (7, 8, 60), 1.7, 1.4), "wood", -1)
    model.fill(capsule(grid, (7, 8, 59), (24, 8, 59), 1.3), "wood", 0)
    model.fill(capsule(grid, (7, 8, 47), (15, 8, 58), 1.0), "wood", -1)
    model.fill(capsule(grid, (21, 8, 58), (21, 8, 50), 0.55), "iron", 2)
    cage = cylinder(grid, 21, 8, 4.6, 26, 50) & ~cylinder(grid, 21, 8, 3.6, 27, 49)
    bars = cage & ((((np.arctan2(v - 7.5, u - 20.5) / (np.pi / 4)).round().astype(np.int64)) % 2 == 0) | (z == 26) | (z == 37) | (z == 49))
    model.fill(bars, "iron", 2)
    model.fill(capsule(grid, (21, 8, 29), (21, 8, 39), 2.2, 1.8), "rags", 0)
    model.fill(ellipsoid(grid, (21, 8, 43), (2.3, 2.3, 2.4)), "bone", 0)
    model.fill(capsule(grid, (21, 8, 28), (22, 9, 21), 0.8), "bone", -1)  # perna pendurada
    speckle(model, seed, 0.1)
    return model


def brazier_base(seed: int) -> VoxelModel:
    model = VoxelModel(16, 16, 20)
    grid = model.grid()
    model.fill(cylinder(grid, 8, 8, 4.5, 0, 2), "iron", 1)
    model.fill(capsule(grid, (8, 8, 2), (8, 8, 11), 1.4), "iron", 2)
    for angle in (0.8, 2.9, 5.0):
        model.fill(capsule(grid, (8, 8, 7), (8 + 5 * np.cos(angle), 8 + 5 * np.sin(angle), 0), 0.8), "iron", 1)
    bowl = ellipsoid(grid, (8, 8, 16), (6.5, 6.5, 5.5)) & (grid[2] < 16) & ~(ellipsoid(grid, (8, 8, 16), (5.2, 5.2, 4)))
    model.fill(bowl, "iron", 2)
    model.fill(cylinder(grid, 8, 8, 5.0, 13, 15), "fire", -2, emissive=True)
    speckle(model, seed, 0.08)
    return model


def candles(seed: int) -> VoxelModel:
    model = VoxelModel(12, 12, 12)
    grid = model.grid()
    for cu, cv, height in ((4, 4, 5), (7, 6, 7), (5, 8, 3), (9, 4, 4)):
        model.fill(cylinder(grid, cu, cv, 1.1, 0, height), "bone", -1)
        model.fill(cylinder(grid, cu, cv, 1.1, height, height + 1), "fire", 2, emissive=True)
    model.fill(cylinder(grid, 6, 6, 5.0, 0, 1) & (hash2(*np.meshgrid(np.arange(12), np.arange(12), indexing="ij"), seed)[:, :, None] < 0.5), "bone", -2)
    return model


# --- A praga --------------------------------------------------------------------------

def blight_growth(seed: int, size: int, pods: int, tall: float) -> VoxelModel:
    """Tumor da praga: bulbos escuros com pústulas que brilham, e tentáculos no chão."""
    model = VoxelModel(size, size, int(tall) + 10)
    grid = model.grid()
    u, v, z = int_grid(model)
    rng = np.random.default_rng(seed)
    c = size / 2
    for angle in rng.uniform(0, 2 * np.pi, 6):  # tentáculos rasteiros
        reach = rng.uniform(0.6, 0.95) * c
        bend = angle + rng.uniform(-0.6, 0.6)
        mid = (c + reach * 0.5 * np.cos(bend), c + reach * 0.5 * np.sin(bend), 1.5)
        model.fill(capsule(grid, (c, c, 1), mid, 1.8, 1.3), "blight", -1)
        model.fill(capsule(grid, mid, (c + reach * np.cos(angle), c + reach * np.sin(angle), 0), 1.3, 0.6), "blight", -1)
    centers = []
    for index in range(pods):
        spread = 0 if index == 0 else rng.uniform(0.25, 0.55) * c
        angle = rng.uniform(0, 2 * np.pi)
        radius = (tall * 0.42 if index == 0 else rng.uniform(2.0, max(2.4, tall * 0.3)))
        center = (c + spread * np.cos(angle), c + spread * np.sin(angle), radius * (1.3 if index == 0 else 0.8))
        model.fill(ellipsoid(grid, center, (radius, radius, radius * (1.5 if index == 0 else 1.1))), "blight", 0)
        centers.append((center, radius))
    # Veias mais claras e pústulas acesas na pele dos bulbos.
    vein = (hash2(u + z, v - z, seed) < 0.16)
    for face in (TOP, LEFT, RIGHT):
        model.add_tone(face, 2 * vein.astype(np.int16))
    shell = (model.mat == model.material("blight")) & (z > 2)
    pustule = shell & (hash2(u // 2, v // 2 + z // 2 * 7, seed + 3) < 0.045)
    model.fill(pustule, "pustule", 0, emissive=True)
    # Espinhos de osso no bulbo principal.
    (main, radius) = centers[0]
    for angle in rng.uniform(0, 2 * np.pi, 3):
        base = (main[0] + radius * 0.6 * np.cos(angle), main[1] + radius * 0.6 * np.sin(angle), main[2] + radius)
        tip = (base[0] + 3 * np.cos(angle), base[1] + 3 * np.sin(angle), base[2] + tall * 0.35)
        model.fill(capsule(grid, base, tip, 1.0, 0.5), "bone", -1)
    return model


# --- O Refúgio (lobby) ------------------------------------------------------------------

def gate_arch(seed: int) -> VoxelModel:
    """A Brecha: arco de pedra no muro do Refúgio, com a passagem tomada pela praga.

    Ocupa 4 células de parede ao longo de u; a abertura olha para +v (a câmera).
    """
    width, depth, height = 64, 16, 56
    model = VoxelModel(width, depth + 4, height + 6)
    grid = model.grid()
    u, v, z = int_grid(model)
    model.box(0, 0, 0, width, depth, height, "stone")
    brick_texture(model, seed, course=5, length=9)
    stone_gradient(model)
    # Topo roído pelo tempo.
    top = height - np.round(6 * value_noise(u + seed * 5, v, 9, seed=seed)).astype(np.int64)
    model.mat[(z >= top) & (v < depth)] = 0

    # Abertura em arco pleno; atrás fica a membrana escura da praga.
    half = np.abs(grid[0] - width / 2)
    opening = (half < 17) & ((grid[2] < 26) | (half ** 2 + (grid[2] - 26) ** 2 < 17 ** 2))
    model.mat[opening & (v >= 4) & (v < depth)] = 0
    veil = opening & (v < 4)
    model.fill(veil, "blight", -3)
    veins = veil & (v == 3) & (value_noise(u + seed, z * 2, 5, seed=seed + 4) > 0.62)
    model.fill(veins, "blight", 1)
    glow = veil & (v == 3) & (hash2(u // 2, z // 2, seed + 9) < 0.07)
    model.fill(glow, "pustule", 1, emissive=True)

    # Aduelas mais claras contornando o arco e a pedra-chave com o crânio.
    rim = (model.mat > 0) & (v >= 4) & (v < depth) & ~opening & (
        (half < 20) & ((grid[2] < 26) | (half ** 2 + (grid[2] - 26) ** 2 < 20 ** 2)))
    model.fill(rim, "stone_warm", 1)
    model.box(29, 12, 41, 35, depth, 49, "stone_warm", 2)
    skull(model, grid, (32, depth + 0.5, 45), facing=(0, 1))

    # Raízes da praga escorrendo da passagem para o chão.
    for i in range(7):
        start = (17 + i * 5 + 3 * float(hash2(i, seed, 2)), 4, 0)
        end = (start[0] + 6 * (float(hash2(i, seed, 3)) - 0.5), 12 + 7 * float(hash2(i, seed, 4)), 0)
        model.fill(capsule(grid, start, end, 1.6, 0.7), "blight", 0)
    speckle(model, seed, 0.06)
    moss_patches(model, seed, line=9, amount=0.3)
    return model


def tent(seed: int) -> VoxelModel:
    """Barraca de lona remendada; a entrada olha para +v."""
    size_u, size_v, size_z = 26, 30, 24
    model = VoxelModel(size_u, size_v, size_z)
    grid = model.grid()
    u, v, z = int_grid(model)
    slope = 19.0 * (1.0 - np.abs(grid[0] - size_u / 2) / 12.0)
    body = (grid[2] < slope) & (v >= 2) & (v < size_v - 2)
    model.fill(body, "rags", 1)
    # Remendos e sujeira na lona.
    patch = np.round(2.4 * (value_noise(v + seed, z * 2 + u, 6, seed=seed) - 0.5)).astype(np.int16)
    for face in (TOP, LEFT, RIGHT):
        model.add_tone(face, patch)
    model.add_tone(TOP, -(v % 7 == 0).astype(np.int16))
    # Entrada escura.
    door = body & (v >= size_v - 6) & (np.abs(grid[0] - size_u / 2) < 5.5 * (1.0 - grid[2] / 15.0))
    model.mat[door & (v >= size_v - 4)] = 0
    model.fill(door & (v < size_v - 4), "stone_dark", -3)
    # Cumeeira e estacas.
    model.fill(capsule(grid, (size_u / 2, 0.5, 19), (size_u / 2, size_v - 0.5, 19), 0.9), "wood", 1)
    for cv in (1.0, size_v - 1.0):
        model.fill(capsule(grid, (size_u / 2, cv, 0), (size_u / 2, cv, 20), 0.8), "wood", 0)
    speckle(model, seed, 0.1)
    return model


def bedroll(seed: int) -> VoxelModel:
    model = VoxelModel(24, 12, 5)
    model.box(1, 1, 0, 23, 11, 2, "rags", 1)
    model.box(1, 1, 0, 8, 11, 2, "leather", 0)
    model.box(18, 2, 2, 23, 10, 4, "rags", 2)  # trouxa servindo de travesseiro
    speckle(model, seed, 0.2)
    return model


def campfire(seed: int) -> VoxelModel:
    """Fogueira: roda de pedras, lenha cruzada e brasa (a chama é animada no jogo)."""
    model = VoxelModel(20, 20, 9)
    grid = model.grid()
    for i in range(9):
        angle = i * 2 * np.pi / 9 + 0.3
        radius = 1.9 + 0.8 * float(hash2(i, seed, 1))
        center = (10 + 7.2 * np.cos(angle), 10 + 7.2 * np.sin(angle), radius * 0.6)
        model.fill(ellipsoid(grid, center, (radius, radius, radius * 0.9)), "stone", int(hash2(i, seed, 2) * 3) - 1)
    model.fill(cylinder(grid, 10, 10, 5.0, 0, 1), "stone_dark", -2)
    model.fill(capsule(grid, (5, 7, 1), (15, 13, 3), 1.3), "wood", -1)
    model.fill(capsule(grid, (14, 6, 1), (6, 14, 3), 1.3), "wood", 0)
    model.fill(capsule(grid, (10, 5, 1), (10, 15, 2), 1.2), "wood", -2)
    model.fill(cylinder(grid, 10, 10, 2.6, 1, 4), "fire", -1, emissive=True)
    model.fill(cylinder(grid, 10, 10, 1.4, 3, 5), "fire", 1, emissive=True)
    speckle(model, seed, 0.1)
    return model


# --- Montagem -----------------------------------------------------------------------------

def build_all() -> None:
    build_walls()
    build_palisades()
    register("pillar", pillar(58, 3, False), (12, 12), outline=False)
    register("pillar_broken_0", pillar(30, 5, True), (12, 12), outline=False)
    register("pillar_broken_1", pillar(18, 8, True), (12, 12), outline=False)
    register("pillar_fallen", pillar_fallen(2), (36, 10))
    for index in range(3):
        register(f"rubble_{index}", rubble(40 + index, 16 + index * 3, 5.0 + index), (10 + index * 2, 10 + index * 2))
    register("grave_cross", gravestone("cross", 1), (10, 5))
    register("grave_slab", gravestone("slab", 2), (10, 5))
    register("grave_tilted", gravestone("tilted", 3), (10, 5))
    register("grave_mound", grave_mound(4), None, kind="flat", shadow=False, outline=False)
    register("well", well(6), (26, 26))
    register("statue", statue(7, False), (16, 16))
    register("statue_broken", statue(9, True), (16, 16))
    register("altar", altar(5), (32, 16))
    register("barrel", barrel(1, False), (10, 10))
    register("barrel_broken", barrel(4, True), (10, 10))
    register("crate", crate(2), (12, 12))
    for index in range(3):
        register(f"dead_tree_{index}", dead_tree(60 + index * 7, 50 + index * 6), (7, 7))
    register("stump", stump(3), (8, 8))
    register("skull_pile", skull_pile(5), (16, 16))
    register("stake_skull", stake(3, False), (4, 4))
    register("stake_body", stake(4, True), (5, 5))
    register("gibbet", gibbet(2), (6, 6), center=(7, 8))
    register("brazier", brazier_base(1), (8, 8), light={"color": [1.0, 0.6, 0.3], "radius": 120, "energy": 1.3, "height": 16})
    register("candles", candles(2), None, kind="small", light={"color": [1.0, 0.7, 0.4], "radius": 42, "energy": 0.8, "height": 6})
    blight_light = {"color": [0.7, 0.85, 0.25], "radius": 60, "energy": 0.75, "height": 8}
    register("blight_small", blight_growth(11, 18, 3, 7), (8, 8), light={**blight_light, "radius": 38, "energy": 0.55})
    register("blight_medium", blight_growth(13, 26, 5, 11), (12, 12), light=blight_light)
    register("gate_arch", gate_arch(31), (64, 16), center=(32, 8), outline=False,
             light={"color": [0.7, 0.85, 0.25], "radius": 96, "energy": 0.9, "height": 20})
    register("tent", tent(12), (22, 26))
    register("bedroll", bedroll(6), None, kind="flat", shadow=False, outline=False)
    register("campfire", campfire(8), (14, 14), light={"color": [1.0, 0.6, 0.3], "radius": 150, "energy": 1.4, "height": 8})
    register("blight_large", blight_growth(17, 36, 7, 17), (16, 16), light={**blight_light, "radius": 84, "energy": 0.9})


def main(preview_dir=None) -> None:
    print("Props:")
    build_all()
    atlas, rects = pack_atlas(SPRITES, max_width=512)
    for name, rect in rects.items():
        PROPS[name]["region"] = rect
    save_png(atlas, ASSETS / "tilesets" / "props.png")
    save_json({"cell": CELL, "props": dict(sorted(PROPS.items()))}, ASSETS / "tilesets" / "props.json")
    if preview_dir:
        save_png(atlas, preview_dir / "props.png")


if __name__ == "__main__":
    import sys
    from pathlib import Path
    main(Path(sys.argv[1]) if len(sys.argv) > 1 else None)
