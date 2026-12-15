"""Monta a entrada do Coveiro a partir dos quadros do PixelLab.

    python tools/art/import_gravedigger_entrance.py
    python tools/art/pack_frames.py enemies/gravedigger

Quadros brutos em tools/art/pixellab_raw/gravedigger_entrance/<pasta>/NN.png
(personagem PixelLab "Coveiro (chefe)" 8a32bdce-2683-4146-930e-23b534728178,
168 px, vista lateral, só "east"):

- ``hold_pose.png``: a pose de partida (edit-images-v2 sobre
  ``hold_rough.png``, o retrato com uma Carcaça do jogo colada na frente):
  pá no ombro, a Carcaça erguida pelo pescoço na mão da frente. Tela 256,
  retrato a (28, 28) como na tela do jogo.
- ``haul``: anda com a Carcaça pendurada na mão (início e fim = a pose).
  Vira a ``drag``, em laço.
- ``throw``: da pose, leva a Carcaça atrás da cabeça e a arremessa; termina
  no parado. Vira a ``entrance``. No quadro 8 a Carcaça já voa solta: é
  apagada do desenho, porque dali em diante é a Carcaça de verdade do jogo.
- ``pull``: do parado, põe a pá no ombro, agacha, enfia a mão na terra e
  arranca a Carcaça pelo pescoço; termina na pose de partida. Com o começo
  do ``throw`` vira o golpe Desenterrar (``exhume_*``).

Guardados e sem uso (primeira versão da entrada, enterrando de costas):
``dig`` (cavando em laço) e ``turn`` (de costas, vira e crava a pá).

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

#: animação do jogo -> ([(origem, quadros)...], tirar soltos, meta)
ANIMATIONS = {
    "drag": ([("haul", list(range(8)))], False, {"fps": 7, "loop": True}),
    "entrance": ([("throw", list(range(17)))], True, {"fps": 10, "loop": False}),
    # Golpe "Desenterrar": puxa a Carcaça da terra e leva atrás da cabeça
    # (antecipação), solta (golpe) e desce a pá (recuo).
    "exhume_windup": ([("pull", list(range(17))), ("throw", list(range(1, 8)))], False, {"fps": 10, "loop": False}),
    "exhume_strike": ([("throw", [8, 9, 10])], True, {"fps": 10, "loop": False}),
    "exhume_recover": ([("throw", list(range(11, 17)))], True, {"fps": 8, "loop": False}),
}
#: Animações da primeira versão, que saem da folha.
RETIRED = ("lurk",)
#: No quadro do arremesso o pé da Carcaça encosta nos dedos dele: tudo à
#: direita destas caixas (x0, y0) sai antes de separar o corpo do resto.
RELEASE_FRAME = 8
RELEASE_CUT = ((187, 0), (181, 67))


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


def main() -> None:
    meta_path = TARGET / "meta.json"
    meta = json.loads(meta_path.read_text())
    for name in RETIRED:
        shutil.rmtree(TARGET / name, ignore_errors=True)
        meta["animations"].pop(name, None)
    for name, (parts, drop_loose, info) in ANIMATIONS.items():
        folder = TARGET / name
        if folder.exists():
            shutil.rmtree(folder)
        folder.mkdir(parents=True)
        index = 0
        for source, frames in parts:
            for frame in frames:
                raw = Image.open(RAW / source / f"{frame:02d}.png").convert("RGBA")
                # Tela 256 do PixelLab com o retrato a (28, 28): a de 224 do
                # jogo é o canto de cima à esquerda.
                pixels = np.array(raw.crop((0, 0, 224, 224)))
                if source == "throw" and frame == RELEASE_FRAME:
                    for x0, y0 in RELEASE_CUT:
                        pixels[y0:, x0:] = 0
                if drop_loose:
                    pixels[~body_of(pixels[..., 3] > 40)] = 0
                Image.fromarray(pixels).save(folder / f"{index:02d}.png")
                index += 1
        meta["animations"][name] = info
    meta_path.write_text(json.dumps(meta, indent=2) + "\n")
    print(f"Coveiro: {', '.join(ANIMATIONS)} em {TARGET.relative_to(ROOT)}")


if __name__ == "__main__":
    main()
