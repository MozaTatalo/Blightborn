"""Gera o palco em visão lateral: chão, plataforma, céu, parallax e primeiro plano.

Saída em assets/stage/ (+ stage.json com as medidas que o jogo lê):

- ``floor_<nome>.png``: o chão visto de lado, em corte. Repete na
  horizontal. A linha de cima é onde os atores pisam; para baixo, a
  alvenaria escurece até sumir;
- ``platform.png`` e ``post.png``: tábuas e esteio dos andaimes (repetem);
- ``sky.png``: céu fixo, do tamanho da tela; ``moon.png`` e ``sun.png``: os astros, que andam;
- ``far.png`` e ``mid.png``: silhuetas que repetem na horizontal (cidade
  morta ao longe, bosque seco mais perto), para o parallax;
- ``fore.png``: mato e estacas quase pretos, na frente de tudo;
- ``block.png``: alvenaria que preenche o terreno maciço das salas (repete
  nos dois sentidos, já no tom em que o corte do chão termina);
- ``backwall.png``: parede do fundo das salas fechadas, bem escura (repete
  nos dois sentidos).
"""
from __future__ import annotations

import numpy as np
from PIL import Image, ImageDraw

from common import ASSETS, RAMPS, fbm, hash2, save_json, save_png, value_noise

OUT = ASSETS / "stage"
SCREEN = (640, 360)
#: Largura em que o chão repete.
PERIOD = 256
#: Corte do chão, em px: a alvenaria visível e o trecho em que some no escuro.
FACE, DROP = 64, 32
#: Espessura da capa de lajes em que se pisa.
CAP = 5
BAYER = np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]) / 16.0


def _ramp_image(ramp_name: str, level: np.ndarray) -> np.ndarray:
    ramp = np.array(RAMPS[ramp_name], dtype=np.uint8)
    return ramp[np.clip(level, 0, len(ramp) - 1).astype(np.int64)]


# --- Chão -------------------------------------------------------------------------

