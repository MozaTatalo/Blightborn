"""Props soltos em perfil: o que fica em pé no chão, na frente do muro.

Santa, altar, covas, poço, provisões, árvores, restos de gente, fogo e a
praga. Tudo desenhado de frente, chapado, com a luz vindo de cima/esquerda.
"""
from __future__ import annotations

import numpy as np

from common import hash2, value_noise
from props_masonry import crack, masonry, moss
from side import Sprite, capsule, ellipse, rect, roundness, tilted


# --- Capela -------------------------------------------------------------------------

def statue(seed: int, headless: bool) -> Sprite:
    """A santa encapuzada, de espada apontada para o chão, sobre o pedestal."""
    sprite = Sprite(40, 110)
    robe = sprite.polygon([(-12, 24), (12, 24), (9, 62), (10, 76), (-10, 76), (-9, 62)])
    folds = (np.sin(sprite.X * 1.25 + sprite.Y * 0.05) > 0.55).astype(np.int16)
    sprite.paint(robe, "stone", 4 + roundness(sprite, 0, 12) - folds)
    # Mangas descendo até as mãos, com a sombra que as destaca do manto.
    sprite.paint(capsule(sprite, (-9, 72), (-2, 57), 4.4, 3.6) | capsule(sprite, (9, 72), (2, 57), 4.4, 3.6), "stone", 2, bevel=0)
    sprite.paint(capsule(sprite, (-10, 73), (-3, 59), 3.2, 2.4), "stone", 5)
    sprite.paint(capsule(sprite, (10, 73), (3, 59), 3.2, 2.4), "stone", 4)
    # Espada: pomo nas mãos, guarda larga, lâmina até o pedestal.
    sprite.paint(rect(sprite, -3, 3, 25, 55), "stone", 2, bevel=0)
    sprite.paint(rect(sprite, -2, 2, 25, 56), "stone", 6, bevel=0)
    sprite.paint(rect(sprite, 0, 2, 25, 56), "stone", 4, bevel=0)
    sprite.paint(rect(sprite, -7, 7, 54, 57), "stone", 5)
    sprite.paint(ellipse(sprite, 0, 60, 3, 3), "stone", 5)
    if not headless:
        hood = ellipse(sprite, 0, 84, 8.5, 10.5) | sprite.polygon([(-10, 76), (10, 76), (7, 86), (-7, 86)])
        sprite.paint(hood, "stone", 4 + roundness(sprite, 0, 9))
        face = ellipse(sprite, 0, 82.5, 4.4, 6)
        sprite.paint(face, "stone_dark", 1, bevel=0)
        sprite.paint(face & (sprite.Y < 80) & (np.abs(sprite.X) < 2.6), "stone", 3, bevel=0)  # queixo na penumbra
        # Lágrimas de sangue seco.
        sprite.paint(rect(sprite, -3, -2, 76, 82) | rect(sprite, 2, 3, 74, 82), "blood", 4, bevel=0)
    else:
        sprite.cut(sprite.Y > 71 + value_noise(sprite.col, 0, 3, 0, seed) * 6 + sprite.X * 0.35)
    # Pedestal com moldura.
    sprite.paint(rect(sprite, -13, 13, 4, 20), "stone", 3 + roundness(sprite, 0, 13, 1.0))
    sprite.paint(rect(sprite, -16, 16, 0, 4), "stone", 3)
    sprite.paint(rect(sprite, -16, 16, 20, 24), "stone", 4)
    sprite.paint(rect(sprite, -8, 8, 8, 16), "stone", 2)
    crack(sprite, sprite.filled, seed, start=(4.0, 70.0 if headless else 60.0), length=30)
    moss(sprite, sprite.filled, seed, 0.6)
    sprite.speckle(seed, 0.12)
    return sprite


