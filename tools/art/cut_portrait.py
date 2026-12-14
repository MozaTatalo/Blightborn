"""Recorta a cabeça de uma arte de corpo inteiro e grava o retrato do jogo.

O fundo de papel claro ligado à borda do recorte vira transparente.

Uso: python tools/art/cut_portrait.py <arte.png> <id> <x0> <y0> <lado>
  ex.: python tools/art/cut_portrait.py art_src/portraits/aurelio_corpo.png aurelio 373 58 170

Precisa de numpy, Pillow e scipy.
"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image
from scipy import ndimage

from defringe_portraits import defringe

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "assets/portraits"
SIZE = 192
# Acima disto (0..255, no canal mais escuro) o pixel conta como papel.
PAPER = 228


def cut(source: Path, name: str, x0: int, y0: int, side: int) -> None:
    crop = np.array(Image.open(source).convert("RGB").crop((x0, y0, x0 + side, y0 + side))).astype(np.float32)
    labels, _ = ndimage.label(crop.min(axis=2) > PAPER)
    edge = (set(labels[0]) | set(labels[-1]) | set(labels[:, 0]) | set(labels[:, -1])) - {0}
    solid = ~np.isin(labels, list(edge))
    alpha = np.clip((ndimage.gaussian_filter(solid.astype(np.float32), 0.8) - 0.3) / 0.5, 0, 1)
    image = Image.fromarray(np.dstack([crop, alpha * 255]).astype(np.uint8))
    small = np.array(image.resize((SIZE, SIZE), Image.LANCZOS))
    # Sem a auréola clara de papel na beirada (ver defringe_portraits.py).
    Image.fromarray(defringe(small)).save(OUT / f"{name}.png")


if __name__ == "__main__":
    cut(Path(sys.argv[1]), sys.argv[2], *(int(v) for v in sys.argv[3:6]))
