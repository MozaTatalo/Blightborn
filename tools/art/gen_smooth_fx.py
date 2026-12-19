"""Gera os efeitos LISOS em cinza (estilo dos jogos de luta 2D) do Aurélio.

Experimento pedido pelo Italo (2026-12-18): os efeitos especiais saem do
pixel art e ficam lisos, em alta resolução, como nos efeitos do MUGEN/JUS.
Cada efeito é um desenho em CINZA (o brilho de cada ponto) num quadro 3x
maior que o tamanho em que aparece; o jogo desenha a 1/3 com filtro liso e
pinta o cinza pela rampa do elemento (src/vfx/element_smooth.gdshader).

Formas (todas desenhadas por conta, nada copiado de outro jogo):
  smooth_crescent  corte em lua que desce na frente do herói
  smooth_rising    o mesmo corte subindo
  smooth_spin      giro achatado em volta do herói (Meia-Lua)
  smooth_burst     estouro de impacto (clarão, raios e anel)
  smooth_flame_N   chamas que tremulam (4 tamanhos: Pira, chão, corpo)
  smooth_star_s/m/l  faísca de acerto pela força do golpe
  smooth_comet     faixa de fogo do avanço (I), esticada pelo jogo
  smooth_slit_fan  fenda no corpo que abre em leque de fogo (I)
  smooth_x         X do Corte de Passagem que estoura
  smooth_ember_scar / smooth_grave_burst   risco e vela de cova (Sete Covas)
  smooth_wave      onda de fogo que voa
  smooth_cut_draw / smooth_cut_hold / smooth_cut_flare   constelação de
                   riscos da Sete Covas: risca, fica aceso, estoura
  smooth_iaido     o 7º corte da Sete Covas, longo e reto
  smooth_wheel_back / smooth_wheel_front   roda de fogo da Meia-Lua (II),
                   metade de trás (passa atrás do herói) e da frente
  smooth_scorch_moon   meia-lua queimada no chão que vira fuligem
  smooth_wheel_roll    roda de fogo em pé que rola no chão (II nível 3)
  smooth_crack     rachadura de luz que corre pelo chão para os dois lados (IV)
  smooth_column    coluna de fogo com a cabeça abrindo em rolo (IV)
  smooth_ember_ring  círculo de brasas que acende no chão na carga (IV)
  smooth_ribbon    fita de fogo presa à lâmina (Z em chamas): x = idade da
                   amostra (0 = agora, 1 = cauda), y = da base (embaixo) à
                   ponta da lâmina e às línguas além da ponta (em cima)

Uso: python tools/art/gen_smooth_fx.py   (grava em assets/vfx/smooth/)
"""
import json
import math
import os

import numpy as np
from PIL import Image, ImageFilter

S = 3  # resolução do desenho em relação ao jogo
OUT = os.path.join(os.path.dirname(__file__), "..", "..", "assets", "vfx", "smooth")
RNG = np.random.default_rng(7)


def grid(w, h, cx, cy):
    """Coordenadas (em px do jogo) de cada ponto do quadro, relativas ao centro."""
    ys, xs = np.mgrid[0:h * S, 0:w * S].astype(np.float32)
    return (xs + 0.5) / S - cx, (ys + 0.5) / S - cy


def smoothstep(a, b, x):
    t = np.clip((x - a) / (b - a), 0.0, 1.0)
    return t * t * (3 - 2 * t)


def blur(arr, radius):
    img = Image.fromarray(np.clip(arr * 255, 0, 255).astype(np.uint8), "L")
    return np.asarray(img.filter(ImageFilter.GaussianBlur(radius)), np.float32) / 255.0


def finish(intensity, glow=0.35, soft=1.0, halo_px=6.0):
    """Amacia, junta um halo largo e devolve a imagem RGBA em cinza."""
    core = blur(intensity, soft * S * 0.5)
    halo = blur(intensity, halo_px * S) * glow
    value = np.clip(core + halo * (1 - core), 0, 1)
    alpha = np.clip(value * 1.5, 0, 1)
    gray = np.clip(value, 0, 1)
    rgba = np.zeros(gray.shape + (4,), np.uint8)
    rgba[..., 0] = rgba[..., 1] = rgba[..., 2] = (gray * 255).astype(np.uint8)
    rgba[..., 3] = (alpha * 255).astype(np.uint8)
    return Image.fromarray(rgba, "RGBA")


STREAKS = RNG.uniform(0.15, 0.9, 7)
STREAK_LEN = RNG.uniform(0.35, 0.95, 7)


def tongues(u, frame, count=9, seed=5):
    """Altura (0-1) das línguas de fogo ao longo do arco; mudam a cada quadro."""
    rng = np.random.default_rng(seed)
    wave = np.zeros_like(u)
    for k in range(1, 4):
        phase = rng.uniform(0, 2 * np.pi)
        wave += np.sin(u * np.pi * count * k + phase + frame * 1.7 * k) / k
    return np.clip(0.5 + 0.45 * wave, 0, 1) ** 2


def crescent(w, h, cx, cy, radius, thick, a0, a1, head, tail, heat=1.0, frame=0, flame=0.0):
    """Lua de corte: arco de a0 (cauda) a a1 (ponta), mais grossa no meio.

    head: até onde a ponta já chegou (0-1 do arco); tail: até onde a cauda
    já sumiu. A borda de fora é uma faixa branca; dentro, cai liso com
    riscos de velocidade."""
    x, y = grid(w, h, cx, cy)
    r = np.hypot(x, y)
    a = np.arctan2(y, x)
    u = (a - a0) / (a1 - a0)
    inside = (u >= 0) & (u <= head)
    width = thick * np.maximum(np.sin(np.pi * np.clip(u / max(head, 1e-3), 0, 1)), 0.0) ** 0.7
    d = (radius - r) / np.maximum(width, 0.01)
    # Línguas de fogo saindo da borda de fora (d < 0), mais altas no meio.
    out = np.maximum(radius - r, -1e3) * -1.0          # px para fora da borda
    bent = u + out * 0.007                              # a língua deita para a cauda
    lick = tongues(bent, frame, count=6) * flame * np.maximum(np.sin(np.pi * np.clip(u, 0, 1)), 0.0) ** 0.6
    outside = np.clip(1 - out / np.maximum(lick * thick, 0.01), 0, 1) ** 1.2
    body = inside & (d >= -3.0) & (d <= 1.0)
    edge = np.exp(-((d - 0.06) / 0.14) ** 2) * 1.2
    fall = (1 - smoothstep(0.0, 1.0, d)) ** 0.9
    streak = np.zeros_like(d)
    for p, length in zip(STREAKS, STREAK_LEN):
        on = (u > tail + (1 - length) * (1 - tail)) * np.exp(-((d - p) / 0.025) ** 2)
        streak = np.maximum(streak, on * (1 - d) * 0.9)
    fall = np.where(d >= 0, fall, 0.0)
    value = np.maximum.reduce([edge, fall * 0.95, streak, np.where(d < 0, outside * 0.85, 0.0)])
    value *= smoothstep(tail, tail + 0.3, u)          # cauda some lisa
    value *= 0.55 + 0.45 * smoothstep(0, head, u)     # ponta mais quente
    return np.where(body, value * heat, 0.0)


