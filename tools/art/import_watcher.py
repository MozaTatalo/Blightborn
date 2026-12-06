"""Monta as animações do Vigia a partir dos quadros do PixelLab.

    python tools/art/import_watcher.py
    python tools/art/pack_frames.py enemies/watcher

Quadros brutos em tools/art/pixellab_raw/watcher/<animação do PixelLab>/NN.png
(personagem PixelLab 98cae30a-2f75-481e-b4dd-ae117cc01a75, 64 px, vista
lateral, só "east"; tela 84x84, pés na linha 70).

O que se faz em cada quadro:
- só fica o maior pedaço do desenho: o PixelLab desenha a lasca voando no
  tiro e às vezes uns pixels soltos; no jogo a lasca é o [BoneShard];
- no chão os quadros ficam como vieram (pés na linha 70);
- no ar (pulo, queda, tombo) a base do desenho é realinhada para uma linha
  fixa, porque no jogo quem sobe e cai é o próprio inimigo.
"""
from __future__ import annotations

import json
import shutil
from collections import deque

import numpy as np
from PIL import Image

from common import ROOT

TARGET = ROOT / "art_src" / "enemies" / "watcher"
RAW = ROOT / "tools" / "art" / "pixellab_raw" / "watcher"
CANVAS = (84, 84)
#: Linha logo abaixo dos pés (o pivô y).
FEET = 71

#: animação do jogo -> (pasta de origem, quadros, base no ar ou None, meta).
ANIMATIONS = {
    "idle": ("idle", range(8), None, {"fps": 7}),
    "chase": ("walking", range(8), None, {"fps": 9}),
    # Tiro: puxa o braço de osso para trás (aviso), arremessa, volta.
    "spit_windup": ("shoot", [1, 2, 3], None, {"fps": 5, "loop": False}),
    "spit_mid": ("shoot", [4, 5, 6], None, {"fps": 12, "loop": False}),
    # Estocada: recua o osso, estoca, recupera.
    "windup": ("stab", [0, 1, 2], None, {"fps": 6, "loop": False}),
    "strike": ("stab", [3, 4], None, {"fps": 20, "loop": False}),
    "recover": ("stab", [5, 6, 7], None, {"fps": 8, "loop": False}),
    # Salto para trás depois da estocada (o corpo sobe pela física; aqui
    # os pés ficam na linha de base).
    "leap": ("leap_back", [1, 2, 3, 4, 5, 6, 7], FEET, {"fps": 12, "loop": False}),
    "stagger": ("hurt", [1, 2, 3], None, {"fps": 8, "loop": False}),
    "dead": ("death", range(8), None, {"fps": 10, "loop": False}),
    # Surgir: a morte ao contrário (como a Carcaça).
    "spawn": ("death", range(7, -1, -1), None, {"fps": 10, "loop": False}),
    "jump": ("jump", [2, 3, 4], FEET - 2, {"fps": 10, "loop": False}),
    "fall": ("jump", [4, 5], FEET, {"fps": 8, "loop": True}),
    "knockdown_air": ("knockdown", [0, 1], FEET - 6, {"fps": 10, "loop": False}),
    "knockdown": ("knockdown", [2, 3], None, {"fps": 8, "loop": False}),
    "getup": ("knockdown", [4, 5, 6, 7], None, {"fps": 8, "loop": False}),
}


def largest_piece(pixels: np.ndarray) -> np.ndarray:
    """Apaga tudo que não está ligado ao maior pedaço opaco (vizinhança de 8)."""
    solid = pixels[..., 3] > 0
    seen = np.zeros_like(solid)
    best: list[tuple[int, int]] = []
    height, width = solid.shape
    for y, x in zip(*np.nonzero(solid)):
        if seen[y, x]:
            continue
        piece = []
        queue = deque([(y, x)])
        seen[y, x] = True
        while queue:
            cy, cx = queue.popleft()
            piece.append((cy, cx))
            for dy in (-1, 0, 1):
                for dx in (-1, 0, 1):
                    ny, nx = cy + dy, cx + dx
                    if 0 <= ny < height and 0 <= nx < width and solid[ny, nx] and not seen[ny, nx]:
                        seen[ny, nx] = True
                        queue.append((ny, nx))
        if len(piece) > len(best):
            best = piece
    keep = np.zeros_like(solid)
    for y, x in best:
        keep[y, x] = True
    out = pixels.copy()
    out[~keep] = 0
    return out


#: (animação do PixelLab, quadro) -> coluna a partir da qual se apaga: a
#: lasca que o PixelLab desenha saindo da mão, ainda grudada no desenho.
CUT_FROM = {("shoot", 4): 69}


def place(frame: Image.Image, base: int | None, cut: int | None = None) -> Image.Image:
    pixels = np.array(frame.convert("RGBA"))
    if cut is not None:
        pixels[:, cut:] = 0
    pixels = largest_piece(pixels)
    canvas = Image.new("RGBA", CANVAS, (0, 0, 0, 0))
    shift = 0
    if base is not None:
        rows = np.flatnonzero(pixels[..., 3].any(axis=1))
        shift = base - (int(rows[-1]) + 1)
    canvas.paste(Image.fromarray(pixels), ((CANVAS[0] - frame.width) // 2, shift))
    return canvas


def main() -> None:
    shutil.rmtree(TARGET, ignore_errors=True)
    TARGET.mkdir(parents=True)
    meta = {"pivot": [42, FEET], "animations": {}}
    for name, (source, frames, base, info) in ANIMATIONS.items():
        folder = TARGET / name
        folder.mkdir(parents=True)
        for index, frame in enumerate(frames):
            place(Image.open(RAW / source / f"{frame:02d}.png"), base, CUT_FROM.get((source, frame))).save(folder / f"{index:02d}.png")
        meta["animations"][name] = info
    (TARGET / "meta.json").write_text(json.dumps(meta, indent=2) + "\n")


if __name__ == "__main__":
    main()
