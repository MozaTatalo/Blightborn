"""Corpos do chão a partir da animação de morte de um personagem do PixelLab.

Pega o último quadro de ``death_fwd`` (caído de bruços, corpo ``a``) e de
``death_back`` (de costas, corpo ``b``) do ZIP extraído do personagem,
escurece como os outros mortos do cenário e grava
``props_pixellab/corpse_<quem>_<a|b>.png``.

    python tools/art/corpse_from_death.py <pasta_do_zip> <quem>

Depois: ``python tools/art/corpse_wounds.py`` (sangue e flechas) e
``python tools/art/gen_props.py`` (atlas).
"""

from __future__ import annotations

import sys
from pathlib import Path

import numpy as np
from PIL import Image

PIXELLAB = Path(__file__).parent / "props_pixellab"
#: Morto fica mais escuro e apagado que o vivo (média dos corpos aprovados).
DARKEN = 0.68
DESATURATE = 0.8
SIDES = {"a": "death_fwd", "b": "death_back"}


def corpse(frame: Image.Image) -> Image.Image:
    pixels = np.asarray(frame.convert("RGBA")).astype(np.float32)
    rgb = pixels[..., :3]
    gray = rgb.mean(axis=2, keepdims=True)
    rgb = (gray + (rgb - gray) * DESATURATE) * DARKEN
    pixels[..., :3] = np.clip(rgb, 0, 255)
    pixels[..., 3] = np.where(pixels[..., 3] > 127, 255, 0)
    return Image.fromarray(pixels.astype(np.uint8))


def main(folder: Path, who: str) -> None:
    for side, animation in SIDES.items():
        frames = sorted(folder.glob(f"**/animations/{animation}/east/*.png"))
        if not frames:
            sys.exit(f"sem {animation} em {folder}")
        out = PIXELLAB / f"corpse_{who}_{side}.png"
        corpse(Image.open(frames[-1])).save(out)
        print(out)


if __name__ == "__main__":
    main(Path(sys.argv[1]), sys.argv[2])