def spin(w, h, cx, cy, radius, squash, thick, head, length, heat=1.0):
    """Giro achatado: a ponta corre o anel e deixa uma cauda que apaga."""
    x, y = grid(w, h, cx, cy)
    yy = y / squash
    r = np.hypot(x, yy)
    a = np.mod(np.arctan2(yy, x), 2 * np.pi)
    behind = np.mod(head - a, 2 * np.pi)              # quanto atrás da ponta
    u = 1 - behind / length                           # 1 na ponta, 0 no fim da cauda
    ring = np.exp(-((r - radius) / thick) ** 2)
    outer = np.exp(-((r - radius - thick * 0.3) / (thick * 0.3)) ** 2) * 1.4
    value = np.maximum(ring * 1.0, outer) * np.clip(u, 0, 1) ** 0.7
    front = 0.55 + 0.45 * smoothstep(-0.3, 0.6, np.sin(a))   # metade da frente (embaixo) mais forte
    return value * front * heat


def burst(w, h, cx, cy, frame, frames, rays=7, seed=3):
    x, y = grid(w, h, cx, cy)
    r = np.hypot(x, y)
    a = np.arctan2(y, x)
    t = frame / (frames - 1)
    rng = np.random.default_rng(seed)
    turn = rng.uniform(0, np.pi)
    lengths = rng.uniform(0.6, 1.0, rays)
    flash = np.exp(-(r / (6 + 9 * t)) ** 2) * (1 - t) ** 1.2 * 1.6
    ray = np.zeros_like(r)
    for index in range(rays):
        angle = turn + index * 2 * np.pi / rays + rng.uniform(-0.25, 0.25)
        diff = np.angle(np.exp(1j * (a - angle)))
        reach = (16 + 22 * math.sqrt(t)) * lengths[index]
        sharp = np.exp(-(diff * r / (1.6 + 0.10 * r)) ** 2) * 1.3
        ray = np.maximum(ray, sharp * (1 - smoothstep(reach * 0.4, reach, r)))
    ray *= (1 - t) ** 0.9
    ring_r = 6 + 22 * t
    ring = np.exp(-((r - ring_r) / (1.6 + 1.5 * (1 - t))) ** 2) * (1 - t) * 0.9 * smoothstep(0.05, 0.2, t)
    return np.maximum.reduce([flash, ray, ring])


def _tongue(x, up, h, half, p, rng, height=1.0, shift=0.0, lean=0.0, cup=False):
    """Uma língua de chama (base redonda no chão, ponta fina que serpenteia)."""
    hh = h * height
    v = up / hh
    sway = np.zeros_like(v)
    for k in range(1, 4):
        sway += rng.uniform(0.12, 0.26) / k * np.sin(2 * np.pi * (k + 0.5) * v - k * p + rng.uniform(0, 6.3))
    sway = shift + (sway + lean * v) * half * np.clip(v, 0, 1.2) ** 1.1
    xs = x - sway
    profile = half * smoothstep(-0.35, 0.1, v) * np.clip(1 - v, 0, 1) ** 0.75 + 0.01
    edge = (profile - np.abs(xs)) / profile
    cut = np.zeros_like(v)
    for k in range(1, 4):
        cut += (np.sin(xs / half * (2.5 + k) + rng.uniform(0, 6.3))
                * np.sin(2 * np.pi * (1.5 * k) * v - 2 * k * p + rng.uniform(0, 6.3)) / k)
    shape = smoothstep(0.0, 0.35, edge + 0.45 * cut * v - 0.2 * v)
    inner = smoothstep(0.0, 0.9, edge)
    hot = np.exp(-(xs / (half * 0.5)) ** 2) * np.clip(1 - v * 1.5, 0, 1) ** 1.6
    value = shape * (0.30 + 0.42 * inner * np.clip(1 - v, 0, 1) ** 0.8) + hot * 0.32 * shape
    if cup:
        return value * smoothstep(-0.30, -0.02, v) * (v < 1.05)
    return value * smoothstep(-0.02, 0.08, v + 0.04) * (v < 1.05)


def flame(w, h, frame, frames, seed=1, base=None, tall=None, wide=None, cup=False):
    """Labareda que tremula sem fim: base larga no pé do quadro e três
    línguas (a do meio mais alta). O movimento é feito só de senos com
    frequência inteira no tempo, então o quadro [frames] volta igual ao 0 (a
    folha emenda). As ondas sobem: a chama parece subir parada no lugar."""
    bx, by = base if base is not None else (w * 0.5, h)
    x, y = grid(w, h, bx, by)
    up = -y
    h = tall if tall is not None else h
    half = (wide if wide is not None else w) * 0.44
    p = 2 * np.pi * frame / frames
    rng = np.random.default_rng(seed)
    value = _tongue(x, up, h, half, p, rng, 0.98, cup=cup)
    value = np.maximum(value, _tongue(x, up, h, half * 0.62, p + 2.1, rng, 0.62, -half * 0.55, -0.5, cup))
    value = np.maximum(value, _tongue(x, up, h, half * 0.58, p + 4.2, rng, 0.55, half * 0.55, 0.5, cup))
    # Pedaços soltos que se desprendem da ponta e sobem.
    for k in range(2):
        phase = (frame / frames + k / 2.0) % 1.0
        cx = (rng.uniform(-0.3, 0.3) + 0.2 * np.sin(2 * np.pi * phase)) * half
        cy = (0.70 + 0.30 * phase) * h
        size = half * (0.30 - 0.18 * phase)
        blob = np.exp(-(((x - cx) / size) ** 2 + ((up - cy) / (size * 1.5)) ** 2)) * (1 - phase) * 0.55
        value = np.maximum(value, blob)
    return np.clip(value, 0, 1.1)


def stroke(w, h, cx, cy, p0, p1, thick, head=1.0, tail=0.0, heat=1.0, frame=0, flame_amount=0.0, seed=0):
    """Risco reto de p0 a p1 (px do jogo, relativos ao centro): miolo branco
    fino, corpo que cai liso para as bordas, pontas finas. Línguas de fogo
    sobem do lado de cima. head/tail: quanto do risco já apareceu/sumiu."""
    x, y = grid(w, h, cx, cy)
    p0 = np.array(p0, np.float32)
    p1 = np.array(p1, np.float32)
    along = p1 - p0
    length = float(np.hypot(*along))
    t = along / length
    n = np.array([t[1], -t[0]])
    if n[1] > 0:
        n = -n                                  # normal para cima
    rx, ry = x - p0[0], y - p0[1]
    u = (rx * t[0] + ry * t[1]) / length
    d = rx * n[0] + ry * n[1]                   # > 0 = em cima do risco
    shape = np.clip(np.sin(np.pi * np.clip(u, 0, 1)), 0, 1) ** 0.6
    lick = tongues(u, frame, count=5, seed=seed) * flame_amount * shape
    width = thick * shape * np.where(d > 0, 1.0 + 2.2 * lick, 1.0) + 0.01
    q = np.abs(d) / width
    core = np.exp(-(d / (thick * 0.22 * shape + 0.05)) ** 2) * 1.1
    body = (1 - smoothstep(0.0, 1.0, q)) ** 1.3 * (0.75 - 0.25 * (d > 0) * np.clip(q, 0, 1))
    value = np.maximum(core, body) * ((u >= tail) & (u <= head))
    value *= smoothstep(tail, tail + 0.15, u) * (1 - smoothstep(head - 0.1, head, u) * (head < 1))
    return value * heat


