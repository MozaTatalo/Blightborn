"""Põe as animações de derrubado e de levantar do Aurélio em art_src.

    python tools/art/import_knockdown.py [pasta com knockdown/NN.png e getup/NN.png]
    python tools/art/pack_frames.py heroes/wanderer

Sem pasta, usa os quadros brutos guardados em tools/art/pixellab_raw/knockdown.
O PixelLab desenha o golpe que derruba (um clarão e um risco vermelho) nos
primeiros quadros: os dois primeiros são descartados e do terceiro sai o
risco. Os quadros seguem a regra dos golpes direcionais (personagem centrado,
pés na linha 83 de uma tela de 112 de altura) e vão para a tela do herói
(180x140, pés na linha 97).
"""
from __future__ import annotations

import json
import shutil
import sys
from pathlib import Path

import numpy as np
from PIL import Image
from common import ROOT
from import_emotes import drop_specks

TARGET = ROOT / "art_src" / "heroes" / "wanderer"
RAW = ROOT / "tools" / "art" / "pixellab_raw" / "knockdown"
CANVAS = (180, 140)
SOURCE_HEIGHT = 112
FEET_SOURCE = 83
FEET_TARGET = 97
#: animação do jogo -> (pasta de origem, quadros usados, dados do meta.json)
ANIMATIONS = {
    # Voando de costas: para no último quadro até bater no chão.
    "knockdown_air": ("knockdown", [2, 3, 4], {"fps": 12, "loop": False}),
    # Bate no chão e fica caído (para no último quadro).
    "knockdown": ("knockdown", [5, 6, 7], {"fps": 12, "loop": False}),
    # O jogo estica estes quadros pelo tempo de levantar (Hero.getup_time).
    "getup": ("getup", range(8), {}),
}


def clean(frame: Image.Image) -> Image.Image:
    """Tira o risco vermelho do golpe e os respingos soltos em volta do corpo."""
    pixels = np.array(frame.convert("RGBA")).astype(int)
    red, green, blue = pixels[..., 0], pixels[..., 1], pixels[..., 2]
    beam = (red > 200) & (green < 90) & (blue < 90)
    pixels[beam] = 0
    pixels = drop_specks(pixels)
    return Image.fromarray(pixels.astype(np.uint8))


def place(frame: Image.Image) -> Image.Image:
    pixels = np.array(clean(frame))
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
