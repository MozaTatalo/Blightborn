"""Os condenados do Cadafalso: a forca sem gaiola e a Carcaça pendurada.

    python tools/art/make_hanged.py
    python tools/art/gen_props.py
    python tools/art/pack_frames.py enemies/husk

- ``props_pixellab/gibbet_bare.png``: a forca ``gibbet`` sem a corrente e a
  gaiola (tudo o que pende do braço), para pendurar um morto de verdade.
- ``art_src/enemies/husk/hang``: a Carcaça enforcada (pose do PixelLab, corpo
  todo mole), balançando devagar em volta do laço. O laço e um palmo de corda
  estão no desenho; dali até o braço da forca a corda é do jogo ([HangRope]).
- ``props_pixellab/hanged_man.png``: a mesma Carcaça pendendo do teto (Sala
  das Cordas), no lugar dos corpos de gente (Italo, 2026-12-16: "muito reais").
"""
from __future__ import annotations

import json

import numpy as np
from PIL import Image

from common import ROOT

PROPS = ROOT / "tools" / "art" / "props_pixellab"
HUSK = ROOT / "art_src" / "enemies" / "husk"
#: A Carcaça enforcada como saiu do PixelLab (edit-images-v2 edit_with_text
#: sobre draft.png = a Carcaça parada com uma corda desenhada até o pescoço):
#: corpo todo mole, cabeça caída, braços e pés pendendo, laço no pescoço.
RAW = ROOT / "tools" / "art" / "pixellab_raw" / "hanged" / "husk_hanged.png"
#: Na tela de 128 do bruto: colunas da corda, linha do laço e dos dedos dos pés.
ROPE_X = (68, 72)
NOOSE = (70, 52)
TOES = 109
#: Os dedos dos pés ficam a isto (px) do chão; pivô da Carcaça na tela de 84.
CLEAR = 6
PIVOT = (43, 72)
SWAY = [0.0, 1.5, 2.5, 1.5, 0.0, -1.5, -2.5, -1.5]
#: O enforcado do teto da Sala das Cordas mede isto da ponta da corda aos pés.
CEILING_DROP = 238


def hanged_raw() -> Image.Image:
    """O bruto sem a laçada: o PixelLab desenhou um anel marrom na frente do
    pescoço (Italo, 2026-12-16: "um círculo marrom... deixa só a corda, como
    se estivesse atrás do corpo"). Da linha do laço para baixo, todo pixel
    cor de corda vira o vizinho do corpo mais próximo; a corda acaba atrás."""
    pixels = np.array(Image.open(RAW).convert("RGBA"))
    colour = pixels[..., :3].astype(int)
    rope = (np.abs(colour - np.array([109, 77, 52])).max(axis=2) < 22) & (pixels[..., 3] > 127)
    rope[:NOOSE[1] - 2] = False
    rope[NOOSE[1] + 8:] = False
    rope[:, :NOOSE[0] - 12] = False
    rope[:, NOOSE[0] + 12:] = False
    body = (pixels[..., 3] > 127) & ~rope
    body[:NOOSE[1] - 2, ROPE_X[0]:ROPE_X[1]] = False   # a corda de cima não serve de vizinho
    ys, xs = np.nonzero(body)
    out = pixels.copy()
    for y, x in zip(*np.nonzero(rope)):
        near = np.argmin((ys - y) ** 2 * 3 + (xs - x) ** 2)   # prefere o vizinho de lado
        out[y, x] = pixels[ys[near], xs[near]]
    return Image.fromarray(out)


def gibbet() -> None:
    pixels = np.array(Image.open(PROPS / "gibbet.png").convert("RGBA"))
    pixels[24:, 56:] = 0   # corrente e gaiola: tudo abaixo do braço, à direita da escora
    Image.fromarray(pixels).save(PROPS / "gibbet_bare.png")


def husk() -> None:
    raw = hanged_raw()
    # Corda no meio do pivô, dedos dos pés CLEAR px acima do chão.
    left = (ROPE_X[0] + ROPE_X[1]) // 2 - PIVOT[0] - 1
    top = TOES - (PIVOT[1] - CLEAR)
    still = raw.crop((left, top, left + 84, top + 84))
    centre = (NOOSE[0] - left, NOOSE[1] - top)
    folder = HUSK / "hang"
    folder.mkdir(exist_ok=True)
    for index, angle in enumerate(SWAY):
        still.rotate(angle, resample=Image.NEAREST, center=centre).save(folder / f"{index:02d}.png")
    meta_path = HUSK / "meta.json"
    meta = json.loads(meta_path.read_text())
    meta["animations"]["hang"] = {"fps": 5, "loop": True}
    meta_path.write_text(json.dumps(meta, indent=2) + "\n")


def ceiling() -> None:
    """O enforcado que pende do teto (``hanged_man``): a mesma Carcaça, com a
    corda esticada para cima até dar CEILING_DROP de altura."""
    raw = np.array(hanged_raw())
    solid = raw[..., 3] > 127
    columns = np.flatnonzero(solid.any(axis=0))
    body = raw[:TOES + 1, columns[0]:columns[-1] + 1]
    extra = CEILING_DROP - body.shape[0]
    rope = np.repeat(body[:1], extra, axis=0)
    Image.fromarray(np.concatenate([rope, body], axis=0)).save(PROPS / "hanged_man.png")


if __name__ == "__main__":
    gibbet()
    husk()
    ceiling()
    print("forca sem gaiola e Carcaça pendurada")