def fireball(w, h, cx, cy, radius, heat, frame, seed=9):
    """Bola de fogo fofa (vários bolos juntos), quente no meio."""
    x, y = grid(w, h, cx, cy)
    rng = np.random.default_rng(seed)
    value = np.zeros_like(x)
    for k in range(7):
        angle = rng.uniform(0, 2 * np.pi)
        off = rng.uniform(0.25, 0.5) * radius if k else 0.0
        size = radius * (rng.uniform(0.5, 0.7) if k else 0.8)
        px, py = math.cos(angle) * off, math.sin(angle) * off - frame * 0.6
        q = np.hypot(x - px, y - py) / size
        value = np.maximum(value, (1 - smoothstep(0.5, 1.0, q)) * (0.6 + 0.4 * (1 - q).clip(0, 1)))
    hot = np.exp(-(np.hypot(x, y) / (radius * 0.45)) ** 2) * 0.35
    return (value + hot) * heat


def smoke(w, h, cx, cy, frame, frames, count=6, spread=26.0, seed=11, gray=0.16):
    """Fumaça escura: bolas fofas que sobem, crescem e somem."""
    x, y = grid(w, h, cx, cy)
    rng = np.random.default_rng(seed)
    t = frame / max(frames - 1, 1)
    value = np.zeros_like(x)
    for _ in range(count):
        ox, oy = rng.uniform(-1, 1, 2) * spread
        size = rng.uniform(5, 9) * (1 + 0.8 * t)
        px, py = ox * (0.6 + 0.6 * t), oy * 0.6 - 18 * t
        blob = np.exp(-(((x - px) ** 2 + (y - py) ** 2) / (size * size)))
        value = np.maximum(value, blob)
    return value * gray * (1 - t) ** 0.8


def fade_border(frame, px=3.0, bottom=True):
    """Apaga o halo perto da borda do quadro: sem isso o brilho largo é
    cortado reto e aparece uma caixa em volta do efeito."""
    rgba = np.asarray(frame, np.float32)
    h, w = rgba.shape[:2]
    m = px * S
    ys, xs = np.mgrid[0:h, 0:w].astype(np.float32)
    edge = np.minimum.reduce([xs, w - 1 - xs, ys] + ([h - 1 - ys] if bottom else []))
    mask = smoothstep(0.0, m, edge)
    rgba[..., 3] *= mask
    return Image.fromarray(rgba.clip(0, 255).astype(np.uint8), "RGBA")


def save(name, frames, anchor, durations, bottom=True):
    os.makedirs(OUT, exist_ok=True)
    frames = [fade_border(f, bottom=bottom) for f in frames]
    width, height = frames[0].size
    sheet = Image.new("RGBA", (width * len(frames), height))
    for index, frame in enumerate(frames):
        sheet.paste(frame, (index * width, 0))
    sheet.save(os.path.join(OUT, name + ".png"))
    with open(os.path.join(OUT, name + ".json"), "w") as handle:
        json.dump({"frame": [width, height], "anchor": [anchor[0] * S, anchor[1] * S],
                   "scale": 1.0 / S, "durations": durations}, handle)
    print(name, sheet.size)


def main():
    # Corte em lua: 7 quadros, a ponta varre em 2 e a cauda apaga no resto.
    w, h, cx, cy = 116, 108, 32, 56
    steps = [(0.45, -1, 1.0), (0.85, -1, 1.0), (1, -0.2, 1.0), (1, 0.15, 0.95), (1, 0.45, 0.85),
             (1, 0.7, 0.7), (1, 0.9, 0.5)]
    frames = []
    for index, (head, tail, heat) in enumerate(steps):
        thick = 26 if index < 3 else 26 - 3.2 * (index - 2)
        frames.append(finish(crescent(w, h, cx, cy, 46, thick, -1.8, 1.3, head, tail, heat, index, 1.3)))
    durations = [40, 45, 55, 65, 75, 85, 95]
    save("smooth_crescent", frames, (cx, cy), durations)
    save("smooth_rising", [f.transpose(Image.FLIP_TOP_BOTTOM) for f in frames], (cx, h - cy), durations)

    # Giro da Meia-Lua: a ponta dá uma volta e meia, a cauda cresce e some.
    w, h, cx, cy = 132, 64, 66, 32
    frames = []
    for index in range(10):
        t = index / 9
        head = -0.4 + t * 3.2 * np.pi
        length = min(1.2 + t * 5.0, 4.4)
        heat = 1.0 if t < 0.7 else 1.0 - (t - 0.7) / 0.35
        frames.append(finish(spin(w, h, cx, cy, 50, 0.42, 10.0, head, length, heat), glow=0.6))
    save("smooth_spin", frames, (cx, cy), [48] * 10)

    # Estouro de impacto.
    w, h, cx, cy = 72, 72, 36, 36
    frames = [finish(burst(w, h, cx, cy, i, 7), glow=0.5, soft=0.6) for i in range(7)]
    save("smooth_burst", frames, (cx, cy), [30, 35, 40, 45, 50, 55, 60])

    flames()
    stars()
    comet()
    slit_fan()
    passing_x()
    ember_scar()
    grave_burst()
    wave()
    constellation()
    fire_wheel()
    scorch_moon()
    wheel_roll()
    ribbon()
    crack()
    column()
    ember_ring()


def star(w, h, cx, cy, size, frame, frames, rays, ring, seed):
    """Estrela de acerto: clarão no meio, raios finos que esticam e somem e,
    nos golpes fortes, um anel de choque que abre."""
    x, y = grid(w, h, cx, cy)
    r = np.hypot(x, y)
    a = np.arctan2(y, x)
    t = frame / (frames - 1)
    rng = np.random.default_rng(seed)
    turn = rng.uniform(0, np.pi)
    flash = np.exp(-(r / (size * (0.18 + 0.12 * t))) ** 2) * (1 - t) ** 1.4 * 1.5
    ray = np.zeros_like(r)
    for index in range(rays):
        angle = turn + index * 2 * np.pi / rays + rng.uniform(-0.22, 0.22)
        reach = size * rng.uniform(0.75, 1.2) * (0.8 + 0.2 * math.sqrt(t))
        diff = np.angle(np.exp(1j * (a - angle)))
        sharp = np.exp(-(diff * r / (0.55 + 0.05 * r)) ** 2) * 1.25
        ray = np.maximum(ray, sharp * (1 - smoothstep(reach * 0.3, reach, r)))
    ray *= (1 - t) ** 2.0
    value = np.maximum(flash, ray)
    if ring:
        radius = size * (0.25 + 0.55 * t)
        band = np.exp(-((r - radius) / (0.9 + 1.4 * (1 - t))) ** 2) * (1 - t) ** 0.8 * 0.85 * smoothstep(0.0, 0.25, t)
        value = np.maximum(value, band)
    return value


def stars():
    """Faísca de acerto pela força: pequena (golpe leve), média (forte) e
    grande (crítico), com anel nas duas maiores. O jogo gira ao acaso."""
    for name, size, rays, ring in [("s", 9, 5, False), ("m", 15, 7, True), ("l", 24, 9, True)]:
        w = h = int(size * 2.7)
        frames = [finish(star(w, h, w / 2, h / 2, size, i, 6, rays, ring, 3), glow=0.45, soft=0.5, halo_px=3)
                  for i in range(6)]
        save("smooth_star_" + name, frames, (w / 2, h / 2), [28, 32, 38, 44, 50, 56])


