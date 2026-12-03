"""Cuspe ácido da Carcaça em pixel art, quadro a quadro (assets/vfx).

- acid_spit.png: a gota voando, olhando para a direita (o jogo gira para
  onde ela vai). Cabeça gorda na frente, cauda que pinga atrás.
- acid_splash.png: o estouro no chão; a âncora é a base, ao centro.

    python tools/art/gen_acid.py
"""
from __future__ import annotations

import numpy as np

from common import ASSETS, RAMPS, hash2, save_png
from gen_fx import _outlined

RAMP = RAMPS["pustule"]
OUTLINE = (20, 26, 8)
SPIT_FRAMES, SPIT_W, SPIT_H = 4, 20, 12
SPLASH_FRAMES, SPLASH_W, SPLASH_H = 6, 36, 20


def spit_sheet() -> np.ndarray:
    sheet = np.zeros((SPIT_H, SPIT_W * SPIT_FRAMES, 4), dtype=np.uint8)
    ys, xs = np.mgrid[0:SPIT_H, 0:SPIT_W]
    for frame in range(SPIT_FRAMES):
        wobble = (0.0, 0.6, 0.0, -0.6)[frame]
        head_x, head_y = 13.5, 5.5 + wobble * 0.5
        # Cabeça: uma gota achatada, um pouco mais gorda num quadro, mais fina no outro.
        rx, ry = 4.2 + 0.4 * abs(wobble), 3.6 - 0.3 * abs(wobble)
        body = ((xs - head_x) / rx) ** 2 + ((ys - head_y) / ry) ** 2 <= 1.0
        # Cauda: afina para trás e ondula.
        tail = (xs < head_x) & (xs >= 4)
        thick = 2.6 * (xs - 3.0) / (head_x - 3.0)
        centre = head_y + wobble * (head_x - xs) / 5.0
        body |= tail & (np.abs(ys - centre) <= thick)
        # Pingo solto atrás, que anda de quadro em quadro.
        drip_x = 2.5 - (frame % 2)
        body |= (xs - drip_x) ** 2 + (ys - (head_y + 1.0 + wobble)) ** 2 <= 1.2
        # Luz em cima e na frente, sombra embaixo.
        tones = np.full(body.shape, 3)
        tones[ys <= head_y - 1.0] = 4
        tones[(ys <= head_y - 2.0) & (xs >= head_x - 1.0)] = 6
        tones[ys >= head_y + 2.0] = 2
        tones[xs < 8] -= 1
        cell = sheet[:, frame * SPIT_W:(frame + 1) * SPIT_W]
        _outlined(cell, body, tones, RAMP, OUTLINE)
    return sheet


def splash_sheet() -> np.ndarray:
    sheet = np.zeros((SPLASH_H, SPLASH_W * SPLASH_FRAMES, 4), dtype=np.uint8)
    ys, xs = np.mgrid[0:SPLASH_H, 0:SPLASH_W]
    centre = SPLASH_W / 2.0
    base = SPLASH_H - 2.0
    for frame in range(SPLASH_FRAMES):
        t = frame / (SPLASH_FRAMES - 1)
        body = np.zeros((SPLASH_H, SPLASH_W), dtype=bool)
        # Poça que abre e baixa.
        half = 4.0 + 11.0 * min(t * 1.6, 1.0)
        height = 3.0 * (1.0 - t) + 1.0
        body |= (np.abs(xs - centre) <= half) & (ys <= base) & (ys >= base - height * (1.0 - ((xs - centre) / half) ** 2))
        # Coroa: sete gotas que sobem em leque e caem.
        for drop in range(7):
            angle = np.pi * (0.12 + 0.76 * drop / 6.0)
            speed = 13.0 + 6.0 * hash2(drop, 7)
            x = centre + np.cos(angle) * speed * t * 1.1
            y = base - np.sin(angle) * speed * t * 1.5 + 16.0 * t * t
            size = 2.2 * (1.0 - t) + 0.6
            if y < base and t < 0.95:
                body |= (xs - x) ** 2 + (ys - y) ** 2 <= size ** 2
        tones = np.full(body.shape, 3)
        tones[ys < base - 6] = 4
        tones[ys < base - 10] = 5
        tones[ys >= base - 1] = 2
        if frame >= SPLASH_FRAMES - 2:
            tones -= 1
        cell = sheet[:, frame * SPLASH_W:(frame + 1) * SPLASH_W]
        _outlined(cell, body, tones, RAMP, OUTLINE)
    return sheet


if __name__ == "__main__":
    save_png(spit_sheet(), ASSETS / "vfx" / "acid_spit.png")
    save_png(splash_sheet(), ASSETS / "vfx" / "acid_splash.png")
