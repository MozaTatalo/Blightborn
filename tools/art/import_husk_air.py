"""Põe na Carcaça as animações de ar e de tombo, a partir dos quadros do PixelLab.

    python tools/art/import_husk_air.py
    python tools/art/pack_frames.py enemies/husk

Os quadros brutos ficam em tools/art/pixellab_raw/husk_air (jump, fall,
knockdown). O PixelLab desenha o corpo subindo e caindo dentro da tela; no
jogo quem sobe e cai é o próprio inimigo, então cada quadro é realinhado
para uma linha de base fixa. As marcas vermelhas de golpe que vêm no
desenho são apagadas.
"""
from __future__ import annotations

import json
import shutil

import numpy as np
from PIL import Image

from common import ROOT

TARGET = ROOT / "art_src" / "enemies" / "husk"
RAW = ROOT / "tools" / "art" / "pixellab_raw" / "husk_air"
CANVAS = (84, 84)
#: Linha logo abaixo dos pés na tela da Carcaça (o pivô y).
FEET = 72
#: animação do jogo -> (pasta de origem, quadros, linha onde fica a base do
#: desenho, dados do meta.json). No ar a base fica um pouco acima dos pés.
ANIMATIONS = {
    # Subida: as pernas já encolhidas, sem o agachamento do começo.
    "jump": ("jump", [3, 4, 5, 6, 7], FEET - 2, {"fps": 10, "loop": False}),
    # Queda: pernas esticadas, mortalha para cima; quase parado, em laço.
    "fall": ("fall", [1, 2, 3, 4], FEET, {"fps": 8, "loop": True}),
    # Tombo: voando de costas, o baque e o corpo no chão, e o levantar.
    "knockdown_air": ("knockdown", [2, 3, 4, 5], FEET - 6, {"fps": 10, "loop": False}),
    "knockdown": ("knockdown", [6, 7, 8], FEET, {"fps": 8, "loop": False}),
    "getup": ("knockdown", [9, 10, 11], FEET, {"fps": 8, "loop": False}),
}


def place(frame: Image.Image, base: int) -> Image.Image:
    pixels = np.array(frame.convert("RGBA"))
    red = (pixels[..., 0] > 190) & (pixels[..., 1] < 70) & (pixels[..., 2] < 70)
    pixels[red] = 0
    rows = np.flatnonzero(pixels[..., 3].any(axis=1))
    canvas = Image.new("RGBA", CANVAS, (0, 0, 0, 0))
    canvas.paste(Image.fromarray(pixels), ((CANVAS[0] - frame.width) // 2, base - (int(rows[-1]) + 1)))
    return canvas


def main() -> None:
    meta_path = TARGET / "meta.json"
    meta = json.loads(meta_path.read_text())
    for name, (source, frames, base, info) in ANIMATIONS.items():
        folder = TARGET / name
        shutil.rmtree(folder, ignore_errors=True)
        folder.mkdir(parents=True)
        for index, frame in enumerate(frames):
            place(Image.open(RAW / source / f"{frame:02d}.png"), base).save(folder / f"{index:02d}.png")
        meta["animations"][name] = info
        print(f"{name}: {len(frames)} quadros")
    meta_path.write_text(json.dumps(meta, indent=2) + "\n")


if __name__ == "__main__":
    main()