def altar(seed: int) -> Sprite:
    """Mesa de pedra com pano de sangue, cálice e um crânio de oferenda."""
    sprite = Sprite(70, 42)
    block = rect(sprite, -26, 26, 0, 22)
    sprite.paint(block, "stone_warm", 4 + roundness(sprite, 0, 26, 1.0))
    sprite.paint(rect(sprite, -28, 28, 0, 4), "stone_warm", 4)
    for side in (-1, 1):  # almofadas rebaixadas dos lados do pano
        sprite.paint(rect(sprite, side * 19 - 4, side * 19 + 4, 7, 17), "stone_warm", 2, bevel=-1)
    sprite.paint(rect(sprite, -32, 32, 22, 28), "stone", 4)
    sprite.shade(block & (sprite.Y >= 19), -2)  # sombra do tampo
    # Pano escorrendo pela frente, puído embaixo.
    hem = 6 + (hash2(sprite.col // 2, seed, 3) * 5).astype(np.int64)
    cloth = (np.abs(sprite.X) < 13) & (sprite.Y < 29) & (sprite.Y >= hem)
    stripes = (np.abs(sprite.X) > 10).astype(np.int16)
    sprite.paint(cloth, "crimson", 2 + roundness(sprite, 0, 13, 1.0) + stripes)
    sprite.paint(cloth & (hash2(sprite.col, sprite.row, seed + 4) < 0.1) & (sprite.Y < 20), "blood", 1, bevel=0)
    # Cálice.
    sprite.paint(rect(sprite, -22, -17, 28, 29) | rect(sprite, -20, -19, 29, 32), "gold", 3, bevel=0)
    sprite.paint(sprite.polygon([(-23, 36), (-16, 36), (-18, 32), (-21, 32)]), "gold", 4)
    skull(sprite, 19, 32, 4)
    moss(sprite, block, seed, 0.3)
    return sprite


def candles(seed: int) -> Sprite:
    """Tocos de vela acesos, colados no chão pela cera."""
    sprite = Sprite(24, 22)
    sprite.paint(ellipse(sprite, 0, 0.5, 10, 2.2) & (sprite.Y > 0), "bone", 2)
    for x, height in ((-6, 9), (-1, 5), (4, 13), (8, 7)):
        sprite.paint(rect(sprite, x - 1, x + 1, 1, height), "bone", 4, bevel=0)
        sprite.paint(rect(sprite, x, x + 1, 1, height), "bone", 3, bevel=0)
        sprite.paint(rect(sprite, x - 1, x, height - 3, height - 1) & (hash2(x, seed, 2) > 0.4), "bone", 5, bevel=0)  # cera escorrida
        sprite.paint(rect(sprite, x - 1, x + 1, height, height + 2), "fire", 5, bevel=0)
        sprite.paint(rect(sprite, x - 1, x, height + 2, height + 4), "fire", 6, bevel=0)
        sprite.paint(rect(sprite, x - 1, x, height + 4, height + 5), "fire", 4, bevel=0)
    return sprite


# --- Cemitério ----------------------------------------------------------------------

def gravestone(kind: str, seed: int) -> Sprite:
    sprite = Sprite(30, 44)
    view = tilted(sprite, -13, (0, 0)) if kind == "tilted" else sprite
    if kind == "cross":
        stone = rect(view, -3, 3, 0, 36) | rect(view, -10, 10, 22, 28)
        sprite.paint(stone, "stone", 4)
        sprite.paint(rect(view, -1, 1, 6, 20), "stone", 2, bevel=0)
    else:
        stone = rect(view, -8, 8, 0, 20) | ellipse(view, 0, 20, 8, 8)
        sprite.paint(stone, "stone", 4 + roundness(view, 0, 8, 1.0))
        sprite.paint(rect(view, -1, 1, 10, 23) | rect(view, -4, 4, 17, 19), "stone_dark", 2, bevel=0)  # cruz gravada
    crack(sprite, sprite.filled, seed, start=(3.0, 26.0), length=14)
    moss(sprite, sprite.filled, seed, 0.7)
    mound = ellipse(sprite, 0, 0, 12, 3.2) & (sprite.Y > 0)
    sprite.paint(mound, "dirt", 3 + (hash2(sprite.col, sprite.row, seed) > 0.6).astype(np.int16))
    sprite.speckle(seed, 0.12)
    return sprite


def dead_tree(seed: int, height: float) -> Sprite:
    """Árvore morta: tronco torto, galhos nus, raízes agarradas ao chão."""
    sprite = Sprite(110, int(height * 1.55) + 8)
    rng = np.random.default_rng(seed)
    wood = np.zeros(sprite.col.shape, dtype=bool)

    def branch(start: tuple[float, float], angle: float, length: float, radius: float, depth: int) -> None:
        nonlocal wood
        bend = angle + float(rng.uniform(-0.25, 0.25))
        middle = (start[0] + np.cos(angle) * length * 0.5, start[1] + np.sin(angle) * length * 0.5)
        end = (middle[0] + np.cos(bend) * length * 0.5, middle[1] + np.sin(bend) * length * 0.5)
        wood |= capsule(sprite, start, middle, radius, radius * 0.85) | capsule(sprite, middle, end, radius * 0.85, radius * 0.62)
        if depth <= 0 or radius < 0.8:
            return
        for _ in range(2 if depth > 3 else int(rng.integers(2, 4))):
            turn = float(rng.uniform(0.3, 0.85)) * (1 if rng.random() < 0.5 else -1)
            branch(end, bend + turn, length * float(rng.uniform(0.55, 0.78)), radius * 0.62, depth - 1)

    branch((0.0, 4.0), np.pi / 2 + float(rng.uniform(-0.12, 0.12)), height * 0.5, 5.2, 5)
    for side in (-1, 1):  # raízes
        wood |= capsule(sprite, (side * 3.0, 6.0), (side * float(rng.uniform(10, 15)), 0.5), 3.0, 1.2)
    wood |= rect(sprite, -6, 6, 0, 6)
    bark = (hash2(sprite.col, sprite.row // 4, seed) > 0.72).astype(np.int16)
    sprite.paint(wood, "rags", 2 + bark)
    hollow = ellipse(sprite, 0.5, height * 0.3, 1.8, 3.2)
    sprite.paint(hollow & wood, "wood", 0, bevel=0)
    moss(sprite, wood, seed, 0.3)
    return sprite


def stump(seed: int) -> Sprite:
    sprite = Sprite(30, 18)
    top = 11 + value_noise(sprite.col, 0, 3, 0, seed) * 3
    body = (np.abs(sprite.X) < 8 + np.clip(4 - sprite.Y, 0, 4) * 0.9) & (sprite.Y < top)
    for side in (-1, 1):
        body |= capsule(sprite, (side * 6.0, 3.0), (side * 13.0, 0.5), 2.2, 1.0)
    bark = (hash2(sprite.col, sprite.row // 4, seed) > 0.7).astype(np.int16)
    sprite.paint(body, "wood", 2 + roundness(sprite, 0, 9, 1.4) + bark)
    sprite.shade(body & (sprite.Y >= top - 1.5) & (np.abs(sprite.X) < 8), 2)  # corte claro
    moss(sprite, body, seed, 0.4)
    return sprite


# --- Provisões ----------------------------------------------------------------------

def well(seed: int) -> Sprite:
    """Poço: murada de pedra, dois esteios, telhadinho e o balde na corda."""
    sprite = Sprite(60, 80)
    for x in (-19, 17):
        sprite.paint(rect(sprite, x, x + 3, 18, 58), "wood", 3)
    sprite.paint(rect(sprite, -18, 18, 46, 48), "wood", 2)  # sarilho
    sprite.paint(rect(sprite, 20, 25, 44, 45) | rect(sprite, 24, 25, 40, 45), "iron", 4, bevel=0)  # manivela
    rope = rect(sprite, 0, 1, 30, 46)
    sprite.paint(rope, "leather", 4 + (sprite.row % 2).astype(np.int16), bevel=0)
    bucket = sprite.polygon([(-4, 30), (5, 30), (4, 22), (-3, 22)])
    sprite.paint(bucket, "wood", 3 + roundness(sprite, 0.5, 5, 1.0))
    sprite.paint(bucket & ((sprite.row == 28) | (sprite.row == 23)), "iron", 3, bevel=0)
    roof = sprite.polygon([(-27, 56), (0, 74), (27, 56), (27, 53), (-27, 53)])
    shingle = ((sprite.row + (sprite.col // 6) % 2 * 2) % 5 == 0).astype(np.int16)
    sprite.paint(roof, "wood", 3 - shingle + (sprite.X < 0).astype(np.int16))
    sprite.shade(roof & (sprite.Y < 55), -2)
    ring = rect(sprite, -22, 22, 0, 18)
    masonry(sprite, ring, seed, base=3, course=6, brick=11, holes=0.03)
    sprite.shade(ring, roundness(sprite, 0, 22, 1.0))
    sprite.paint(rect(sprite, -24, 24, 18, 22), "stone", 4)
    moss(sprite, ring, seed, 0.8)
    return sprite


def barrel(seed: int, broken: bool) -> Sprite:
    sprite = Sprite(26, 34)
    height = 28
    bulge = 8.0 + 2.2 * np.sin(np.clip(sprite.Y / height, 0, 1) * np.pi)
    body = (np.abs(sprite.X) < bulge) & (sprite.Y < height)
    if broken:
        body &= sprite.Y < 15 + (hash2(sprite.col // 3, seed, 4) * 12)
        body &= ~((sprite.col // 3 == 5) & (sprite.Y > 8))
    stave = (sprite.col % 3 == 0).astype(np.int16)
    sprite.paint(body, "wood", 3 + roundness(sprite, 0, 10) - stave)
    for y in (4, 21):
        hoop = body & (sprite.row >= y) & (sprite.row < y + 2)
        sprite.paint(hoop, "iron", 4 + roundness(sprite, 0, 10, 1.4), bevel=0)
        sprite.shade(body & (sprite.row == y - 1), -1)
    if not broken:
        sprite.shade(body & (sprite.row >= height - 2), 1)
    sprite.speckle(seed, 0.1)
    return sprite


def crate(seed: int) -> Sprite:
    sprite = Sprite(28, 26)
    box = rect(sprite, -12, 12, 0, 22)
    plank = (sprite.row % 5 == 0).astype(np.int16)
    sprite.paint(box, "wood", 2 - plank + (hash2(sprite.col // 4, sprite.row // 5, seed) > 0.6).astype(np.int16))
    brace = np.abs((sprite.X + 12) - (sprite.Y) * 24 / 22) < 1.8
    sprite.paint(box & brace, "wood", 3)
    frame = box & ~rect(sprite, -9, 9, 3, 19)
    sprite.paint(frame, "wood", 4)
    sprite.paint(box & ~frame & ~rect(sprite, -8, 8, 4, 18), "wood", 1, bevel=0)  # sombra da moldura
    for x in (-11, 10):
        for y in (1, 20):
            sprite.paint(rect(sprite, x, x + 1, y, y + 1), "iron", 5, bevel=0)
    sprite.speckle(seed, 0.12)
    return sprite


def tent(seed: int) -> Sprite:
    """Barraca de lona remendada, vista pela boca."""
    sprite = Sprite(104, 72)
    for side in (-1, 1):  # espias e estacas
        sprite.paint(capsule(sprite, (side * 8.0, 55.0), (side * 47.0, 1.0), 0.5), "leather", 3, bevel=0)
        sprite.paint(rect(sprite, side * 47 - 1, side * 47 + 1, 0, 6), "wood", 3)
    canvas = sprite.polygon([(-40, 0), (-1, 58), (1, 58), (40, 0)])
    weave = (np.sin((np.abs(sprite.X) * 0.9 + sprite.Y * 0.62)) > 0.86).astype(np.int16)
    sag = (value_noise(sprite.col, sprite.row, 9, 0, seed) > 0.62).astype(np.int16)
    sprite.paint(canvas, "rags", 3 + (sprite.X < 0).astype(np.int16) - weave - sag)
    for cx, cy, size in ((-19, 16, 5), (17, 27, 4), (25, 8, 4)):  # remendos
        patch = rect(sprite, cx - size, cx + size, cy - size, cy + size) & canvas
        sprite.paint(patch, "leather", 3)
        sprite.paint(patch & ((sprite.col + sprite.row) % 3 == 0) & ~rect(sprite, cx - size + 1, cx + size - 1, cy - size + 1, cy + size - 1), "bone", 2, bevel=0)
    mouth = sprite.polygon([(-12, 0), (0, 42), (12, 0)])
    sprite.paint(mouth, "stone_dark", 0, bevel=0)
    flap = sprite.polygon([(0, 42), (12, 0), (21, 0), (15, 17)])
    sprite.paint(flap, "rags", 5)
    sprite.paint(rect(sprite, -1, 1, 0, 65), "wood", 3, bevel=0)
    sprite.paint(rect(sprite, -1, 0, 42, 65), "wood", 4, bevel=0)
    sprite.shade(canvas & (sprite.Y < 3), -1)
    sprite.speckle(seed, 0.14)
    return sprite


def bedroll(seed: int) -> Sprite:
    sprite = Sprite(34, 10)
    sprite.paint(rect(sprite, -15, 9, 0, 3), "rags", 3)
    sprite.paint(rect(sprite, -15, -6, 0, 4), "leather", 3)
    sprite.paint(ellipse(sprite, 12, 3.5, 4, 3.5), "rags", 4)  # trouxa de travesseiro
    sprite.paint(rect(sprite, 11, 12, 1, 6), "leather", 2, bevel=0)
    sprite.speckle(seed, 0.2)
    return sprite


# --- Restos -------------------------------------------------------------------------

def skull(sprite: Sprite, cx: float, cy: float, tone: int, facing: int = 1) -> None:
    """Crânio de ~9x9 px com o centro em (cx, cy), olhando para ``facing``."""
    sprite.paint(ellipse(sprite, cx, cy, 4.4, 4.0), "bone", tone)
    sprite.paint(rect(sprite, cx - 2.5 + facing * 0.5, cx + 2.5 + facing * 0.5, cy - 6, cy - 3), "bone", tone - 1)
    for eye in (-1, 1):
        sprite.paint(rect(sprite, cx + eye * 2 - 1 + facing * 0.8, cx + eye * 2 + 1 + facing * 0.8, cy - 2, cy), "stone_dark", 0, bevel=0)
    sprite.paint(rect(sprite, cx - 0.5 + facing * 0.8, cx + 0.5 + facing * 0.8, cy - 4, cy - 3), "stone_dark", 0, bevel=0)


def skull_pile(seed: int) -> Sprite:
    sprite = Sprite(50, 34)
    rng = np.random.default_rng(seed)
    for a, b in (((-20, 2), (-6, 12)), ((18, 3), (4, 15)), ((-12, 1), (14, 6))):  # ossos longos
        sprite.paint(capsule(sprite, a, b, 1.3), "bone", 3)
    for count, level in ((5, 5), (4, 11), (3, 17), (1, 23)):
        for index in range(count):
            cx = (index - (count - 1) / 2) * 8.6 + float(rng.uniform(-1.5, 1.5))
            skull(sprite, cx, level + float(rng.uniform(-1, 1.5)), 3 + int(rng.integers(0, 3)), 1 if rng.random() < 0.6 else -1)
    sprite.speckle(seed, 0.1)
    return sprite


def stake(seed: int, with_body: bool) -> Sprite:
    """Estaca de aviso: com um crânio fincado, ou com o que sobrou de alguém."""
    sprite = Sprite(30, 84)
    top = 74 if with_body else 62
    pole = capsule(sprite, (0, 0), (1, top), 1.6, 1.0) | sprite.polygon([(-0.5, top), (2.5, top), (1.2, top + 6)])
    sprite.paint(pole, "wood", 3)
    if with_body:
        sprite.paint(capsule(sprite, (-2, 38), (-4, 20), 1.8, 1.2) | capsule(sprite, (3, 38), (5, 22), 1.8, 1.2), "rot", 2)
        torso = capsule(sprite, (0.5, 38), (1, 54), 4.6, 5.2)
        sprite.paint(torso, "rot", 3 + roundness(sprite, 0.5, 5, 1.2))
        sprite.paint(torso & (sprite.row % 3 == 0) & (sprite.Y > 43) & (np.abs(sprite.X - 0.5) > 1), "bone", 4, bevel=0)  # costelas à mostra
        sprite.paint(capsule(sprite, (-5, 53), (-7, 36), 1.6, 1.1) | capsule(sprite, (6, 53), (8, 38), 1.6, 1.1), "rot", 3)
        rags = (np.abs(sprite.X - 0.5) < 5.5) & (sprite.Y < 42) & (sprite.Y > 30 + hash2(sprite.col, seed, 2) * 8)
        sprite.paint(rags, "rags", 3)
        skull(sprite, 3.5, 60, 4, 1)
        sprite.paint(rect(sprite, 0, 2, 4, 30) & pole & (hash2(sprite.col, sprite.row, seed) < 0.6), "blood", 3, bevel=0)
    else:
        skull(sprite, 0.5, 54, 5, 1)
        sprite.paint(rect(sprite, -6, 7, 40, 42), "wood", 2)
        sprite.paint(rect(sprite, 0, 2, 30, 48) & pole & (hash2(sprite.col, sprite.row, seed) < 0.5), "blood", 3, bevel=0)
    return sprite


def gibbet(seed: int) -> Sprite:
    """Forca de gaiola: o enforcado ficou, a carne não."""
    sprite = Sprite(60, 128)
    post_x = -18.0
    sprite.paint(rect(sprite, post_x - 2, post_x + 2, 0, 118), "wood", 3 + (hash2(sprite.col, sprite.row // 6, seed) > 0.7).astype(np.int16))
    sprite.paint(rect(sprite, post_x - 2, 22, 114, 118), "wood", 3)
    sprite.paint(capsule(sprite, (post_x, 96), (post_x + 16, 115), 1.4), "wood", 2)
    for side in (-1, 1):
        sprite.paint(capsule(sprite, (post_x + side * 10, 0.5), (post_x, 14), 1.4), "wood", 2)
    hang = 14.0
    chain = rect(sprite, hang - 0.5, hang + 0.5, 100, 114)
    sprite.paint(chain & (sprite.row % 2 == 0), "iron", 5, bevel=0)
    # Ocupante.
    skull(sprite, hang, 88, 4, -1)
    ribs = (np.abs(sprite.X - hang) < 4.5) & (sprite.Y > 68) & (sprite.Y < 82)
    sprite.paint(ribs & (sprite.row % 3 != 0), "bone", 3, bevel=0)
    sprite.paint(rect(sprite, hang - 0.5, hang + 0.5, 62, 82), "bone", 2, bevel=0)
    sprite.paint(capsule(sprite, (hang - 2, 68), (hang - 3, 54), 1.0) | capsule(sprite, (hang + 2, 68), (hang + 3, 56), 1.0), "bone", 3, bevel=0)
    # Gaiola: aros e barras de ferro por cima.
    cage = (np.abs(sprite.X - hang) < 8.5) & (sprite.Y >= 54) & (sprite.Y < 100)
    bars = cage & ((np.abs(np.abs(sprite.X - hang) - 8) < 0.6) | (np.abs(np.abs(sprite.X - hang) - 3) < 0.6))
    hoops = cage & ((sprite.row == 54) | (sprite.row == 55) | (sprite.row == 76) | (sprite.row == 98) | (sprite.row == 99))
    sprite.paint(bars | hoops, "iron", 3 + (sprite.X < hang).astype(np.int16), bevel=0)
    return sprite


# --- Fogo ---------------------------------------------------------------------------

def brazier(seed: int) -> Sprite:
    """Braseiro de ferro em tripé. A chama é animada no jogo, a partir da borda."""
    sprite = Sprite(30, 40)
    for foot in (-8.0, 8.0):  # pés em garra
        sprite.paint(capsule(sprite, (foot, 0.5), (0, 7), 1.3), "iron", 4 if foot < 0 else 3)
    sprite.paint(rect(sprite, -1, 1, 3, 24), "iron", 4, bevel=0)
    sprite.paint(rect(sprite, 0, 1, 3, 24), "iron", 2, bevel=0)
    sprite.paint(ellipse(sprite, 0, 13, 2.6, 2.2), "iron", 4)  # nó da haste
    bowl = sprite.polygon([(-11, 31), (11, 31), (5, 22), (-5, 22)])
    sprite.paint(bowl, "iron", 3 + roundness(sprite, 0, 11, 1.6))
    sprite.paint(bowl & (hash2(sprite.col // 2, sprite.row // 2, seed + 1) < 0.2) & (sprite.Y > 24), "fire", 2, bevel=0)  # frestas
    sprite.paint(rect(sprite, -12, 12, 31, 33), "iron", 5)
    for spike in (-11, -6, 5, 10):  # coroa de pontas
        sprite.paint(rect(sprite, spike, spike + 1, 33, 36), "iron", 4, bevel=0)
    coal = rect(sprite, -9, 9, 33, 35) & (hash2(sprite.col, sprite.row, seed) < 0.7)
    sprite.paint(coal, "fire", 2 + (hash2(sprite.col, seed, 3) * 3).astype(np.int16), bevel=0)
    return sprite


def campfire(seed: int) -> Sprite:
    """Fogueira: pedras em roda, lenha cruzada e brasa."""
    sprite = Sprite(40, 16)
    sprite.paint(capsule(sprite, (-11, 3), (8, 10), 1.8), "wood", 1)
    sprite.paint(capsule(sprite, (11, 3), (-8, 10), 1.8), "wood", 2)
    sprite.paint(capsule(sprite, (-3, 2.5), (5, 2.5), 2.0), "wood", 1)
    ember = (np.abs(sprite.X) < 7) & (sprite.Y > 2) & (sprite.Y < 7) & (hash2(sprite.col, sprite.row, seed) < 0.45)
    sprite.paint(ember, "fire", 3 + (hash2(sprite.col, sprite.row, seed + 1) * 3).astype(np.int16), bevel=0)
    for index, x in enumerate((-15, -9, -3, 4, 10, 15)):
        radius = 2.6 + float(hash2(index, seed, 2)) * 1.4
        sprite.paint(ellipse(sprite, x, radius * 0.7, radius, radius * 0.85) & (sprite.Y > 0), "stone", 2 + index % 3)
    return sprite


# --- Praga --------------------------------------------------------------------------

def blight_growth(seed: int, size: float) -> Sprite:
    """Tumor da praga: carne roxa, tentáculos e pústulas que brilham."""
    sprite = Sprite(int(size * 1.7) + 8, int(size * 1.5) + 8)
    rng = np.random.default_rng(seed)
    lumps = max(3, int(size / 5))
    flesh = np.zeros(sprite.col.shape, dtype=bool)
    for index in range(lumps):
        cx = float(rng.uniform(-size * 0.5, size * 0.5))
        radius = size * float(rng.uniform(0.16, 0.3)) * (1 - abs(cx) / size * 0.8)
        flesh |= ellipse(sprite, cx, radius * 0.6, radius * 1.25, radius)
    flesh &= sprite.Y > 0
    for index in range(max(2, int(size / 7))):  # tentáculos
        x, y = float(rng.uniform(-size * 0.4, size * 0.4)), 1.0
        reach = size * float(rng.uniform(0.5, 1.2))
        lean = float(rng.uniform(-0.5, 0.5))
        thick = size * float(rng.uniform(0.07, 0.11))
        while y < reach:
            lean += float(rng.uniform(-0.3, 0.3))
            nx, ny = x + lean * 2.5, y + 3.0
            flesh |= capsule(sprite, (x, y), (nx, ny), thick * (1 - y / reach) + 0.6)
            x, y = nx, ny
    veins = (np.abs(value_noise(sprite.col, sprite.row, 5, 0, seed) - 0.5) < 0.05).astype(np.int16)
    sprite.paint(flesh, "blight", 4 + veins * 2)
    sprite.speckle(seed, 0.2)
    for index in range(max(2, int(size / 6))):  # pústulas
        for _ in range(12):
            cx, cy = float(rng.uniform(-size * 0.6, size * 0.6)), float(rng.uniform(2, size * 0.75))
            radius = float(rng.uniform(1.4, 1.4 + size * 0.045))
            pod = ellipse(sprite, cx, cy, radius, radius)
            if (pod & flesh).sum() > pod.sum() * 0.7:
                sprite.paint(pod, "pustule", 3)
                sprite.paint(ellipse(sprite, cx - radius * 0.3, cy + radius * 0.3, radius * 0.45, radius * 0.45), "pustule", 6, bevel=0)
                break
    return sprite
