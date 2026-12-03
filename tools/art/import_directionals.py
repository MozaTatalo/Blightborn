"""Põe os golpes direcionais do Aurélio em art_src, a partir dos quadros do PixelLab.

    python tools/art/import_directionals.py [pasta com attack_*/NN.png]
    python tools/art/pack_frames.py heroes/wanderer

Sem pasta, usa os quadros brutos guardados em tools/art/pixellab_raw/directionals.
As telas chegam com tamanhos diferentes (o PixelLab alarga a tela para caber
o golpe), sempre com o personagem centrado e os pés na linha 83 de uma tela
de 112 de altura. Aqui cada quadro vai para a tela do herói (180x140, pés
na linha 97) e o que passa do chão (ponta da espada, lâmina cravada, lascas)
é cortado.
"""
from __future__ import annotations

import json
import shutil
import sys
from pathlib import Path

import numpy as np
from PIL import Image

from common import ROOT

TARGET = ROOT / "art_src" / "heroes" / "wanderer"
RAW = ROOT / "tools" / "art" / "pixellab_raw" / "directionals"
CANVAS = (180, 140)
SOURCE_HEIGHT = 112
FEET_SOURCE = 83
FEET_TARGET = 97
#: animação do jogo -> (pasta de origem, quadros usados, dados do meta.json)
ANIMATIONS = {
    "attack_side": ("attack_side", range(8), {"phases": [3, 1, 4]}),
    "attack_up": ("attack_up", range(8), {"phases": [3, 2, 3]}),
    "attack_down": ("attack_down", range(8), {"phases": [3, 1, 4]}),
    # Mergulho do fecho para baixo: a espada erguida de ponta para o chão, até pousar.
    "attack_down_air": ("attack_down", [1, 2, 2, 2], {}),
}


def place(frame: Image.Image) -> Image.Image:
    pixels = np.array(frame.convert("RGBA"))
    feet = FEET_SOURCE + (frame.height - SOURCE_HEIGHT) // 2
    pixels[feet + 1:] = 0
    canvas = Image.new("RGBA", CANVAS, (0, 0, 0, 0))
    canvas.paste(Image.fromarray(pixels), ((CANVAS[0] - frame.width) // 2, FEET_TARGET - feet))
    return canvas


def main(source: Path) -> None:
    meta_path = TARGET / "meta.json"
    meta = json.loads(meta_path.read_text())
    for name, (folder_name, frames, info) in ANIMATIONS.items():
        folder = TARGET / name
        shutil.rmtree(folder, ignore_errors=True)
        folder.mkdir(parents=True)
        for index, frame in enumerate(frames):
            place(Image.open(source / folder_name / f"{frame:02d}.png")).save(folder / f"{index:02d}.png")
        meta["animations"][name] = info
        print(f"{name}: {len(list(frames))} quadros")
    meta_path.write_text(json.dumps(meta, indent=2) + "\n")


if __name__ == "__main__":
    main(Path(sys.argv[1]) if len(sys.argv) > 1 else RAW)
