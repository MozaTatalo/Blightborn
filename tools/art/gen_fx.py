"""Efeitos de habilidade em pixel art, quadro a quadro (assets/vfx).

- slash_fire_<raio>.png e slash_fire_up_<raio>.png: o corte em chamas (desce
  ou sobe); wave_fire.png: a onda de corte em fogo. A lâmina acesa do herói
  sai de gen_blade_fire.py.
- fire_small.png, fire_mid.png, fire_tall.png, fire_pillar.png: chamas em
  laço de quatro tamanhos, com a mesma rampa de cor dos braseiros. O jogo monta paredes,
  colunas e incêndios pondo várias lado a lado (ver src/vfx/pyre_fx.gd).

Cada folha tem FRAMES quadros na horizontal; a âncora é a base, ao centro.
"""
from __future__ import annotations

import numpy as np

from common import ASSETS, RAMPS, hash2, save_png

FRAMES = 8
#: nome -> (largura, altura, línguas no topo)
SIZES = {"fire_small": (16, 24, 1), "fire_mid": (24, 44, 2), "fire_tall": (36, 96, 3), "fire_pillar": (48, 200, 3)}

#: Raios (px) das folhas de giro; o jogo usa a mais próxima do golpe.
RING_SIZES = (36, 52, 70)


def flame_sheet(width: int, height: int, tongues: int, seed: int) -> np.ndarray:
    """Chama em laço feita de labaredas: bolhas de calor nascem na base,
    sobem balançando e encolhem. Somadas e cortadas em faixas de cor dão a
    chama de pixel art clássica, com línguas que se soltam no topo."""
    sheet = np.zeros((height, width * FRAMES, 4), dtype=np.uint8)
    ramp = RAMPS["fire"]
    rng = np.random.default_rng(seed)
    count = 6 + tongues * 6
    start = (rng.permutation(count) + rng.random(count) * 0.6) / count  # fases espalhadas: nunca pulsa junto
    lane = (rng.random(count) - 0.5) * 0.9             # coluna onde nasce (-1..1)
    reach = 0.55 + 0.45 * rng.random(count)            # até onde sobe (fração da altura)
    reach[:tongues] = 1.0                              # as línguas principais vão ao topo
    lane[:tongues] = (np.arange(tongues) - (tongues - 1) / 2) * 0.5
    size = 0.42 + 0.30 * rng.random(count)
    wobble = rng.random(count) * 2 * np.pi
    py, px = np.mgrid[0:height, 0:width]
    fx = px + 0.5 - width / 2
    fy = height - 0.5 - py                             # 0 na base
    half = width / 2
    for frame in range(FRAMES):
        field = np.zeros((height, width))
        # Brasa fixa na base: o pé da chama não pisca.
        base = 1.0 - (fx / (half * 0.86)) ** 2 - (fy / (half * 1.5)) ** 2
        field += np.clip(base, 0, 1) * 0.9
        for index in range(count):
            life = (frame / FRAMES + start[index]) % 1.0
            cy = life * reach[index] * (height - half * 0.3)
            cx = lane[index] * half * (1 - 0.6 * life) + np.sin(life * 5.0 + wobble[index]) * half * 0.22 * life
            radius = half * size[index] * (1 - life) ** 0.45 * (0.75 + 0.25 * min(life * 6, 1))
            if radius < 0.8:
                continue
            # Labareda mais alta que larga, com a ponta para cima.
            dy = (fy - cy) / (radius * 2.4)
            dx = fx - cx
            squeeze = radius * np.clip(1 - np.maximum(dy, 0) * 0.55, 0.25, 1)
            blob = 1 - (dx / squeeze) ** 2 - dy ** 2
            field += np.clip(blob, 0, 1) * (0.9 - 0.35 * life)
        cell = sheet[:, frame * width:(frame + 1) * width]
        # O fogo esfria subindo: o miolo claro fica embaixo.
        heat = field * (1.0 - 0.5 * fy / height)
        body = field > 0.22
        # Contorno escuro de 1 px: é o que faz a chama ler como desenho.
        edge = np.zeros_like(body)
        edge[1:, :] |= body[:-1, :]
        edge[:-1, :] |= body[1:, :]
        edge[:, 1:] |= body[:, :-1]
        edge[:, :-1] |= body[:, 1:]
        edge &= ~body
        cell[edge, :3] = ramp[1]
        cell[edge, 3] = 255
        for threshold, tone in ((0.0, 2), (0.55, 3), (1.05, 4), (1.7, 5), (2.5, 6)):
            mask = body & (heat > threshold)
            cell[mask, :3] = ramp[tone]
            cell[mask, 3] = 255
    return sheet


