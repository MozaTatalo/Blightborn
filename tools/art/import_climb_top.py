"""Põe a chegada ao topo da escada de mão do Aurélio em art_src.

    python tools/art/import_climb_top.py
    python tools/art/pack_frames.py heroes/wanderer

Brutos em tools/art/pixellab_raw/climb_top (PixelLab, Aurélio, pixminimax).
A primeira geração ("climb_top", seed 21) foi feita com start.png (o quadro
6 da subida, pés 60 px abaixo da beira) e end.png (o idle de pé na beira);
o PixelLab devolve a tela com 22 px a mais em cima e embaixo. Dela ficaram
os quadros 00, 01, 05 e 06. O meio (02-04, os braços apoiados na beira) foi
refeito ("climb_top_mid_s3_plank", 4 quadros) entre mid_start_plank.png e
mid_end_plank.png, que têm uma tábua desenhada para o PixelLab apoiar as
mãos; a tábua (linhas 94-99, cores exatas) foi apagada e a tela cortada de
volta a 128 de largura.

Cada quadro entra com o ponto mais baixo do desenho na linha dos pés, e o
jogo sobe o herói quadro a quadro pela mesma diferença (RISE, impresso
aqui e copiado em src/actors/heroes/states/climb_top_state.gd). Assim o
movimento fica igual ao desenhado sem a folha precisar ser mais alta.
"""
from __future__ import annotations

import json
import shutil

from PIL import Image

from common import ROOT

TARGET = ROOT / "art_src" / "heroes" / "wanderer"
RAW = ROOT / "tools" / "art" / "pixellab_raw" / "climb_top" / "climb_top"
CANVAS = (180, 140)
FEET_TARGET = 97
FPS = 12


def main() -> None:
    frames = [Image.open(path).convert("RGBA") for path in sorted(RAW.glob("*.png"))]
    bottoms = [frame.getbbox()[3] for frame in frames]
    top = bottoms[-1]
    folder = TARGET / "climb_top"
    shutil.rmtree(folder, ignore_errors=True)
    folder.mkdir(parents=True)
    for index, frame in enumerate(frames):
        canvas = Image.new("RGBA", CANVAS, (0, 0, 0, 0))
        canvas.paste(frame, ((CANVAS[0] - frame.width) // 2, FEET_TARGET - bottoms[index]), frame)
        canvas.save(folder / f"{index:02d}.png")
    # Descer pela beira (entrar na escada por cima) = a mesma, de trás pra frente.
    down = TARGET / "climb_top_down"
    shutil.rmtree(down, ignore_errors=True)
    down.mkdir(parents=True)
    count = len(frames)
    for index in range(count):
        shutil.copy(folder / f"{count - 1 - index:02d}.png", down / f"{index:02d}.png")
    meta_path = TARGET / "meta.json"
    meta = json.loads(meta_path.read_text())
    meta["animations"]["climb_top"] = {"fps": FPS, "loop": False}
    meta["animations"]["climb_top_down"] = {"fps": FPS, "loop": False}
    meta_path.write_text(json.dumps(meta, indent=2) + "\n")
    print(f"climb_top: {len(frames)} quadros; RISE = {[b - top for b in bottoms]}")


if __name__ == "__main__":
    main()
