"""Os condenados do Cadafalso: a forca sem gaiola e a Carcaça pendurada.

    python tools/art/make_hanged.py
    python tools/art/gen_props.py
    python tools/art/pack_frames.py enemies/husk

- ``props_pixellab/gibbet_bare.png``: a forca ``gibbet`` sem a corrente e a
  gaiola (tudo o que pende do braço), para pendurar um morto de verdade.
- ``art_src/enemies/husk/hang``: a Carcaça enforcada, a partir do quadro mole
  do tranco (cabeça caída para trás, braços soltos), erguida do chão e
  balançando devagar em volta do pescoço. A corda é do jogo ([HangRope]).
"""
from __future__ import annotations

import json

import numpy as np
from PIL import Image

from common import ROOT

PROPS = ROOT / "tools" / "art" / "props_pixellab"
HUSK = ROOT / "art_src" / "enemies" / "husk"
#: Quanto (px) o corpo fica acima do chão e o ponto do pescoço (na tela de 84).
LIFT = 8
NECK = (42, 21)
SWAY = [0.0, 1.5, 2.5, 1.5, 0.0, -1.5, -2.5, -1.5]


def gibbet() -> None:
    pixels = np.array(Image.open(PROPS / "gibbet.png").convert("RGBA"))
    pixels[24:, 56:] = 0   # corrente e gaiola: tudo abaixo do braço, à direita da escora
    Image.fromarray(pixels).save(PROPS / "gibbet_bare.png")


def husk() -> None:
    limp = Image.open(HUSK / "stagger" / "00.png").convert("RGBA")
    folder = HUSK / "hang"
    folder.mkdir(exist_ok=True)
    for index, angle in enumerate(SWAY):
        frame = limp.rotate(angle, resample=Image.NEAREST, center=NECK)
        lifted = Image.new("RGBA", limp.size, (0, 0, 0, 0))
        lifted.alpha_composite(frame, (0, -LIFT))
        lifted.save(folder / f"{index:02d}.png")
    meta_path = HUSK / "meta.json"
    meta = json.loads(meta_path.read_text())
    meta["animations"]["hang"] = {"fps": 5, "loop": True}
    meta_path.write_text(json.dumps(meta, indent=2) + "\n")


if __name__ == "__main__":
    gibbet()
    husk()
    print("forca sem gaiola e Carcaça pendurada")