def floor(stone_cover: float, seed: int) -> np.ndarray:
    """Chão em corte: fiadas de pedra com trechos de terra. ``stone_cover`` = quanto ainda é pedra."""
    height = FACE + DROP
    y, x = np.mgrid[0:height, 0:PERIOD]
    row_height = 11
    row = y // row_height
    # Fiadas desencontradas, com pedras de largura variada (repetem em PERIOD).
    slots = 8
    shift = (hash2(row, 0, seed) * PERIOD).astype(np.int64)
    local = (x + shift) % PERIOD
    stone_width = PERIOD // slots
    stone = local // stone_width
    jitter = ((hash2(stone, row, seed + 1) - 0.5) * 14).astype(np.int64)
    edge = (local - stone * stone_width) - jitter
    stone = np.where(edge < 0, (stone - 1) % slots, stone)
    edge_jitter = ((hash2(stone, row, seed + 1) - 0.5) * 14).astype(np.int64)
    in_stone = (local - stone * stone_width - edge_jitter) % PERIOD
    joint_x = in_stone <= 0
    joint_y = (y % row_height == row_height - 1) & (y > 0)

    tone = 3 + np.round((hash2(stone, row, seed + 2) - 0.5) * 2.4).astype(np.int64)
    worn = fbm(x, y, 22, PERIOD, seed + 3)
    tone = tone + (worn > 0.62).astype(np.int64) - (worn < 0.36).astype(np.int64)
    tone = tone + ((in_stone == 1) | (y % row_height == 0)).astype(np.int64)  # aresta iluminada
    grain = hash2(x, y, seed + 4)
    tone = tone + (grain > 0.93).astype(np.int64) - (grain < 0.07).astype(np.int64)
    image = _ramp_image("stone", tone)
    image[joint_x | joint_y] = RAMPS["stone"][0]

    # Onde a pedra sumiu: terra. Mancha larga, repetível. A fiada de cima fica mais inteira.
    bare = fbm(x, y, 46, PERIOD, seed + 5) + (hash2(stone, row, seed + 6) - 0.5) * 0.35 - (row == 0) * 0.12
    dirt = bare > stone_cover
    dirt_tone = 2 + (fbm(x, y * 2, 9, PERIOD, seed + 7) * 3.2).astype(np.int64) - (grain < 0.1).astype(np.int64)
    image[dirt] = _ramp_image("dirt", dirt_tone)[dirt]
    moss = (joint_x | joint_y) & (bare > stone_cover - 0.12) & ~dirt & (hash2(x, y, seed + 8) < 0.7)
    image[moss] = RAMPS["moss"][2]
    crack = np.abs(value_noise(x, y, 13, PERIOD, seed + 9) - 0.5) < 0.012
    image[crack & ~dirt & (hash2(stone, row, seed + 10) < 0.35)] = RAMPS["stone"][1]
    # Lajes do piso: a capa em que se pisa, mais clara, com o beiral em sombra.
    slab = x // 32
    slab_tone = 4 + np.round((hash2(slab, 3, seed + 13) - 0.5) * 1.6).astype(np.int64)
    slab_tone = slab_tone + (hash2(x, y, seed + 14) > 0.9).astype(np.int64) - (y == CAP - 1).astype(np.int64) * 3
    slab_joint = (x % 32 == 0) | ((x % 32 == 18) & (hash2(slab, 5, seed + 15) < 0.5))
    bare_top = value_noise(x, 0, 30, PERIOD, seed + 16) > stone_cover + 0.12
    cap = (y < CAP) & ~bare_top
    image[cap] = _ramp_image("stone", slab_tone)[cap]
    image[cap & slab_joint & (y < CAP - 1)] = RAMPS["stone"][1]
    image[(y < CAP) & bare_top] = _ramp_image("dirt", dirt_tone + 1)[(y < CAP) & bare_top]
    # Capim seco e musgo brotando na beirada de cima.
    tuft = hash2(x // 2, 0, seed + 11) < 0.22
    image[(y == 0) & tuft] = RAMPS["grass_dead"][3]
    image[(y == 1) & tuft & (hash2(x, 1, seed + 12) < 0.5)] = RAMPS["moss"][3]

    rgba = np.dstack([image, np.full(image.shape[:2], 255, dtype=np.uint8)])
    # A beirada de cima pega luz; para baixo escurece até o preto.
    shade = np.concatenate([np.linspace(0.95, 0.45, FACE), np.linspace(0.45, 0.0, DROP)])
    shade[0] = 1.2
    shade[1:CAP - 1] = 1.05
    shade[CAP:CAP + 3] = 0.7  # sombra do beiral
    rgba[..., :3] = np.clip(rgba[..., :3] * shade[:, None, None], 0, 255).astype(np.uint8)
    return rgba


def platform(seed: int = 3) -> np.ndarray:
    """Tábuas de andaime vistas de lado (repete a cada 64 px)."""
    width, height = 64, 12
    y, x = np.mgrid[0:height, 0:width]
    plank = x // 16
    tone = 3 + np.round((hash2(plank, 0, seed) - 0.5) * 2).astype(np.int64)
    tone = tone + (hash2(x // 3, y, seed + 1) > 0.8).astype(np.int64) - (y >= 5).astype(np.int64) * 2
    image = _ramp_image("wood", tone)
    image[(x % 16 == 0) & (y < 5)] = RAMPS["wood"][0]
    image[y == 0] = RAMPS["wood"][5]
    image[y == 5] = RAMPS["wood"][0]
    rgba = np.dstack([image, np.full((height, width), 255, dtype=np.uint8)])
    # Embaixo das tábuas só a viga, no meio de cada vão.
    beam = (y >= 6) & ((x % 32 < 12) | (x % 32 >= 20)) & (y >= 9)
    rgba[beam, 3] = 0
    rgba[(y >= 6) & (hash2(x // 4, 7, seed + 2) < 0.12), 3] = 0
    return rgba


def post(seed: int = 5) -> np.ndarray:
    """Esteio do andaime (repete na vertical a cada 32 px)."""
    width, height = 8, 32
    y, x = np.mgrid[0:height, 0:width]
    tone = 2 + (x < 3).astype(np.int64) - (x > 5).astype(np.int64) + (hash2(x, y // 3, seed) > 0.8).astype(np.int64)
    image = _ramp_image("wood", tone)
    image[(x == 0) | (x == width - 1)] = RAMPS["wood"][0]
    return np.dstack([image, np.full((height, width), 255, dtype=np.uint8)])


# --- Céu --------------------------------------------------------------------------

def sky(seed: int = 5) -> np.ndarray:
    width, height = SCREEN
    y, x = np.mgrid[0:height, 0:width]
    palette = np.array([
        (7, 7, 13), (10, 11, 19), (14, 17, 26), (19, 24, 33), (25, 33, 38), (33, 43, 42), (43, 54, 46), (56, 66, 50),
    ], dtype=np.float64)
    horizon = 222.0
    level = np.clip(y / horizon, 0, 1) ** 1.5 * (len(palette) - 1.6)
    # Nuvens: faixas largas e baixas que escurecem o céu.
    clouds = fbm(x, y * 4, 90, 0, seed, 4)
    level = level - np.clip((clouds - 0.5) * 5.0, 0, 1.6) * (y < horizon - 6)
    dithered = np.clip(np.floor(level + BAYER[y % 4, x % 4]), 0, len(palette) - 1).astype(np.int64)
    image = palette[dithered]
    return np.dstack([image, np.full((height, width), 255)]).astype(np.uint8)


def _orb(radius: float, halo: float, body, shade, rim, glow, seed: int) -> np.ndarray:
    """Um astro solto (lua ou sol): disco com manchas, aro e halo pontilhado.
    Fica numa peça só dele porque anda pelo céu com a hora do mundo."""
    size = int(halo * 2) + 2
    y, x = np.mgrid[0:size, 0:size]
    distance = np.hypot(x - size / 2 + 0.5, y - size / 2 + 0.5)
    rgba = np.zeros((size, size, 4), dtype=np.uint8)
    # Halo: pontilhado que rareia até sumir.
    strength = np.clip(1.0 - (distance - radius) / (halo - radius), 0, 1) ** 1.6
    lit = strength * 1.1 > (BAYER[y % 4, x % 4] + 0.2)
    if glow is not None:
        rgba[lit & (distance >= radius)] = (*glow, 150)
    disc = distance < radius
    rgba[disc] = (*body, 255)
    rgba[disc & (fbm(x, y, 7, 0, seed) > 0.58)] = (*shade, 255)
    rgba[(distance >= radius) & (distance < radius + 1.5)] = (*rim, 255)
    return rgba


def moon(seed: int = 8) -> np.ndarray:
    """A lua doente da praga: disco limpo, sem halo (pedido do Italo)."""
    return _orb(17, 20, (196, 204, 150), (160, 170, 118), (110, 124, 84), None, seed)


def sun(seed: int = 12) -> np.ndarray:
    """O sol pálido atrás da névoa: branco sujo, sem calor."""
    return _orb(15, 44, (244, 236, 200), (232, 216, 168), (214, 190, 130), (236, 222, 170), seed)


# --- Silhuetas --------------------------------------------------------------------

def _wrapped(width: int, height: int, paint) -> np.ndarray:
    """Desenha numa tela 3x mais larga e dobra, para a faixa repetir sem emenda."""
    canvas = Image.new("RGBA", (width * 3, height), (0, 0, 0, 0))
    paint(ImageDraw.Draw(canvas), width)
    pixels = np.array(canvas)
    out = np.zeros((height, width, 4), dtype=np.uint8)
    for part in range(3):
        piece = pixels[:, part * width:(part + 1) * width]
        mask = piece[..., 3] > 0
        out[mask] = piece[mask]
    return out


def far(seed: int = 21) -> np.ndarray:
    """Cidade morta ao longe: torres, naves e agulhas, em duas distâncias."""
    width, height = 512, 150
    rng = np.random.default_rng(seed)

    def paint(draw: ImageDraw.ImageDraw, period: int) -> None:
        for color, base, count, tall in (((30, 39, 40, 255), 0, 26, 0.75), ((22, 29, 32, 255), 0, 20, 1.0)):
            for _ in range(count):
                x = period + int(rng.integers(0, period))
                w = int(rng.integers(12, 38))
                h = int(rng.integers(18, 70) * tall)
                kind = rng.random()
                top = height - base - h
                draw.rectangle([x, top, x + w, height], fill=color)
                if kind < 0.3:  # agulha com cruz
                    draw.polygon([(x + 2, top), (x + w // 2, top - int(w * 1.6)), (x + w - 2, top)], fill=color)
                    cx, cy = x + w // 2, top - int(w * 1.6)
                    draw.line([(cx, cy), (cx, cy - 7)], fill=color)
                    draw.line([(cx - 2, cy - 4), (cx + 2, cy - 4)], fill=color)
                elif kind < 0.55:  # telhado de duas águas
                    draw.polygon([(x - 2, top), (x + w // 2, top - w // 2), (x + w + 2, top)], fill=color)
                elif kind < 0.8:  # topo desabado
                    for step in range(0, w, 4):
                        draw.rectangle([x + step, top - int(rng.integers(0, 9)), x + step + 3, top], fill=color)
                else:  # ameias
                    for step in range(0, w, 6):
                        draw.rectangle([x + step, top - 4, x + step + 2, top], fill=color)
                # Janelas vazadas: mostram o céu por dentro da ruína.
                if h > 34 and rng.random() < 0.6:
                    wx = x + int(rng.integers(3, max(w - 6, 4)))
                    wy = top + int(rng.integers(6, 16))
                    draw.rectangle([wx, wy, wx + 2, wy + 6], fill=(0, 0, 0, 0))
    image = _wrapped(width, height, paint)
    # Névoa no pé: some em pontilhado para o tom do horizonte.
    y, x = np.mgrid[0:height, 0:width]
    haze = np.clip((y - (height - 46)) / 46.0, 0, 1)
    veil = (haze > BAYER[y % 4, x % 4]) & (image[..., 3] > 0)
    image[veil] = (38, 48, 43, 255)
    return image


def _tree(draw: ImageDraw.ImageDraw, rng: np.random.Generator, x: float, base: float, size: float, color) -> None:
    def branch(px: float, py: float, angle: float, length: float, width: int, depth: int) -> None:
        ex, ey = px + np.cos(angle) * length, py - np.sin(angle) * length
        draw.line([(px, py), (ex, ey)], fill=color, width=max(width, 1))
        if depth <= 0 or length < 5:
            return
        for _ in range(int(rng.integers(2, 4))):
            branch(ex, ey, angle + float(rng.uniform(-0.75, 0.75)), length * float(rng.uniform(0.55, 0.78)), width - 1, depth - 1)
    branch(x, base, np.pi / 2 + float(rng.uniform(-0.12, 0.12)), size, 4, 4)


def mid(seed: int = 33) -> np.ndarray:
    """Bosque seco, cruzes e forcas: perto o bastante para ler os galhos."""
    width, height = 512, 190
    rng = np.random.default_rng(seed)
    color = (13, 16, 20, 255)

    def paint(draw: ImageDraw.ImageDraw, period: int) -> None:
        # Morro baixo de terra.
        xs = np.arange(period * 3)
        hill = height - 16 - (value_noise(xs, 0, 60, period, seed) * 18).astype(np.int64)
        for px in range(period, period * 2):
            draw.line([(px, int(hill[px])), (px, height)], fill=color)
            draw.line([(px - period, int(hill[px])), (px - period, height)], fill=color)
            draw.line([(px + period, int(hill[px])), (px + period, height)], fill=color)
        for _ in range(9):
            x = period + float(rng.integers(0, period))
            _tree(draw, rng, x, float(hill[int(x)]) + 2, float(rng.uniform(34, 58)), color)
        for _ in range(7):  # cruzes de cova, tortas
            x = period + int(rng.integers(0, period))
            base = int(hill[x])
            lean = int(rng.integers(-3, 4))
            draw.line([(x, base), (x + lean, base - 16)], fill=color, width=2)
            draw.line([(x + lean - 5, base - 11), (x + lean + 5, base - 12 + lean // 2)], fill=color, width=2)
        for _ in range(2):  # forca com um corpo
            x = period + int(rng.integers(0, period))
            base = int(hill[x])
            draw.line([(x, base), (x, base - 52)], fill=color, width=3)
            draw.line([(x, base - 52), (x + 20, base - 52)], fill=color, width=3)
            draw.line([(x + 18, base - 52), (x + 18, base - 40)], fill=color)
            draw.ellipse([x + 15, base - 41, x + 21, base - 35], fill=color)
            draw.rectangle([x + 16, base - 35, x + 20, base - 20], fill=color)
    return _wrapped(width, height, paint)


def fore(seed: int = 47) -> np.ndarray:
    """Primeiro plano: mato seco, espinhos e estacas, quase pretos."""
    width, height = 512, 46
    rng = np.random.default_rng(seed)
    color = (5, 4, 7, 255)

    def paint(draw: ImageDraw.ImageDraw, period: int) -> None:
        draw.rectangle([0, height - 7, period * 3, height], fill=color)
        for _ in range(150):  # folhas de capim
            x = period + float(rng.integers(0, period))
            h = float(rng.uniform(6, 22))
            lean = float(rng.uniform(-6, 6))
            draw.line([(x, height - 5), (x + lean * 0.4, height - 5 - h * 0.6), (x + lean, height - 5 - h)], fill=color)
        for _ in range(5):  # estacas tortas, uma ou outra com caveira
            x = period + int(rng.integers(0, period))
            h = int(rng.integers(22, 38))
            lean = int(rng.integers(-4, 5))
            draw.line([(x, height), (x + lean, height - h)], fill=color, width=3)
            if rng.random() < 0.5:
                draw.ellipse([x + lean - 4, height - h - 7, x + lean + 4, height - h + 1], fill=color)
        for _ in range(6):  # moitas de espinho
            x = period + float(rng.integers(0, period))
            for _ in range(7):
                angle = float(rng.uniform(0.3, np.pi - 0.3))
                length = float(rng.uniform(8, 20))
                draw.line([(x, height - 4), (x + np.cos(angle) * length, height - 4 - np.sin(angle) * length)], fill=color)
    return _wrapped(width, height, paint)


# --- Salas ------------------------------------------------------------------------

def masonry(row_height: int, rows: int, ramp: str, shade: float, seed: int) -> np.ndarray:
    """Alvenaria chapada que repete nos dois sentidos (PERIOD x row_height * rows)."""
    height = row_height * rows
    y, x = np.mgrid[0:height, 0:PERIOD]
    row = y // row_height
    slots = PERIOD // (row_height * 3)
    width = PERIOD // slots
    shift = (hash2(row, 0, seed) * PERIOD).astype(np.int64)
    local = (x + shift) % PERIOD
    stone = local // width
    in_stone = local - stone * width
    tone = 3 + np.round((hash2(stone, row, seed + 2) - 0.5) * 2.4).astype(np.int64)
    worn = fbm(x, y, 22, PERIOD, seed + 3)
    tone = tone + (worn > 0.62).astype(np.int64) - (worn < 0.36).astype(np.int64)
    tone = tone + ((in_stone == 1) | (y % row_height == 0)).astype(np.int64)  # aresta iluminada
    grain = hash2(x, y, seed + 4)
    tone = tone + (grain > 0.93).astype(np.int64) - (grain < 0.07).astype(np.int64)
    image = _ramp_image(ramp, tone)
    joint = (in_stone == 0) | (y % row_height == row_height - 1)
    image[joint] = RAMPS[ramp][0]
    # Pedras que faltam: um buraco escuro aqui e ali.
    missing = hash2(stone, row, seed + 6) < 0.06
    image[missing & ~joint] = RAMPS[ramp][1]
    moss = joint & (fbm(x, y, 40, PERIOD, seed + 5) > 0.6) & (hash2(x, y, seed + 8) < 0.6)
    image[moss] = RAMPS["moss"][2]
    rgba = np.dstack([image, np.full(image.shape[:2], 255, dtype=np.uint8)])
    rgba[..., :3] = np.clip(rgba[..., :3] * shade, 0, 255).astype(np.uint8)
    return rgba


def block(seed: int = 61) -> np.ndarray:
    """Recheio do terreno maciço: continua o corte do chão no tom em que ele acaba."""
    return masonry(11, 24, "stone", 0.45, seed)


def backwall(seed: int = 73) -> np.ndarray:
    """Parede do fundo das salas fechadas: pedra grande, fria e quase no escuro."""
    image = masonry(16, 16, "stone_dark", 0.5, seed)
    image[..., :3] = np.clip(image[..., :3] * np.array([0.82, 0.9, 1.08]), 0, 255).astype(np.uint8)
    return image


def rockwall(seed: int = 91) -> np.ndarray:
    """Parede de rocha dos túneis: lascas grandes de pedra bruta com fresta escura
    entre elas, luz na beira de cima e veios de terra. Repete nos dois sentidos."""
    cells = 5
    size = PERIOD
    step = size / cells
    y, x = np.mgrid[0:size, 0:size]
    best = np.full((size, size), 1e9)
    second = np.full((size, size), 1e9)
    owner = np.zeros((size, size), dtype=np.int64)
    centre_x = np.zeros((size, size))
    centre_y = np.zeros((size, size))
    for gy in range(-1, cells + 1):
        for gx in range(-1, cells + 1):
            wx, wy = gx % cells, gy % cells
            # Lascas mais largas que altas: camadas de rocha deitadas.
            px = (gx + 0.15 + 0.7 * float(hash2(wx, wy, seed))) * step
            py = (gy + 0.15 + 0.7 * float(hash2(wx, wy, seed + 1))) * step
            dx, dy = (x - px) * 0.75, (y - py) * 1.6
            dist = np.sqrt(dx * dx + dy * dy)
            closer = dist < best
            second = np.where(closer, best, np.minimum(second, dist))
            best = np.where(closer, dist, best)
            owner = np.where(closer, wy * cells + wx, owner)
            centre_x = np.where(closer, px, centre_x)
            centre_y = np.where(closer, py, centre_y)
    # Fresta funda onde as lascas se encontram; em parte dela a rocha só
    # dobra (sem fresta), para não virar calçamento.
    gap = second - best
    whole = fbm(x, y, 30, size, seed + 7)
    crack = (gap < 2.0) & (whole > 0.38)
    fold = (gap < 2.0) & ~crack
    # Volume: cada lasca acende para cima e esquerda e escurece embaixo.
    rel_y = (y - centre_y) / step
    rel_x = (x - centre_x) / step
    face = -rel_y * 2.2 - rel_x * 0.8
    tone = 3 + np.round(face).astype(np.int64)
    tone += np.round((hash2(owner, 0, seed + 3) - 0.5) * 2.0).astype(np.int64)
    worn = fbm(x, y, 18, size, seed + 4)
    tone += (worn > 0.64).astype(np.int64) - (worn < 0.34).astype(np.int64)
    grain = hash2(x, y, seed + 5)
    tone += (grain > 0.94).astype(np.int64) - (grain < 0.06).astype(np.int64)
    tone = np.clip(tone, 1, 5)
    image = _ramp_image("stone_warm", tone)
    # Beira logo acima da fresta fica escura (sombra da lasca de cima).
    shade = np.roll(crack, -1, axis=0) | np.roll(crack, -2, axis=0)
    image[shade & ~crack] = RAMPS["stone_warm"][1]
    image[crack] = RAMPS["stone_warm"][0]
    image[fold] = RAMPS["stone_warm"][2]
    # Veios de terra e raiz correndo deitados entre as camadas.
    vein = fbm(x, y * 3, 40, size, seed + 6)
    earth = (np.abs(vein - 0.5) < 0.025) & ~crack
    image[earth] = RAMPS["dirt"][2]
    rgba = np.dstack([image, np.full(image.shape[:2], 255, dtype=np.uint8)])
    rgba[..., :3] = np.clip(rgba[..., :3] * np.array([0.5, 0.5, 0.58]), 0, 255).astype(np.uint8)
    return rgba


def main(preview_dir=None) -> None:
    print("Palco:")
    save_png(floor(0.6, 11), OUT / "floor_stone.png")
    save_png(floor(0.42, 23), OUT / "floor_earth.png")
    save_png(platform(), OUT / "platform.png")
    save_png(post(), OUT / "post.png")
    save_png(sky(), OUT / "sky.png")
    save_png(moon(), OUT / "moon.png")
    save_png(sun(), OUT / "sun.png")
    save_png(far(), OUT / "far.png")
    save_png(mid(), OUT / "mid.png")
    save_png(fore(), OUT / "fore.png")
    save_png(block(), OUT / "block.png")
    save_png(backwall(), OUT / "backwall.png")
    save_png(rockwall(), OUT / "backwall_rock.png")
    save_json({
        "period": PERIOD,
        "floors": {"stone": "floor_stone.png", "earth": "floor_earth.png", "soil": "floor_soil.png"},
        # A terra de fora da muralha (gen_soil.py): recheio próprio no lugar da
        # alvenaria e capim passando da linha do chão.
        "fills": {"soil": "fill_soil.png"},
        "lips": {"soil": "lip_soil.png"},
    }, OUT / "stage.json")


if __name__ == "__main__":
    main()