def comet():
    """I · Corte de Passagem: a faixa de fogo que o avanço deixa. A cabeça
    fica na borda da direita (o jogo estica a folha do ponto de partida até
    o herói); 4 quadros que emendam, as línguas tremulam para trás."""
    w, h = 160, 30
    cx, cy = 0.0, h / 2
    frames = []
    for i in range(4):
        x, y = grid(w, h, cx, cy)
        u = x / w
        thick = 1.0 + 9.0 * np.clip(u, 0, 1) ** 1.7
        lick = tongues(u * 1.4 + i * 0.09, i, count=7, seed=6) * np.clip(u, 0, 1) ** 0.8
        nose = np.sqrt(np.clip((w - 1.5 - x) / 9.0, 0, 1))
        top = np.where(y < 0, thick * (1.0 + 1.8 * lick), thick * (1.0 + 0.5 * lick)) * nose + 0.01
        band = (1 - smoothstep(0, 1, np.abs(y) / top)) ** 1.2 * (0.25 + 0.75 * np.clip(u, 0, 1))
        core = np.exp(-(y / (0.12 * thick + 0.12)) ** 2) * np.clip((u - 0.3) / 0.7, 0, 1) ** 1.5 * 0.95
        head = np.exp(-(((x - (w - 9)) / 5) ** 2 + (y / 3.5) ** 2)) * 0.85
        value = np.maximum.reduce([band * 0.62, core, head]) * smoothstep(0.0, 0.12, u)
        frames.append(finish(value, glow=0.4, soft=0.6, halo_px=3))
    save("smooth_comet", frames, (w, cy), [55] * 4)


def slit_fan():
    """I · a fenda que o avanço deixa no corpo do inimigo: uma linha branca
    fina que, um instante depois, abre em leque de fogo para a frente (o lado
    para onde o corte foi) e apaga em fumaça."""
    w, h, cx, cy = 80, 80, 30, 40
    frames = []
    for i in range(10):
        value = np.zeros((h * S, w * S), np.float32)
        if i <= 3:
            grow = [0.5, 1.0, 1.0, 1.0][i]
            line = stroke(w, h, cx, cy, (-9 * grow, -14 * grow), (9 * grow, 14 * grow), 1.3 + (1.2 if i == 3 else 0),
                          heat=[0.9, 1.0, 1.0, 1.25][i])
            value = np.maximum(value, line)
        if i >= 3:
            k = i - 3
            t = k / 6.0
            for j, ang in enumerate(np.linspace(-0.9, 0.9, 5)):
                reach = (10 + 24 * math.sqrt(t)) * (0.75 + 0.25 * math.cos(ang * 1.5)) * (1.0 if j % 2 == 0 else 0.8)
                tip = (math.cos(ang) * reach, math.sin(ang) * reach - 6 * t)
                value = np.maximum(value, stroke(w, h, cx, cy, (-2, 0), tip, 6.5 * (1 - 0.55 * t) + 1.0,
                                                 heat=(1.1 - t) * (0.85 if j % 2 else 1.0), frame=i + j,
                                                 flame_amount=1.3, seed=j))
            if 1 <= k <= 3:
                value = np.maximum(value, fireball(w, h, cx + 4, cy, [0, 9, 11, 10][k], [0, 1.0, 0.8, 0.55][k], k))
            if k == 0:
                value = np.maximum(value, burst(w, h, cx, cy, 1, 7, rays=6, seed=12) * 0.8)
            if k >= 3:
                value = np.maximum(value, smoke(w, h, cx + 12, cy - 6, k - 3, 4, count=4, spread=10, gray=0.2) * 0.8)
        frames.append(finish(value, glow=0.45, soft=0.6, halo_px=4))
    save("smooth_slit_fan", frames, (cx, cy), [45, 45, 60, 35, 40, 45, 55, 65, 75, 85])


#: Chamas da Pira, do chão ardendo e do inimigo queimando: o mesmo tamanho
#: (px do jogo) de cada folha de pixel art (fire_small, fire_mid, fire_tall,
#: fire_pillar), base no pé do quadro, 8 quadros que emendam.
FLAME_TIERS = [(16, 24, 2.0), (24, 44, 3.0), (36, 96, 4.0), (48, 200, 6.0)]


def flames():
    for tier, (w, h, halo) in enumerate(FLAME_TIERS):
        frames = [finish(flame(w, h, i, 8, seed=2 + tier), glow=0.3, soft=0.6, halo_px=halo) for i in range(8)]
        save("smooth_flame_%d" % tier, frames, (w / 2, h), [77] * 8, bottom=False)


def passing_x():
    """I · Corte de Passagem (nível 3): dois riscos em X que ficam no ar,
    ardendo, e estouram no quadro 6 (o jogo marca o estouro por aí)."""
    w, h, cx, cy = 156, 148, 78, 74
    a = ((-30, -30), (30, 30))
    b = ((-30, 30), (30, -30))
    frames = []
    for i in range(12):
        value = np.zeros((h * S, w * S), np.float32)
        if i < 6:
            heat = [1.0, 1.0, 1.0, 0.95, 0.92, 0.9][i]
            flick = 0.7 + 0.3 * (i % 2)
            value = stroke(w, h, cx, cy, *a, 7, head=min(1.0, 0.55 + i * 0.6), heat=heat,
                           frame=i, flame_amount=0.0 if i == 0 else flick, seed=1)
            if i >= 1:
                value = np.maximum(value, stroke(w, h, cx, cy, *b, 7, head=min(1.0, 0.6 + (i - 1) * 0.6),
                                                 heat=heat, frame=i + 3, flame_amount=flick, seed=2))
        else:
            k = i - 6
            if k == 0:
                value = np.maximum(stroke(w, h, cx, cy, *a, 7, heat=0.9), stroke(w, h, cx, cy, *b, 7, heat=0.9))
            ball = fireball(w, h, cx, cy, [16, 24, 29, 32, 34, 35][k], [1.1, 0.95, 0.75, 0.5, 0.3, 0.15][k], k)
            rays = burst(w, h, cx, cy, k + 1, 7, rays=9, seed=5) * 1.5 if k < 2 else 0
            soot = smoke(w, h, cx, cy - 4, k, 6, count=7, spread=22, gray=0.22)
            value = np.maximum.reduce([value, ball, rays + 0 * ball, soot])
        frames.append(finish(value, glow=0.45, soft=0.7, halo_px=5))
    save("smooth_x", frames, (cx, cy), [71] * 12)


def ember_scar():
    """III · Sete Covas: o risco curto em brasa que fica no ar até estourar."""
    w, h, cx, cy = 42, 42, 21, 21
    frames = []
    for i in range(6):
        pulse = 0.85 + 0.15 * math.sin(2 * np.pi * i / 6)
        value = stroke(w, h, cx, cy, (-14, 10), (14, -10), 2.6, heat=pulse, frame=i, flame_amount=0.6, seed=4)
        frames.append(finish(value, glow=0.5, soft=0.5, halo_px=3))
    save("smooth_ember_scar", frames, (cx, cy), [100] * 6)