def _outlined(cell: np.ndarray, body: np.ndarray, tones: np.ndarray, ramp: list, outline: tuple) -> None:
    """Pinta ``body`` com os tons de ``tones`` (índices da rampa) e fecha com
    contorno escuro de 1 px. Tudo opaco: é isso que dá a cara de pixel art."""
    edge = np.zeros_like(body)
    edge[1:, :] |= body[:-1, :]
    edge[:-1, :] |= body[1:, :]
    edge[:, 1:] |= body[:, :-1]
    edge[:, :-1] |= body[:, 1:]
    edge &= ~body
    cell[edge, :3] = outline
    cell[edge, 3] = 255
    palette = np.array(ramp, dtype=np.uint8)
    cell[body, :3] = palette[np.clip(tones, 0, len(ramp) - 1)][body]
    cell[body, 3] = 255


def _ease(value: float) -> float:
    value = min(max(value, 0.0), 1.0)
    return 1 - (1 - value) ** 3


#: Rampa das lâminas: clara e fria, para o jogo tingir com a cor da classe.
BLADE = RAMPS["silver"]
SQUASH = 0.34


def ring_sheet(radius: int, ramp: list, seed: int, ragged: float) -> np.ndarray:
    """Giro visto de lado: a lâmina dá a volta num anel achatado. A metade de
    trás é mais escura, a ponta que corre é a mais grossa e clara."""
    width = radius * 2 + 16
    height = int(radius * SQUASH) * 2 + 20
    sheet = np.zeros((height, width * FRAMES, 4), dtype=np.uint8)
    py, px = np.mgrid[0:height, 0:width]
    x = px + 0.5 - width / 2
    y = py + 0.5 - height / 2
    theta = np.arctan2(y / SQUASH, x)
    dist = np.hypot(x, y / SQUASH)
    # Espessura na tela constante: nas laterais o anel é visto de frente.
    stretch = 1 / np.sqrt(np.cos(theta) ** 2 + (SQUASH * np.sin(theta)) ** 2)
    blade = 7.0 + radius * 0.10
    for frame in range(FRAMES):
        t = (frame + 0.5) / FRAMES
        head = np.pi + 2 * np.pi * 1.08 * _ease(t / 0.5)
        tail = np.pi + 2 * np.pi * 1.08 * min(max((t - 0.3) / 0.7, 0.0), 1.0) ** 1.4
        body = np.zeros((height, width), dtype=bool)
        tones = np.zeros((height, width), dtype=np.int64)
        for turn in (0, 1, 2):
            angle = theta + 2 * np.pi * turn
            along = (angle - tail) / max(head - tail, 1e-3)
            inside = (along >= 0) & (along <= 1)
            jag = 1 + ragged * (hash2(px // 2, py // 2 + frame, seed) - 0.5)
            thick = blade * (0.25 + 0.75 * along) * (1 - 0.3 * t) * jag
            depth = (radius - dist) / np.maximum(thick * stretch, 1e-3)   # 0 no fio, 1 por dentro
            band = inside & (depth >= 0) & (depth <= 1) & (thick > 0.9)
            front = np.sin(angle) >= 0
            tone = np.where(depth < 0.3, 6, np.where(depth < 0.62, 5, 3)) - np.where(along < 0.35, 1, 0)
            tone = np.where(front, tone, np.minimum(tone - 3, 2))
            tones = np.where(band & ~body, tone, tones)
            body |= band
        _outlined(sheet[:, frame * width:(frame + 1) * width], body, np.maximum(tones, 1), ramp, ramp[0])
    return sheet


def dust_sheet(width: int = 32, height: int = 20) -> np.ndarray:
    """Poeira rasteira: bolhas que nascem juntas, abrem, sobem e se desfazem."""
    sheet = np.zeros((height, width * FRAMES, 4), dtype=np.uint8)
    ramp = RAMPS["stone_warm"]
    rng = np.random.default_rng(7)
    count = 7
    lane = np.linspace(-1, 1, count) + (rng.random(count) - 0.5) * 0.2
    size = 3.5 + 2.5 * rng.random(count)
    lift = 0.3 + 0.7 * rng.random(count)
    py, px = np.mgrid[0:height, 0:width]
    fx = px + 0.5 - width / 2
    fy = height - 0.5 - py
    for frame in range(FRAMES):
        t = frame / (FRAMES - 1)
        field = np.zeros((height, width))
        for index in range(count):
            cx = lane[index] * (width / 2 - 6) * _ease(t * 1.4)
            cy = 2 + lift[index] * 9 * t
            radius = size[index] * (0.6 + 0.9 * min(t * 3, 1)) * (1 - max(t - 0.45, 0) / 0.55) ** 0.8
            if radius < 0.8:
                continue
            field = np.maximum(field, 1 - ((fx - cx) ** 2 + ((fy - cy) * 1.25) ** 2) / radius ** 2)
        body = field > 0
        # Luz de cima: o topo de cada bolha é mais claro.
        tones = np.where(field > 0.55, 5, np.where(field > 0.25, 4, 3))
        _outlined(sheet[:, frame * width:(frame + 1) * width], body, tones, ramp, ramp[1])
    return sheet


#: nome -> (largura, altura) das lascas de pedra.
SHARDS = {"shard_small": (12, 14), "shard_mid": (16, 24), "shard_large": (24, 38)}
SHARD_FRAMES = 7
#: Quanto da lasca está fora do chão em cada quadro: salta, segura, afunda.
SHARD_RISE = (0.4, 0.85, 1.0, 1.0, 0.95, 0.65, 0.3)


def shard_sheet(width: int, height: int, seed: int) -> np.ndarray:
    """Lasca de pedra facetada que salta do chão e volta a afundar."""
    sheet = np.zeros((height, width * SHARD_FRAMES, 4), dtype=np.uint8)
    ramp = RAMPS["stone"]
    py, px = np.mgrid[0:height, 0:width]
    tall = height - 2
    lean = 0.18
    for frame, rise in enumerate(SHARD_RISE):
        sink = (1 - rise) * tall
        up = (height - 0.5 - py) + sink            # altura dentro da pedra
        frac = up / tall
        centre = width / 2 + lean * up * (width / height) * 1.6
        half = (width / 2 - 1.5) * np.clip(1 - frac, 0, 1) ** 0.8
        off = px + 0.5 - centre
        body = (frac < 1) & (np.abs(off) < half) & (py < height)
        # Três facetas: luz na esquerda, sombra na direita, lascado no meio.
        chip = hash2(px // 2, (py + int(sink)) // 3, seed) > 0.72
        tones = np.where(off < -half * 0.2, 5, np.where(off < half * 0.35, 3, 2)) + np.where(chip, 1, 0)
        cell = sheet[:, frame * width:(frame + 1) * width]
        _outlined(cell, body, tones, ramp, ramp[0])
        # Fio quente no primeiro salto: a pedra ainda vem com a luz do golpe.
        if frame < 2:
            rim = body & (off < -half * 0.55)
            cell[rim, :3] = BLADE[6]
        # Pedrinhas soltas voando.
        if frame < 4:
            for index in range(3):
                gx = int(width / 2 + (index - 1) * width * 0.34 + (frame + 1) * (index - 1) * 0.8)
                gy = int(height - 3 - (frame + 1) * (3 + index) + frame * frame * 0.9)
                if 0 <= gx < width - 1 and 0 <= gy < height - 1 and not body[gy, gx]:
                    cell[gy:gy + 2 if index == 1 else gy + 1, gx:gx + 2 if index != 1 else gx + 1] = (*ramp[4], 255)
    return sheet


GLINT_FRAMES = 6


def glint_sheet(ramp: list, size: int = 41) -> np.ndarray:
    """Estrela de quatro pontas que cresce: o brilho da carga."""
    sheet = np.zeros((size, size * GLINT_FRAMES, 4), dtype=np.uint8)
    py, px = np.mgrid[0:size, 0:size]
    x = np.abs(px - size // 2).astype(float)
    y = np.abs(py - size // 2).astype(float)
    for frame in range(GLINT_FRAMES):
        long = 4.0 + frame * 3.0
        short = long * 0.62
        # Astroide: pontas finas em cruz, vertical maior.
        level = 1 - (np.sqrt(x / short) + np.sqrt(y / long)) ** 1.6
        body = level > 0
        tones = np.where(level > 0.62, 6, np.where(level > 0.34, 5, np.where(level > 0.14, 4, 3)))
        _outlined(sheet[:, frame * size:(frame + 1) * size], body, tones, ramp, ramp[1])
    return sheet


WAVE_FRAMES = 6


def wave_sheet(width: int = 36, height: int = 72, ramp: list = BLADE, ragged: float = 7.0) -> np.ndarray:
    """Onda de corte: uma lua em pé que voa para a direita, com a borda de
    trás se desfazendo em lascas (ou em labaredas, com a rampa de fogo)."""
    sheet = np.zeros((height, width * WAVE_FRAMES, 4), dtype=np.uint8)
    py, px = np.mgrid[0:height, 0:width]
    x = px + 0.5
    y = py + 0.5 - height / 2
    outer = height / 2 - 3
    for frame in range(WAVE_FRAMES):
        phase = frame / WAVE_FRAMES * 2 * np.pi
        front = np.hypot((x - (width - 3 - outer * 0.52)) / 0.52, y)      # elipse da frente
        gut = 9.0 + 1.5 * np.sin(phase)
        back = np.hypot((x - (width - 3 - outer * 0.52 - gut)) / 0.50, y * 1.08)
        tear = (hash2(px // 3 - frame, py // 2, 5) - 0.5) * ragged          # lascas correndo para trás
        body = (front < outer) & (back + tear > outer)
        depth = (outer - front) / 9.0
        tones = np.where(depth < 0.22, 6, np.where(depth < 0.5, 5, np.where(depth < 0.8, 4, 3)))
        _outlined(sheet[:, frame * width:(frame + 1) * width], body, tones, ramp, ramp[0 if ramp is BLADE else 1])
    return sheet


#: Raios (px) das folhas de corte em chamas; o jogo usa a mais próxima.
SLASH_SIZES = (30, 50, 82)
#: O arco do corte, de cima para baixo (graus; 0 = para a frente).
SLASH_ARC = (-100.0, 66.0)


def flame_slash_sheet(radius: int, seed: int, rising: bool = False) -> np.ndarray:
    """Corte em chamas: a lua do golpe desce na frente do herói feita de fogo,
    com o fio claro por fora e a borda de dentro rasgada; depois esfria e se
    solta em labaredas que sobem. Com ``rising`` o mesmo arco é varrido de
    baixo para cima (as labaredas continuam subindo)."""
    ramp = RAMPS["fire"]
    pad = 14
    width = radius + pad * 2
    height = radius * 2 + pad * 2 + 40  # folga para as labaredas subirem
    sheet = np.zeros((height, width * FRAMES, 4), dtype=np.uint8)
    py, px = np.mgrid[0:height, 0:width]
    x = px + 0.5 - pad
    y = py + 0.5 - height / 2
    theta = np.arctan2(y, x)
    dist = np.hypot(x, y)
    start, end = np.radians(SLASH_ARC[0]), np.radians(SLASH_ARC[1])
    whole = (theta - start) / (end - start)                 # 0 no alto, 1 embaixo
    blade = 7.0 + radius * 0.18
    rng = np.random.default_rng(seed)
    count = 7 + radius // 5
    spot = np.sort(rng.random(count))                       # onde cada labareda nasce no arco
    tall = 9.0 + rng.random(count) * (8.0 + radius * 0.2)
    wide = 2.2 + rng.random(count) * 2.2
    sway = rng.random(count) * 6.28
    for frame in range(FRAMES):
        t = (frame + 0.5) / FRAMES
        head = _ease(t / 0.38)
        tail = min(max((t - 0.30) / 0.70, 0.0), 1.0) ** 1.3
        swept = 1 - whole if rising else whole
        along = (swept - tail) / max(head - tail, 1e-3)
        jag = 1 + 0.9 * (hash2((theta * radius / 3.0).astype(int), frame, seed) - 0.5)
        thick = blade * np.sin(np.pi * np.clip(whole, 0, 1)) ** 0.7 * (1 - 0.45 * t) * jag
        depth = (radius - dist) / np.maximum(thick, 1e-3)   # 0 no fio, 1 por dentro
        body = (along >= 0) & (along <= 1) & (depth >= 0) & (depth <= 1) & (thick > 0.9)
        cool = int(t * 2.6)
        tones = np.where(depth < 0.28, 6, np.where(depth < 0.55, 5, np.where(depth < 0.8, 4, 3))) - cool
        # Labaredas: nascem onde a ponta do corte já passou, sobem e morrem.
        for index in range(count):
            born = (1 - spot[index] if rising else spot[index]) * 0.38 + 0.04
            life = (t - born) / 0.55
            if life <= 0 or life >= 1:
                continue
            angle = start + (end - start) * spot[index]
            root_x, root_y = np.cos(angle) * (radius - 2), np.sin(angle) * (radius - 2)
            grow = np.sin(np.pi * min(life * 1.25, 1.0)) ** 0.6
            lift = life * 6.0
            up = (root_y - lift) - y                          # altura acima da raiz
            frac = up / max(tall[index] * grow, 1.0)
            centre = root_x - 3.0 * life + np.sin(up * 0.6 + sway[index] + frame * 1.3) * 1.2 * np.clip(frac, 0, 1)
            half = wide[index] * np.clip(1 - frac, 0, 1) ** 0.8 * (1 - 0.5 * life)
            tongue = (frac >= 0) & (frac <= 1) & (np.abs(x - centre) <= np.maximum(half, 0.5)) & (half > 0.3)
            tone = np.where(frac < 0.3, 5, np.where(frac < 0.65, 4, 3)) - int(life * 2.2)
            tones = np.where(tongue & ~body, tone, tones)
            body |= tongue
        _outlined(sheet[:, frame * width:(frame + 1) * width], body, np.maximum(tones, 2), ramp, ramp[1])
    return sheet


def main() -> None:
    print("Efeitos em pixel art:")
    vfx = ASSETS / "vfx"
    for seed, (name, (width, height, tongues)) in enumerate(SIZES.items()):
        save_png(flame_sheet(width, height, tongues, seed * 11 + 3), vfx / f"{name}.png")
    for radius in RING_SIZES:
        save_png(ring_sheet(radius, BLADE, radius, 0.0), vfx / f"ring_{radius}.png")
        save_png(ring_sheet(radius, RAMPS["fire"], radius, 0.9), vfx / f"ring_fire_{radius}.png")
    save_png(dust_sheet(), vfx / "dust.png")
    for seed, (name, (width, height)) in enumerate(SHARDS.items()):
        save_png(shard_sheet(width, height, seed + 21), vfx / f"{name}.png")
    save_png(glint_sheet(BLADE), vfx / "glint.png")
    save_png(glint_sheet(RAMPS["fire"]), vfx / "glint_fire.png")
    save_png(wave_sheet(), vfx / "wave.png")
    save_png(wave_sheet(ramp=RAMPS["fire"], ragged=13.0), vfx / "wave_fire.png")
    for radius in SLASH_SIZES:
        save_png(flame_slash_sheet(radius, radius + 3), vfx / f"slash_fire_{radius}.png")
        save_png(flame_slash_sheet(radius, radius + 5, True), vfx / f"slash_fire_up_{radius}.png")


if __name__ == "__main__":
    main()
