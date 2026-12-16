"""Aurélio enforcado (fase 2 do Carrasco): "hanged" e "hanged_cut".

    python tools/art/import_hanged_hero.py
    python tools/art/pack_frames.py heroes/wanderer

Quadros brutos em tools/art/pixellab_raw/hanged_hero/<animação>/NN.png
(personagem PixelLab "Aurélio" fc78d8eb, pixminimax, tela 144x160):
- hanged: pendurado pelo pescoço, esperneando (start = quadro do "hurt");
- hanged_cut: ainda pendurado, ergue a espada e corta a corda acima da
  cabeça (start = hanged/03).

O PixelLab desenha a corda até o alto da tela. Fica só um toco acima do nó
(ROPE_KEEP px): o resto da corda é do jogo ([NooseRope]), do punho do
Carrasco até ali. Cada quadro é alinhado pelo nó: corda na coluna do pivô e
o nó sempre na mesma linha, então o corpo balança embaixo de um ponto fixo.
Na folha do herói (180x140, pivô 90,98) o nó fica NECK px acima do pivô:
é o [constant HangedState.NECK_HEIGHT] do jogo.
"""
from __future__ import annotations

import json
import shutil
from collections import deque

import numpy as np
from PIL import Image

from common import ROOT

RAW = ROOT / "tools" / "art" / "pixellab_raw" / "hanged_hero"
TARGET = ROOT / "art_src" / "heroes" / "wanderer"
CANVAS = (180, 140)
PIVOT = (90, 98)
#: Nó (laçada) acima dos pés, na folha; e quanto de corda fica acima dele.
NECK = 63
ROPE_KEEP = 6

#: animação -> (quadros brutos, meta)
ANIMATIONS = {
    "hanged": (list(range(8)), {"fps": 8, "loop": True}),
    # O bruto 05 é só o rastro branco do golpe (a espada some nele): fora.
    "hanged_cut": ([1, 2, 3, 4, 6, 7], {"fps": 20, "loop": False}),
}


def largest_piece(pixels: np.ndarray) -> np.ndarray:
    """Só o maior pedaço do desenho (o rastro branco do golpe sai)."""
    solid = pixels[..., 3] > 40
    seen = np.zeros(solid.shape, dtype=bool)
    best: list[tuple[int, int]] = []
    h, w = solid.shape
    for sy in range(h):
        for sx in range(w):
            if not solid[sy, sx] or seen[sy, sx]:
                continue
            piece = []
            queue = deque([(sy, sx)])
            seen[sy, sx] = True
            while queue:
                y, x = queue.popleft()
                piece.append((y, x))
                for ny, nx in ((y + 1, x), (y - 1, x), (y, x + 1), (y, x - 1)):
                    if 0 <= ny < h and 0 <= nx < w and solid[ny, nx] and not seen[ny, nx]:
                        seen[ny, nx] = True
                        queue.append((ny, nx))
            if len(piece) > len(best):
                best = piece
    keep = np.zeros(solid.shape, dtype=bool)
    for y, x in best:
        keep[y, x] = True
    out = pixels.copy()
    out[~keep] = 0
    return out


#: Linha do nó nos brutos: o PixelLab manteve a corda presa no alto da tela
#: (linha 24) e o nó na linha 49 em todos os quadros; só a coluna varia.
KNOT_ROW = 49


def knot(pixels: np.ndarray) -> tuple[int, int]:
    """(x da corda, linha do nó). A coluna é a mediana do trecho marrom fino
    logo acima do nó (a espada erguida, cinza, não conta)."""
    xs = []
    for y in range(KNOT_ROW - 14, KNOT_ROW - 2):
        cols = np.flatnonzero(pixels[y, :, 3] > 40)
        if cols.size == 0:
            continue
        for run in np.split(cols, np.flatnonzero(np.diff(cols) > 1) + 1):
            if run.size <= 6 and _brown(pixels[y, run]).any():
                xs.append(float(run.min()) + 1.5)
    if not xs:
        raise ValueError("corda não encontrada")
    return int(round(float(np.median(xs)))), KNOT_ROW


def frame(source: str, index: int) -> np.ndarray:
    pixels = np.array(Image.open(RAW / source / f"{index:02d}.png").convert("RGBA"))
    pixels = largest_piece(pixels)
    rope_x, knot_y = knot(pixels)
    # Corda acima do toco: só os pixels da corda (a espada pode cruzar ali).
    for y in range(0, knot_y - ROPE_KEEP):
        lo, hi = max(rope_x - 3, 0), rope_x + 4
        pixels[y, lo:hi] = np.where(_is_rope(pixels[y, lo:hi])[..., None], 0, pixels[y, lo:hi])
    out = np.zeros((CANVAS[1], CANVAS[0], 4), dtype=np.uint8)
    dx = PIVOT[0] - rope_x
    dy = (PIVOT[1] - NECK) - knot_y
    h, w = pixels.shape[:2]
    for y in range(h):
        ty = y + dy
        if not 0 <= ty < CANVAS[1]:
            continue
        for x in range(w):
            tx = x + dx
            if 0 <= tx < CANVAS[0] and pixels[y, x, 3] > 0:
                out[ty, tx] = pixels[y, x]
    return out


def _brown(row: np.ndarray) -> np.ndarray:
    r, g, b = (row[..., i].astype(int) for i in range(3))
    return (r > g) & (g >= b) & (r - b > 12)


def _is_rope(row: np.ndarray) -> np.ndarray:
    """Cores da corda (marrons) e o contorno quase preto; a espada é cinza."""
    r, g, b = (row[..., i].astype(int) for i in range(3))
    brown = (r > g) & (g >= b) & (r - b > 12)
    outline = (r + g + b) < 30
    return (row[..., 3] > 0) & (brown | outline)


def main() -> None:
    meta_path = TARGET / "meta.json"
    meta = json.loads(meta_path.read_text())
    for name, (frames, info) in ANIMATIONS.items():
        folder = TARGET / name
        if folder.exists():
            shutil.rmtree(folder)
        folder.mkdir(parents=True)
        for out_index, raw_index in enumerate(frames):
            Image.fromarray(frame(name, raw_index)).save(folder / f"{out_index:02d}.png")
        meta["animations"][name] = info
    meta_path.write_text(json.dumps(meta, indent=2) + "\n")
    print("Aurélio enforcado:", ", ".join(ANIMATIONS))


if __name__ == "__main__":
    main()