def grave_burst():
    """III · o risco estoura e vira uma chama de vela de cova que apaga em
    fagulhas. O jogo começa no quadro 3 (os 3 primeiros são o risco)."""
    w, h, cx, cy = 76, 106, 38, 77
    frames = []
    for i in range(11):
        heat = [0.8, 0.9, 1.0, 1.2, 1.0, 1.0, 0.95, 0.85, 0.6, 0.35, 0.15][i]
        value = np.zeros((h * S, w * S), np.float32)
        if i <= 3:
            value = stroke(w, h, cx, cy, (-14, 10), (14, -10), 2.6 + (1.5 if i == 3 else 0), heat=heat,
                           frame=i, flame_amount=0.6, seed=4)
        if i >= 3:
            k = i - 3
            tall = [24, 52, 62, 58, 48, 36, 22, 12][k]
            wide = [18, 22, 21, 19, 17, 14, 11, 8][k]
            fire = flame(w, h, i, 8, seed=13, base=(cx, cy + 3), tall=tall, wide=wide, cup=True) * heat
            if k == 0:
                fire = np.maximum(fire, burst(w, h, cx, cy, 2, 7, rays=6, seed=8) * 0.7)
            if k >= 5:
                fire = np.maximum(fire, smoke(w, h, cx, cy - 22, k - 5, 4, count=3, spread=6, gray=0.18) * 0.8)
            value = np.maximum(value, fire)
        frames.append(finish(value, glow=0.4, soft=0.6, halo_px=4))
    save("smooth_grave_burst", frames, (cx, cy), [71] * 11)


def constellation():
    """III · Sete Covas: cada corte deixa um risco reto no ar em volta do
    inimigo (o jogo gira cada um). risca rápido (draw), fica aceso tremendo
    (hold, em loop) e, no clic da bainha, incha e rasga (flare)."""
    w, h, cx, cy = 52, 30, 26, 15
    half = 16.0
    frames = []
    for i, head in enumerate([0.35, 0.75, 1.0]):
        value = stroke(w, h, cx, cy, (-half, 0), (half, 0), 2.6, head=head, heat=1.3)
        value = np.maximum(value, burst(w, h, cx - half + 2 * half * head, cy, 1, 7, rays=4, seed=21 + i) * 0.35)
        frames.append(finish(value, glow=0.55, soft=0.5, halo_px=3))
    save("smooth_cut_draw", frames, (cx, cy), [25, 25, 35])
    frames = []
    for i in range(6):
        pulse = 1.02 + 0.1 * math.sin(2 * np.pi * i / 6)
        value = stroke(w, h, cx, cy, (-half, 0), (half, 0), 2.2, heat=pulse, frame=i, flame_amount=0.5, seed=31)
        frames.append(finish(value, glow=0.65, soft=0.5, halo_px=4))
    save("smooth_cut_hold", frames, (cx, cy), [80] * 6)
    w, h, cx, cy = 80, 44, 40, 22
    frames = []
    for k in range(6):
        grow = [1.0, 1.15, 1.3, 1.38, 1.42, 1.45][k]
        thick = [4.5, 7.0, 5.5, 3.5, 2.0, 1.0][k]
        heat = [1.4, 1.3, 1.05, 0.75, 0.45, 0.22][k]
        value = stroke(w, h, cx, cy, (-half * grow, 0), (half * grow, 0), thick, heat=heat, frame=k,
                       flame_amount=0.9, seed=41)
        if k <= 1:
            value = np.maximum(value, burst(w, h, cx, cy, k + 1, 7, rays=6, seed=43) * 0.7)
        frames.append(finish(value, glow=0.6, soft=0.5, halo_px=4))
    save("smooth_cut_flare", frames, (cx, cy), [30, 35, 40, 50, 60, 70])
    # O 7º corte (o da bainha): um risco só, longo e reto, que atravessa a
    # constelação inteira num quadro e some pela cauda.
    w, h, cx, cy = 156, 34, 78, 17
    half = 70.0
    frames = []
    steps = [(0.45, 0.0, 1.45, 2.4), (1.0, 0.0, 1.5, 3.0), (1.0, 0.05, 1.3, 2.6), (1.0, 0.3, 1.1, 2.0),
             (1.0, 0.55, 0.85, 1.5), (1.0, 0.78, 0.6, 1.1)]
    for i, (head, tail, heat, thick) in enumerate(steps):
        value = stroke(w, h, cx, cy, (-half, 0), (half, 0), thick, head=head, tail=tail, heat=heat, frame=i,
                       flame_amount=0.5, seed=51)
        if i == 1:
            value = np.maximum(value, burst(w, h, cx + half - 6, cy, 1, 7, rays=5, seed=53) * 0.5)
        frames.append(finish(value, glow=0.6, soft=0.5, halo_px=4))
    save("smooth_iaido", frames, (cx, cy), [25, 40, 45, 50, 60, 70])


def wheel_disk(w, h, cx, cy, radius, squash, thick, head, length, heat, frame):
    """Disco de fogo achatado (visto meio de lado): uma faixa larga que a
    ponta corre, com línguas saindo para fora e deitando para trás, e um
    redemoinho fraco no miolo."""
    x, y = grid(w, h, cx, cy)
    yy = y / squash
    r = np.hypot(x, yy)
    a = np.mod(np.arctan2(yy, x), 2 * np.pi)
    behind = np.mod(head - a, 2 * np.pi)
    u = np.clip(1 - behind / length, 0, 1)
    out = r - radius
    lick = tongues(a / (2 * np.pi) + out * 0.006, frame, count=10, seed=61) * u ** 0.4
    band = np.exp(-(np.minimum(out, 0) / (thick * 1.5)) ** 2) * np.exp(-(np.maximum(out, 0) / (thick * (0.3 + 2.4 * lick))) ** 2)
    rim = np.exp(-((out + thick * 0.1) / (thick * 0.25)) ** 2) * 1.4
    swirl = 0.5 + 0.5 * np.sin(a * 3 - r * 0.18 + frame * 0.9)
    inner = (1 - smoothstep(radius * 0.6, radius, r)) * smoothstep(radius * 0.15, radius * 0.6, r) * swirl * 0.3
    value = np.maximum.reduce([band, rim, inner]) * u ** 0.6 * (0.7 + 0.5 * u)
    value *= 0.35 + 0.65 * smoothstep(0.0, 0.22, behind)   # ponta arredondada, sem corte reto
    return value * heat


def fire_wheel():
    """II · Meia-Lua: a roda de fogo em volta do herói, em duas folhas. A
    metade de trás (em cima no quadro) é desenhada atrás do herói e mais
    escura; a da frente, na frente e clara. Mesmo ritmo do smooth_spin."""
    w, h, cx, cy = 132, 64, 66, 32
    back, front = [], []
    for index in range(10):
        t = index / 9
        head = -0.4 + t * 3.2 * np.pi
        length = min(1.4 + t * 5.0, 5.2)
        heat = 1.0 if t < 0.65 else 1.0 - (t - 0.65) / 0.4
        value = wheel_disk(w, h, cx, cy, 50, 0.42, 11.0, head, length, heat * 1.2, index)
        x, y = grid(w, h, cx, cy)
        far = 1 - smoothstep(-3.0, 3.0, y)
        back.append(finish(value * far * 0.72, glow=0.5, soft=0.6, halo_px=4))
        front.append(finish(value * (1 - far), glow=0.6, soft=0.6, halo_px=4))
    save("smooth_wheel_back", back, (cx, cy), [48] * 10)
    save("smooth_wheel_front", front, (cx, cy), [48] * 10)


