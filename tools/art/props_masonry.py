"""Peças de alvenaria e madeira grossa em perfil: muro do fundo, torres das
pontas, paliçada, colunas, arco da Brecha e entulho.

O muro é modular: cada peça tem 32 px de largura e encaixa nas vizinhas
(as fiadas e os tijolos cortados na emenda são iguais em todas as variantes).
"""
from __future__ import annotations

import numpy as np

from common import fbm, hash2, value_noise
from side import Sprite, capsule, ellipse, rect, roundness

MODULE = 32
COURSE, BRICK = 8, 16
#: Alturas do muro do fundo, da peça inteira ao toco.
WALL_HEIGHTS = {"full": 112, "high": 88, "mid": 64, "low": 40, "stub": 16}


def masonry(sprite: Sprite, mask: np.ndarray, seed: int, ramp: str = "stone", base: int = 3,
            course: int = COURSE, brick: int = BRICK, holes: float = 0.05) -> None:
    """Pinta ``mask`` como parede de tijolos de pedra, em fiadas desencontradas."""
    col, row = sprite.col, sprite.row
    layer = row // course
    shifted = col + (layer % 2) * (brick // 2)
    index, in_x, in_y = shifted // brick, shifted % brick, row % course
    # Tijolo cortado pela emenda entre peças: tom fixo, igual em toda variante.
    crossing = (layer % 2 == 1) & ((col % MODULE < brick // 2) | (col % MODULE >= MODULE - brick // 2))
    variation = np.where(crossing, hash2(layer, 77, 5), hash2(index, layer, seed))
    tone = base + np.round((variation - 0.5) * 2.6).astype(np.int16)
    tone = tone + ((in_y == course - 1) | (in_x == 1)).astype(np.int16)  # quina iluminada
    tone = tone - ((in_y == 1) & (in_x > 1)).astype(np.int16)
    worn = fbm(col + seed * 40, row, 18, 0, seed + 1)
    tone = tone + (worn > 0.66).astype(np.int16) - (worn < 0.3).astype(np.int16)
    sprite.paint(mask, ramp, tone, bevel=0)
    joint = mask & ((in_x == 0) | (in_y == 0))
    sprite.paint(joint, "stone_dark", 1, bevel=0)
    # Tijolos que caíram: buraco escuro com a sombra do de cima.
    gone = mask & ~crossing & (hash2(index, layer, seed + 9) < holes) & ~joint
    sprite.paint(gone, "stone_dark", 1, bevel=0)
    sprite.shade(gone & (in_y >= course - 2), -1)
    sprite.speckle(seed + 3, 0.12, mask)


def moss(sprite: Sprite, mask: np.ndarray, seed: int, amount: float, top: np.ndarray | None = None) -> None:
    """Musgo subindo do pé e escorrendo do topo do muro."""
    col, row = sprite.col, sprite.row
    creep = fbm(col + seed * 31, row, 9, 0, seed + 4)
    foot = creep * 26 * amount
    grow = row < foot
    if top is not None:
        grow |= (top - row) < creep * 12 * amount
    grow &= mask & (hash2(col, row, seed + 5) < 0.75)
    sprite.paint(grow, "moss", 2 + (hash2(col, row, seed + 6) > 0.7).astype(np.int16), bevel=0)


def ragged_top(sprite: Sprite, height: int, seed: int, steps: int = 3) -> np.ndarray:
    """Altura do muro por coluna, roída em degraus de meio tijolo."""
    half = sprite.col // (BRICK // 2)
    drop = (hash2(half, seed, 21) * (steps + 0.99)).astype(np.int64)
    drop = np.where(hash2(half, seed, 22) < 0.35, 0, drop)
    return height - drop * COURSE


def wall(kind: str, variant: int) -> Sprite:
    """Peça do muro do fundo. ``variant`` 1 ganha seteira (se alto) e 2, pilastra."""
    height = WALL_HEIGHTS[kind]
    seed = {"full": 10, "high": 20, "mid": 30, "low": 40, "stub": 50}[kind] + variant
    sprite = Sprite(MODULE, height + 8)
    intact = kind == "full"
    top = np.full(sprite.col.shape, height) if intact else ragged_top(sprite, height, seed)
    body = sprite.row < top
    masonry(sprite, body, seed)
    if intact:
        # Capeamento: laje clara por cima, com a sombra do beiral.
        cap = (sprite.row >= height - 5) & body
        sprite.paint(cap, "stone", 4, bevel=0)
        sprite.shade(cap & (sprite.row == height - 1), 1)
        sprite.shade(cap & (sprite.row == height - 5), -2)
        sprite.shade(body & (sprite.row < height - 5) & (sprite.row >= height - 8), -1)
        sprite.paint(cap & (sprite.col % 16 == 5), "stone_dark", 1, bevel=0)
    else:
        lit = body & (sprite.row == top - 1)
        sprite.shade(lit, 1)
    # Rodapé: pedras maiores e mais escuras.
    foot = body & (sprite.row < 12)
    sprite.shade(foot, -1)
    sprite.shade(body & (sprite.row == 11), 2)
    if variant == 2 and height >= 40:
        # Pilastra: faixa saliente, clara de um lado e com sombra do outro.
        pilaster = body & (np.abs(sprite.X) < 6)
        sprite.shade(pilaster, 1)
        sprite.shade(body & (sprite.X >= 6) & (sprite.X < 9), -2)
        sprite.shade(body & (sprite.X >= -7) & (sprite.X < -6), 1)
    if variant == 1 and height >= 88:
        # Seteira: fresta estreita com moldura.
        frame = rect(sprite, -4, 4, 50, 78)
        sprite.paint(frame, "stone", 4)
        sprite.paint(rect(sprite, -2, 2, 52, 76), "stone_dark", 0, bevel=0)
        sprite.paint(rect(sprite, -2, -1, 52, 76), "stone_dark", 2, bevel=0)
    if variant == 0 and height >= 64:
        crack(sprite, body, seed, start=(float(hash2(seed, 1, 3) * 16 - 8), float(height) - 6))
    moss(sprite, body, seed, 0.9 if variant == 1 else 0.55, top)
    sprite.push_back()
    return sprite


def crack(sprite: Sprite, mask: np.ndarray, seed: int, start: tuple[float, float], length: int = 46) -> None:
    """Rachadura que desce em ziguezague."""
    x, y = start
    for step in range(length):
        x += float(hash2(step, seed, 31) - 0.5) * 2.4
        y -= 1
        sprite.paint(mask & rect(sprite, x - 0.5, x + 0.5, y - 0.5, y + 0.5), "stone_dark", 0, bevel=0)


def tower(variant: int) -> Sprite:
    """Torre das pontas do palco: blocos grandes, no plano dos atores. Empilha."""
    width, height = 48, 128
    sprite = Sprite(width, height)
    body = sprite.col >= 0
    masonry(sprite, body, 70 + variant, base=3, course=16, brick=32, holes=0.0)
    sprite.shade(body, roundness(sprite, 0, width / 2, 1.2))
    # Cinta de pedra a cada andar, para a pilha não parecer um papel de parede.
    band = body & (sprite.row >= height - 6)
    sprite.paint(band, "stone", 4, bevel=0)
    sprite.shade(band & (sprite.row == height - 1), 1)
    sprite.shade(band & (sprite.row == height - 6), -2)
    sprite.shade(body & (sprite.row < height - 6) & (sprite.row >= height - 10), -1)
    moss(sprite, body, 80 + variant, 0.5)
    sprite.shade(body & ((sprite.col < 2) | (sprite.col >= width - 2)), -2)
    return sprite


def palisade(variant: int, broken: bool) -> Sprite:
    """Trecho de paliçada: quatro troncos apontados, amarrados com couro."""
    sprite = Sprite(MODULE, 72)
    log = sprite.col // 8
    center = log * 8 + 4 - MODULE / 2
    height = 52 + (hash2(log, variant, 3) * 12).astype(np.int64)
    if broken:
        height = np.where(log == 1, 26, np.where(log == 2, 34, height))
    tip = height - np.abs(sprite.X - center) * 2.2
    if broken:  # tronco partido: topo lascado em vez de apontado
        splinter = height + (hash2(sprite.col, variant, 7) * 7).astype(np.int64) - 4
        tip = np.where((log == 1) | (log == 2), splinter, tip)
    body = sprite.row < tip
    tone = 2 + np.round(-(sprite.X - center) / 4 * 1.4 + 0.2).astype(np.int16)
    tone = tone + (hash2(sprite.col, sprite.row // 5, 11 + variant) > 0.8).astype(np.int16)
    sprite.paint(body, "wood", tone, bevel=0)
    sprite.paint(body & (sprite.col % 8 == 0), "wood", 0, bevel=0)
    for strap in (14, 38):
        band = body & (sprite.row >= strap) & (sprite.row < strap + 3) & (sprite.row < height - 8)
        sprite.paint(band, "leather", 3, bevel=0)
        sprite.shade(band & (sprite.row == strap), -2)
    sprite.shade(body & (sprite.row < 8), -1)
    moss(sprite, body, 60 + variant, 0.35)
    sprite.push_back()
    return sprite


def pillar(height: int, seed: int, broken: bool) -> Sprite:
    """Coluna canelada sobre base. Quebrada, termina num topo lascado."""
    sprite = Sprite(34, height + 10)
    shaft_top = height - (0 if broken else 10)
    limit = shaft_top + (value_noise(sprite.col, 0, 5, 0, seed) * 12 - 6 if broken else 0)
    shaft = (np.abs(sprite.X) < 9) & (sprite.Y >= 10) & (sprite.Y < limit)
    tone = 4 + roundness(sprite, 0, 9)
    tone = tone - (sprite.col % 4 == 1).astype(np.int16)  # caneluras
    sprite.paint(shaft, "stone", tone, bevel=0)
    # Emendas dos tambores.
    drum = shaft & (sprite.row % 26 == 9)
    sprite.shade(drum, -2)
    sprite.shade(shaft & (sprite.row % 26 == 8), 1)
    for x0, x1, y0, y1, level in ((-15, 15, 0, 5, 3), (-13, 13, 5, 8, 4), (-11, 11, 8, 10, 3)):
        sprite.paint(rect(sprite, x0, x1, y0, y1), "stone", level + roundness(sprite, 0, 15, 1.2))
    if not broken:
        for x0, x1, y0, y1, level in ((-11, 11, height - 10, height - 8, 3), (-13, 13, height - 8, height - 5, 4),
                                      (-15, 15, height - 5, height, 4)):
            sprite.paint(rect(sprite, x0, x1, y0, y1), "stone", level + roundness(sprite, 0, 15, 1.2))
    else:
        sprite.shade(shaft & (sprite.Y >= limit - 1.5), 1)
    crack(sprite, shaft, seed, start=(float(hash2(seed, 2, 3) * 10 - 5), float(shaft_top) - 4), length=min(34, height // 2))
    moss(sprite, sprite.filled, seed, 0.5)
    sprite.speckle(seed, 0.12)
    return sprite


def rubble(seed: int, width: int, stones: int) -> Sprite:
    """Monte de blocos caídos do muro."""
    sprite = Sprite(width + 8, 26)
    rng = np.random.default_rng(seed)
    for index in range(stones):
        spread = width / 2 - 5
        cx = float(rng.uniform(-spread, spread))
        level = max(0.0, (1 - abs(cx) / (spread + 1)) * 9 * float(rng.uniform(0.2, 1)))
        half_w, half_h = float(rng.uniform(3.5, 7)), float(rng.uniform(2.5, 4))
        lean = float(rng.uniform(-0.5, 0.5))
        block = (np.abs((sprite.X - cx) + (sprite.Y - level) * lean) < half_w) & (sprite.Y >= level - 1) & (sprite.Y < level + half_h * 2)
        sprite.paint(block, "stone", 3 + int(rng.integers(-1, 2)))
    dust = (sprite.Y < 2.5 + value_noise(sprite.col, 0, 4, 0, seed) * 2) & (np.abs(sprite.X) < width / 2)
    sprite.paint(dust & ~sprite.filled, "stone_dark", 3, bevel=0)
    sprite.speckle(seed, 0.15)
    moss(sprite, sprite.filled, seed, 0.25)
    return sprite


def gate_arch(seed: int = 31) -> Sprite:
    """A Brecha: arco no muro do fundo, tomado pela praga, com o vazio aceso por dentro."""
    width, height = MODULE * 4, WALL_HEIGHTS["full"]
    sprite = Sprite(width, height + 14)
    body = sprite.row < height
    masonry(sprite, body, seed)
    cap = body & (sprite.row >= height - 5)
    sprite.paint(cap, "stone", 4, bevel=0)
    sprite.shade(cap & (sprite.row == height - 1), 1)
    sprite.shade(cap & (sprite.row == height - 5), -2)
    sprite.shade(body & (sprite.row < 12), -1)
    moss(sprite, body, seed, 0.6, np.full(sprite.col.shape, height))
    sprite.push_back()

    # Vão em arco de volta inteira e a moldura de aduelas.
    spring, radius, ring = 46.0, 36.0, 9.0
    distance = np.hypot(sprite.X, np.maximum(sprite.Y - spring, 0.0))
    opening = distance < radius
    frame = (distance < radius + ring) & ~opening
    angle = np.arctan2(sprite.Y - spring, sprite.X)
    stone_index = np.where(sprite.Y >= spring, np.floor(angle / np.pi * 11), -1 - sprite.row // 12)
    tone = 4 + np.round((hash2(stone_index.astype(np.int64), 3, seed) - 0.5) * 2).astype(np.int16)
    tone = tone + (distance > radius + ring - 2).astype(np.int16) - (distance < radius + 2).astype(np.int16)
    sprite.far[frame] = False
    sprite.paint(frame, "stone", tone, bevel=0)
    joint = np.where(sprite.Y >= spring, np.abs((angle / np.pi * 11) % 1.0 - 0.5) > 0.44, sprite.row % 12 == 0)
    sprite.paint(frame & joint, "stone_dark", 1, bevel=0)
    keystone = sprite.polygon([(-6, spring + radius - 2), (6, spring + radius - 2), (8, spring + radius + ring + 5), (-8, spring + radius + ring + 5)])
    sprite.far[keystone] = False
    sprite.paint(keystone, "stone", 5)

    # Por dentro: breu roxo, com a luz doente pulsando no fundo.
    sprite.far[opening] = False
    glow = np.hypot(sprite.X / 1.15, sprite.Y - 40) / 40
    swirl = fbm(sprite.col, sprite.row, 11, 0, seed + 2)
    depth = np.clip(np.round(4.6 - glow * 4.2 + (swirl - 0.5) * 2.6), 0, 6).astype(np.int16)
    sprite.paint(opening, "blight", depth, bevel=0)
    core = opening & (glow + (swirl - 0.5) * 0.6 < 0.42)
    sprite.paint(core, "pustule", np.clip(np.round(3.4 - glow * 6 + swirl * 2), 0, 5).astype(np.int16), bevel=0)
    sprite.shade(opening & (distance > radius - 3), -2)

    # A praga vaza: tentáculos subindo pelas ombreiras e raízes no chão.
    rng = np.random.default_rng(seed)
    for side in (-1, 1):
        for index in range(4):
            x, y = side * (radius - 2 + index * 3.0), 0.0
            reach = float(rng.uniform(26, 78))
            thick = float(rng.uniform(2.0, 3.4))
            while y < reach:
                nx = x + float(rng.uniform(-1.6, 1.6)) + side * 0.25
                ny = y + 4
                limb = capsule(sprite, (x, y), (nx, ny), thick * (1 - y / reach) + 0.7)
                sprite.far[limb] = False
                sprite.paint(limb, "blight", 4)
                x, y = nx, ny
            pod = ellipse(sprite, x, y, 2.2, 2.2)
            sprite.far[pod] = False
            sprite.paint(pod, "pustule", 4)
    return sprite
