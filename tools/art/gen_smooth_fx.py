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


def finish(intensity, glow=0.35, soft=1.0):
    """Amacia, junta um halo largo e devolve a imagem RGBA em cinza."""
    core = blur(intensity, soft * S * 0.5)
    halo = blur(intensity, 6 * S) * glow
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


def save(name, frames, anchor, durations):
    os.makedirs(OUT, exist_ok=True)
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


if __name__ == "__main__":
    main()