def scorch_moon():
    """II · a meia-lua queimada no chão (a frente do anel, deitada): acende em
    brasa, esfria em fuligem escura e some. Cinza baixo = tom mais escuro da
    rampa, então o alfa é guardado à parte para a fuligem aparecer."""
    w, h, cx, cy = 132, 20, 66, 6
    x, y = grid(w, h, cx, cy)
    radius, squash = 50.0, 0.12
    yy = y / squash
    r = np.hypot(x, yy)
    arc = (yy >= -2) * np.exp(-((r - radius) / 7.0) ** 2)
    rng = np.random.default_rng(71)
    grain = blur(rng.uniform(0.6, 1.0, arc.shape).astype(np.float32), 1.5)
    frames = []
    steps = [(1.0, 1.0), (0.85, 1.0), (0.6, 1.0), (0.4, 0.95), (0.22, 0.9), (0.12, 0.85), (0.08, 0.7),
             (0.06, 0.5), (0.05, 0.3), (0.04, 0.12)]
    for glow_level, alpha_level in steps:
        shape = blur(arc * grain, 0.8 * S)
        gray = np.clip(shape * glow_level * 1.1, 0, 1)
        alpha = np.clip(shape * 1.6, 0, 1) * alpha_level
        rgba = np.zeros(gray.shape + (4,), np.uint8)
        rgba[..., 0] = rgba[..., 1] = rgba[..., 2] = (gray * 255).astype(np.uint8)
        rgba[..., 3] = (alpha * 255).astype(np.uint8)
        frames.append(Image.fromarray(rgba, "RGBA"))
    save("smooth_scorch_moon", frames, (cx, cy), [90, 110, 130, 150, 170, 190, 210, 230, 250, 270])


def wheel_roll():
    """II nível 3: roda de fogo em pé que rola pelo chão. O aro gira, o fogo
    sai do aro e escorre para trás e para cima como uma bola de fogo
    rolando (o jogo espelha quando ela vai para a esquerda). Braços curvos
    no miolo dão o giro. 8 quadros que emendam (meia volta)."""
    w, h, cx, cy = 76, 60, 46, 32
    radius = 17.0
    frames = []
    for index in range(8):
        x, y = grid(w, h, cx, cy)
        r = np.hypot(x, y)
        a = np.arctan2(y, x)
        spin = index * np.pi / 8
        out = r - radius
        lick = tongues((a + spin) / (2 * np.pi), index, count=8, seed=81)
        back = smoothstep(-0.4, 1.0, -np.cos(a)) * (0.7 + 0.3 * smoothstep(-1.0, 0.5, -np.sin(a)))
        reach = 1.6 + (5.0 + 16.0 * lick) * back
        band = np.exp(-(np.minimum(out, 0) / 4.0) ** 2) * np.exp(-(np.maximum(out, 0) / reach) ** 2)
        rim = np.exp(-((out + 0.8) / 1.3) ** 2) * 1.35
        arms = (0.5 + 0.5 * np.cos(3 * (a + spin) + r * 0.22)) ** 5 * (r < radius) * smoothstep(2.0, radius, r) * 0.75
        hub = np.exp(-(r / 3.0) ** 2)
        value = np.maximum.reduce([band * 0.85, rim, arms, hub])
        frames.append(finish(value, glow=0.55, soft=0.6, halo_px=4))
    save("smooth_wheel_roll", frames, (cx, cy), [45] * 8)


def ribbon():
    """Z em chamas: a textura que a WeaponTrail estica entre a base e a ponta
    da lâmina em cada amostra. A ponta da lâmina fica a 3/4 da altura; o
    quarto de cima são as línguas que passam da ponta."""
    w, h = 96, 32
    ys, xs = np.mgrid[0:h * S, 0:w * S].astype(np.float32)
    u = (xs + 0.5) / (w * S)                      # idade: 0 = agora
    v = 1.0 - (ys + 0.5) / (h * S)                # 0 = base, 1 = topo
    tip = 0.75
    lick = tongues(u * 1.0, 0, count=8, seed=91)
    reach = tip + (0.06 + 0.2 * lick) * (0.4 + 0.6 * u ** 0.5)
    blade = smoothstep(0.0, tip, v) ** 1.6 * (v <= tip)
    edge = np.exp(-((v - tip + 0.03) / 0.045) ** 2) * 1.25 * (1 - 0.5 * u)
    above = (v > tip) * (1 - smoothstep(tip, np.maximum(reach, tip + 0.01), v)) ** 1.2
    value = np.maximum.reduce([blade * 0.5, edge, above * 0.8])
    value *= (1 - smoothstep(0.55, 1.0, u)) * smoothstep(0.0, 0.04, u) * 0.6 + (1 - smoothstep(0.55, 1.0, u)) * 0.4
    value *= smoothstep(0.0, 0.08, v)
    os.makedirs(OUT, exist_ok=True)
    frame = finish(value, glow=0.35, soft=0.8, halo_px=2)
    frame.save(os.path.join(OUT, "smooth_ribbon.png"))
    print("smooth_ribbon", frame.size)


def crack():
    """IV · cravar: a rachadura de luz sai do ponto da lâmina e corre pelo
    chão para os dois lados, com galhos curtos, e esfria. Pé do quadro =
    chão (a rachadura fica 2 px acima)."""
    w, h, cx, cy = 200, 26, 100, 22
    rng = np.random.default_rng(101)
    path = {}
    for side in (-1, 1):
        xs = np.arange(0, 96, 6, dtype=np.float32)
        ys = np.concatenate([[0.0], np.cumsum(rng.uniform(-1.6, 1.6, len(xs) - 1))]).clip(-3, 1.5)
        path[side] = [(side * x, y) for x, y in zip(xs, ys)]
    forks = [(side, int(i), rng.uniform(8, 14), rng.uniform(-0.8, -0.35)) for side in (-1, 1)
             for i in rng.choice(np.arange(3, 13), 2, replace=False)]
    frames = []
    for k in range(9):
        reach = [0.2, 0.5, 0.8, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0][k]
        heat = [1.4, 1.35, 1.25, 1.1, 0.9, 0.7, 0.5, 0.32, 0.18][k]
        value = np.zeros((h * S, w * S), np.float32)
        for side in (-1, 1):
            pts = path[side]
            n = max(int(len(pts) * reach), 2)
            for i in range(1, n):
                fall = 1.0 - 0.55 * i / len(pts)
                value = np.maximum(value, stroke(w, h, cx, cy, pts[i - 1], pts[i], 1.6 * fall + 0.4,
                                                 heat=heat * fall) * 1.0)
            for fs, i, length, ang in forks:
                if fs != side or i >= n:
                    continue
                x0, y0 = pts[i]
                tip = (x0 + side * math.cos(ang) * length * 0.6, y0 + math.sin(ang) * length)
                value = np.maximum(value, stroke(w, h, cx, cy, (x0, y0), tip, 0.9, heat=heat * 0.8))
        if k <= 1:
            value = np.maximum(value, burst(w, h, cx, cy, k + 1, 7, rays=5, seed=103) * 0.8)
        frames.append(finish(value, glow=0.6, soft=0.5, halo_px=4))
    save("smooth_crack", frames, (cx, cy + 2), [30, 30, 35, 45, 60, 75, 90, 110, 130])


