"""Monta a entrada do Coveiro a partir dos quadros do PixelLab.

    python tools/art/import_gravedigger_entrance.py
    python tools/art/pack_frames.py enemies/gravedigger

Quadros brutos em tools/art/pixellab_raw/gravedigger_entrance/<dig|turn>/NN.png
(personagem PixelLab "Coveiro (chefe)" 8a32bdce-2683-4146-930e-23b534728178,
168 px, vista lateral, só "east"; voltam em tela de 224x200):

- ``dig``: do parado, crava a pá, tira terra, joga para a frente e volta ao
  parado. Vira a espera ``lurk`` (em laço), ESPELHADA: ele trabalha de
  costas para quem chega.
- ``turn``: começa de costas (o parado espelhado), olha por cima do ombro,
  vira o corpo todo, ergue a pá e crava no chão; termina no parado. Vira a
  ``entrance``, usada como está: o giro está desenhado nos quadros.

A terra que o PixelLab pinta vem preta chapada: é recolorida com os marrons
de terra de cova do jogo (os mesmos da rampa ``earth`` dos efeitos).
"""
from __future__ import annotations

import json
import shutil

import numpy as np
from PIL import Image

from common import ROOT

TARGET = ROOT / "art_src" / "enemies" / "gravedigger"
RAW = ROOT / "tools" / "art" / "pixellab_raw" / "gravedigger_entrance"
BASE = ROOT / "tools" / "art" / "pixellab_base" / "gravedigger_east_168.png"
#: O retrato de 168 fica a (28, 28) na tela de 224 do jogo (pés na linha 182).
BASE_AT = (28, 28)
EARTH = [(0x1A, 0x12, 0x0C), (0x2E, 0x20, 0x16), (0x45, 0x30, 0x1F), (0x5E, 0x43, 0x2B)]

#: animação do jogo -> (origem, quadros, espelhar, meta)
ANIMATIONS = {
    "lurk": ("dig", list(range(13)), True, {"fps": 7, "loop": True}),
    "entrance": ("turn", [0, 2, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16], False, {"fps": 8, "loop": False}),
}


def offset_of(source: str) -> tuple[int, int]:
    """Onde a tela do PixelLab cai na tela de 224: o último quadro é o parado."""
    last = sorted((RAW / source).glob("*.png"))[-1]
    box = Image.open(last).convert("RGBA").getbbox()
    base = Image.open(BASE).convert("RGBA").getbbox()
    return base[0] + BASE_AT[0] - box[0], base[3] + BASE_AT[1] - box[3]


def _shifted(mask: np.ndarray):
    """As 9 cópias da máscara deslocadas de -1 a 1 px (vizinhança 3x3)."""
    padded = np.pad(mask, 1)
    height, width = mask.shape
    for dy in range(3):
        for dx in range(3):
            yield padded[dy:dy + height, dx:dx + width]


def erode(mask: np.ndarray) -> np.ndarray:
    out = np.ones_like(mask)
    for part in _shifted(mask):
        out &= part
    return out


def dilate(mask: np.ndarray) -> np.ndarray:
    out = np.zeros_like(mask)
    for part in _shifted(mask):
        out |= part
    return out


def body_of(solid: np.ndarray) -> np.ndarray:
    """O maior pedaço do desenho (o corpo); o resto é terra voando."""
    best = np.zeros_like(solid)
    left = solid.copy()
    while left.any():
        y, x = np.argwhere(left)[0]
        piece = np.zeros_like(solid)
        piece[y, x] = True
        while True:
            grown = dilate(piece) & solid
            if (grown == piece).all():
                break
            piece = grown
        left &= ~piece
        if piece.sum() > best.sum():
            best = piece
    return best


def earth(pixels: np.ndarray) -> np.ndarray:
    """Troca a terra preta chapada pelos marrons de terra de cova."""
    solid = pixels[..., 3] > 40
    black = solid & (pixels[..., :3].astype(int).sum(axis=2) < 45)
    # Mancha de verdade (não o contorno de 1 px): sobra depois de afinar.
    blob = erode(black)
    for _ in range(2):
        blob = dilate(blob) & black
    # Pedaços soltos do corpo são terra voando: inteiros.
    blob |= solid & ~body_of(solid)
    out = pixels.copy()
    edge = blob & ~erode(blob)
    for y, x in np.argwhere(blob):
        if edge[y, x]:
            tone = 0
        else:
            tone = 1 + ((x * 7 + y * 13) % 5 > 1) + ((x * 3 + y * 5) % 7 == 0)
        out[y, x, :3] = EARTH[tone]
        out[y, x, 3] = 255
    return out


def main() -> None:
    meta_path = TARGET / "meta.json"
    meta = json.loads(meta_path.read_text())
    for name, (source, frames, mirror, info) in ANIMATIONS.items():
        dx, dy = offset_of(source)
        folder = TARGET / name
        if folder.exists():
            shutil.rmtree(folder)
        folder.mkdir(parents=True)
        for index, frame in enumerate(frames):
            raw = Image.open(RAW / source / f"{frame:02d}.png").convert("RGBA")
            canvas = Image.new("RGBA", (224, 224))
            canvas.paste(raw, (dx, dy))
            pixels = earth(np.array(canvas))
            if mirror:
                # Em volta do pivô (x = 112), para os pés ficarem no lugar.
                pixels = pixels[:, ::-1].copy()
            Image.fromarray(pixels).save(folder / f"{index:02d}.png")
        meta["animations"][name] = info
    meta_path.write_text(json.dumps(meta, indent=2) + "\n")
    print(f"Coveiro: lurk e entrance em {TARGET.relative_to(ROOT)}")


if __name__ == "__main__":
    main()