def column():
    """IV · a coluna da erupção: um jato sobe, bate no alto e a cabeça abre
    num rolo de fogo (uma bola que cresce e bolos que viram para fora e
    descem), o corpo queima em línguas e tudo vira fumaça. Base no pé do
    quadro."""
    w, h = 110, 200
    bx, by = 55, 196
    frames = []
    tops = [50, 110, 150, 158, 160, 158, 152, 140, 122, 100, 76, 52]
    heats = [1.3, 1.3, 1.25, 1.2, 1.1, 1.0, 0.92, 0.82, 0.68, 0.52, 0.38, 0.24]
    widths = [8, 11, 14, 16, 17, 17, 16, 15, 13, 11, 9, 7]
    for k in range(12):
        top, heat, body_w = tops[k], heats[k], widths[k]
        x, y = grid(w, h, bx, by)
        up = -y
        body = flame(w, h, k, 12, seed=111, base=(bx, by), tall=top * 1.08, wide=body_w * 2.6)
        core = np.exp(-(x / (body_w * 0.45)) ** 2) * (up > 0) * (1 - smoothstep(top * 0.7, top, up)) * 0.75
        value = np.maximum(body, core)
        if k >= 2:
            roll = (k - 2) / 9.0
            hy = -top + 4 * roll
            radius = 13 + 15 * math.sqrt(roll)
            value = np.maximum(value, fireball(w, h, bx, by + hy, radius * 0.85, 1.0 - 0.45 * roll, k, seed=117))
            # O rolo: bolos na borda da bola que viram para fora e descem.
            rng = np.random.default_rng(113)
            for j in range(7):
                ang = np.pi + j * np.pi / 6
                ox = math.cos(ang) * radius * (0.95 + 0.35 * roll)
                oy = math.sin(ang) * radius * 0.7 + radius * 0.6 * roll * abs(math.cos(ang))
                size = radius * rng.uniform(0.45, 0.6)
                q = np.hypot(x - ox, y - (hy + oy)) / size
                puff = (1 - smoothstep(0.5, 1.0, q)) * (0.5 + 0.4 * (1 - q).clip(0, 1))
                value = np.maximum(value, puff * (0.95 - 0.55 * roll))
            neck = np.exp(-(x / (body_w * 0.6)) ** 2) * smoothstep(top * 0.35, top * 0.75, up) * (up < top + 2) * 0.6
            value = np.maximum(value, neck * (1 - 0.5 * roll))
            if roll > 0.4:
                value = np.maximum(value, smoke(w, h, bx, by + hy - radius, k - 6, 6, count=7, spread=radius, gray=0.24))
        if k <= 1:
            value = np.maximum(value, burst(w, h, bx, by - 4, k + 1, 7, rays=6, seed=115) * 0.9)
        frames.append(finish(value * heat, glow=0.45, soft=0.7, halo_px=5))
    save("smooth_column", frames, (bx, by), [35, 40, 45, 55, 60, 65, 70, 80, 90, 100, 110, 120], bottom=False)


def ember_ring():
    """IV · carga: as brasas do chão em volta dele acendem uma a uma (num
    círculo deitado) e ficam acesas tremendo. O jogo estica a folha pela
    duração da carga."""
    w, h, cx, cy = 132, 24, 66, 12
    radius, squash = 52.0, 0.17
    count = 18
    rng = np.random.default_rng(121)
    angles = np.linspace(0, 2 * np.pi, count, endpoint=False) + rng.uniform(-0.12, 0.12, count)
    order = rng.permutation(count)
    frames = []
    for k in range(10):
        x, y = grid(w, h, cx, cy)
        value = np.zeros_like(x)
        lit = (k + 1) / 10.0 * count
        for rank, j in enumerate(order):
            if rank >= lit:
                continue
            ex = math.cos(angles[j]) * radius
            ey = math.sin(angles[j]) * radius * squash
            front = 0.65 + 0.35 * (math.sin(angles[j]) > 0)
            pulse = 0.8 + 0.25 * math.sin(k * 1.9 + j)
            size = rng.uniform(1.3, 2.2)
            dot = np.exp(-(((x - ex) / (size * 1.6)) ** 2 + ((y - ey) / size) ** 2))
            value = np.maximum(value, dot * pulse * front)
        ring = np.exp(-((np.hypot(x, y / squash) - radius) / 5.0) ** 2) * 0.22 * (k / 9.0)
        value = np.maximum(value, ring * (y > -1))
        frames.append(finish(value, glow=0.7, soft=0.5, halo_px=3))
    save("smooth_ember_ring", frames, (cx, cy), [90] * 10)


def wave():
    """Onda de fogo (corte que voa): lua em pé, barriga para a frente, o fogo
    escorrendo para trás. 6 quadros que emendam; o jogo encosta a borda da
    direita do quadro no nariz do golpe."""
    w, h, cx, cy = 60, 80, 10, 40
    frames = []
    for i in range(6):
        value = crescent(w, h, cx, cy, 34, 24 + 2 * math.sin(i), -1.2, 1.2, 1.0, -1.0, 1.0, i, 0.55)
        frames.append(finish(value, glow=0.4, soft=0.7, halo_px=4))
    save("smooth_wave", frames, (w, cy), [70] * 6)


def ash_fang():
    """S · Passo de Cinza: o rasgo que sobe. Uma presa de fogo CURVA (garra)
    que nasce aos pés dele, abre a barriga para a frente e fecha a ponta lá
    em cima, com línguas no lado de fora; sobe em 2 quadros, segura e a
    cauda apaga de baixo para cima virando fumaça."""
    w, h, cx, cy = 100, 150, 30, 146
    # Centro do arco: atrás e acima dos pés (a barriga fica 40 px à frente).
    ox, oy, radius = cx - 22, cy - 52, 62
    frames = []
    steps = [(0.5, -1.0, 1.2), (1.0, -1.0, 1.25), (1.0, 0.0, 1.1), (1.0, 0.2, 0.95), (1.0, 0.42, 0.8),
             (1.0, 0.62, 0.6), (1.0, 0.8, 0.38)]
    for i, (head, tail, heat) in enumerate(steps):
        thick = 15.0 - 1.4 * i
        value = crescent(w, h, ox, oy, radius, thick, 0.95, -1.15, head, tail, heat, i, 1.1)
        if i == 0:
            value = np.maximum(value, burst(w, h, cx + 12, cy - 4, 1, 7, rays=5, seed=6) * 0.8)
        if i >= 4:
            value = np.maximum(value, smoke(w, h, cx + 30, cy - 60, i - 4, 3, count=4, spread=12, gray=0.2))
        frames.append(finish(value, glow=0.45, soft=0.6, halo_px=4))
    save("smooth_ash_fang", frames, (cx, cy), [35, 40, 55, 60, 70, 80, 90])


def ash_puff():
    """S · Passo de Cinza: o sopro de cinza onde ele some e onde reaparece.
    Bolas fofas que abrem, sobem e somem. Folha em cinza, sem elemento."""
    w, h, cx, cy = 80, 90, 40, 62
    frames = []
    for i in range(7):
        t = i / 6.0
        x, y = grid(w, h, cx, cy)
        rng = np.random.default_rng(31)
        value = np.zeros_like(x)
        for _ in range(9):
            ox, oy = rng.uniform(-1, 1) * 14, rng.uniform(-1, 0.4) * 22
            size = rng.uniform(7, 12) * (0.55 + 0.9 * math.sqrt(t))
            px = ox * (0.5 + 1.1 * math.sqrt(t))
            py = oy * (0.6 + 0.7 * t) - 20 * t
            q = np.hypot(x - px, (y - py) * 1.15) / size
            value = np.maximum(value, (1 - smoothstep(0.35, 1.0, q)) * rng.uniform(0.6, 1.0))
        value *= (1 - t) ** 1.1 * 0.85
        frames.append(finish(value, glow=0.15, soft=1.2, halo_px=3))
    save("smooth_ash_puff", frames, (cx, cy), [40, 50, 60, 70, 80, 90, 100])


def grave_fang():
    """D · Sete Covas, o fecho: uma cova. O chão estoura num clarão baixo e
    uma labareda gorda no pé sobe afinando e dobrando a ponta para a frente
    (uma presa, não uma vela), segura e desaba em fumaça. O jogo abre várias
    em leque, de dentro para fora, cada uma deitada para o seu lado."""
    w, h, cx, cy = 84, 118, 34, 112
    frames = []
    talls = [14, 58, 92, 98, 90, 78, 60, 40, 24, 12]
    wides = [34, 34, 32, 30, 28, 25, 21, 16, 11, 7]
    heats = [1.1, 1.05, 1.0, 0.95, 0.92, 0.88, 0.8, 0.62, 0.4, 0.18]
    for i in range(10):
        value = flame(w, h, i, 8, seed=23, base=(cx, cy + 2), tall=talls[i], wide=wides[i], cup=True) * heats[i]
        # A ponta dobra para a frente: cada linha escorrega conforme a altura.
        rows = value.shape[0]
        foot = int((cy + 2) * S)
        for row in range(min(foot, rows)):
            lift = (foot - row) / (98.0 * S)
            value[row] = np.roll(value[row], int(round(20.0 * S * lift ** 1.8)))
        x, y = grid(w, h, cx, cy)
        if i <= 2:
            # Clarão baixo e largo no pé: a terra abrindo.
            low = np.exp(-((x / (20.0 + 5 * i)) ** 2 + (y / 2.6) ** 2)) * (1.0 - 0.3 * i)
            value = np.maximum(value, low)
        if i == 0:
            value = np.maximum(value, burst(w, h, cx, cy - 3, 1, 7, rays=6, seed=12) * 0.9)
        if i >= 6:
            value = np.maximum(value, smoke(w, h, cx + 12, cy - 44, i - 6, 4, count=4, spread=9, gray=0.2))
        frames.append(finish(value, glow=0.45, soft=0.6, halo_px=4))
    save("smooth_grave_fang", frames, (cx, cy), [40, 45, 55, 65, 70, 75, 80, 85, 90, 95])


def tether():
    """A · Contrafogo: a corrente de brasa que liga a lâmina ao gancho. Um
    quadro só, que EMENDA na horizontal (o jogo repete a folha ao longo da
    corrente e a faz correr): dois fios trançados, nós quentes onde cruzam
    e línguas de fogo curtas em cima, deitadas para trás."""
    w, h, cy = 96, 22, 13
    # Desenha três azulejos lado a lado e fica com o do meio: a borda emenda.
    x, y = grid(w * 3, h, w, cy)
    turns = 4                                   # tranças por azulejo
    k = 2 * np.pi * turns / w
    value = np.zeros_like(x)
    for sign in (1.0, -1.0):
        d = (y - sign * 2.1 * np.sin(k * x)) / 1.35
        value = np.maximum(value, np.exp(-d * d) * (0.72 + 0.2 * sign * np.cos(k * x)))
    # Nós: onde os fios cruzam (sin = 0) fica um ponto mais quente.
    knot = np.exp(-(np.sin(k * x) / 0.35) ** 2) * np.exp(-(y / 1.6) ** 2)
    value = np.maximum(value, knot * 1.1)
    # Línguas de fogo: só em cima, altura que varia em ondas que emendam.
    tall = 3.5 + 8.0 * np.clip(0.5 + 0.3 * np.sin(2 * np.pi * 3 * x / w + 1.0) + 0.25 * np.sin(2 * np.pi * 7 * x / w + 2.3)
                               + 0.15 * np.sin(2 * np.pi * 11 * x / w), 0, 1) ** 1.5
    up = -y
    lean = x + up * 0.9                         # deitada para trás
    lick = np.clip(0.5 + 0.5 * np.sin(2 * np.pi * 9 * lean / w), 0, 1) ** 0.8
    flame = np.clip(1 - up / (tall * (0.35 + 0.65 * lick)), 0, 1) ** 1.1 * (up > 0) * 0.9
    value = np.maximum(value, flame)
    image = finish(value, glow=0.4, soft=0.5, halo_px=3)
    tile = image.crop((w * S, 0, w * 2 * S, h * S))
    os.makedirs(OUT, exist_ok=True)
    tile.save(os.path.join(OUT, "smooth_tether.png"))
    with open(os.path.join(OUT, "smooth_tether.json"), "w") as handle:
        json.dump({"frame": [w * S, h * S], "anchor": [0, cy * S], "scale": 1.0 / S, "durations": [100]}, handle)
    print("smooth_tether", tile.size)


def super_spark():
    """Clarão da parada da suprema (o "super flash" dos jogos de luta): um
    risco deitado e fino que abre de uma vez, uma cruz mais curta em pé, o
    miolo branco e um anel que FECHA sobre a lâmina (a força vindo). Abre em
    2 quadros, segura e fecha: 9 quadros, ~0,4 s."""
    w, h, cx, cy = 232, 124, 116, 62
    count = 9
    frames = []
    for index in range(count):
        t = index / (count - 1)
        x, y = grid(w, h, cx, cy)
        r = np.hypot(x, y)
        grow = smoothstep(0.0, 0.2, t + 0.04)
        fall = 1 - smoothstep(0.55, 1.0, t)
        power = grow * fall
        # Pontas afinam até sumir (nada de barra reta de ponta a ponta).
        long = max(104.0 * grow * (0.3 + 0.7 * fall), 1.0)
        taper = np.clip(1 - np.abs(x) / long, 0, 1) ** 1.6
        lying = np.exp(-(y / (0.5 + 2.6 * power * taper)) ** 2) * taper * power * 1.35
        tall = max(40.0 * grow * (0.3 + 0.7 * fall), 1.0)
        taper = np.clip(1 - np.abs(y) / tall, 0, 1) ** 1.6
        standing = np.exp(-(x / (0.5 + 1.8 * power * taper)) ** 2) * taper * power * 1.1
        # Miolo pequeno: o clarão fica NA lâmina e não tapa o corpo de quem solta.
        core = np.exp(-(r / (2.0 + 3.6 * power)) ** 2) * (0.35 + 1.25 * power)
        radius = 50.0 * (1 - smoothstep(0.0, 0.62, t)) + 3.0
        ring = np.exp(-((r - radius) / (1.1 + 1.6 * (1 - t))) ** 2) * 0.75 * (1 - smoothstep(0.45, 0.7, t))
        value = np.maximum.reduce([lying, standing, core, ring])
        frames.append(finish(value, glow=0.28, soft=0.5, halo_px=2.5))
    save("smooth_super_spark", frames, (cx, cy), [30, 30, 40, 55, 60, 60, 50, 45, 40], bottom=True)


#: Folhas que saem pelo nome (python gen_smooth_fx.py tether ash_fang ...),
#: sem refazer as outras.
BY_NAME = {"ash_fang": ash_fang, "ash_puff": ash_puff, "grave_fang": grave_fang,
           "tether": tether, "super_spark": super_spark}


if __name__ == "__main__":
    import sys
    if len(sys.argv) > 1:
        for wanted in sys.argv[1:]:
            BY_NAME[wanted]()
    else:
        main()
        for build in BY_NAME.values():
            build()
