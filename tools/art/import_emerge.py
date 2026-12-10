"""Animação de nascer (sair do chão) da Carcaça e do Vigia, a partir do PixelLab.

    python tools/art/import_emerge.py
    python tools/art/pack_frames.py enemies/husk
    python tools/art/pack_frames.py enemies/watcher

Quadros brutos em tools/art/pixellab_raw/emerge/<bicho>/NN.png (84x92). Foram
gerados no modo pixminimax com quadro inicial = o parado afundado 40 px e
cortado na linha do chão (só cabeça e ombros de fora) e quadro final = o
parado, para a animação acabar exatamente na pose do jogo.

O que se faz aqui:
- a tela volta para 84x84 (o PixelLab devolve 4 linhas a mais em cima e embaixo);
- tudo que passa da linha dos pés é apagado: o que está abaixo do chão não
  aparece (a mão que afunda 2 px na terra, por exemplo);
- dois quadros a mais no começo, o primeiro afundado mais um pouco: o bicho
  começa só com o topo da cabeça de fora.
"""
from __future__ import annotations

import json
import shutil

import numpy as np
from PIL import Image

from common import ROOT

RAW = ROOT / "tools" / "art" / "pixellab_raw" / "emerge"
CANVAS = (84, 84)
#: Linhas a mais que o PixelLab põe em cima da tela.
PAD = 4
#: Quanto o primeiro quadro afunda a mais nos quadros de abertura.
SINK = [15, 8]
#: bicho -> linha logo abaixo dos pés (o pivô y da folha).
FEET = {"husk": 72, "watcher": 71}
META = {"fps": 12, "loop": False}


def frame_at(source: Image.Image, feet: int, sink: int = 0) -> Image.Image:
    pixels = np.array(source.convert("RGBA"))[PAD:PAD + CANVAS[1]]
    if sink:
        pixels = np.roll(pixels, sink, axis=0)
        pixels[:sink] = 0
    pixels[feet:] = 0
    return Image.fromarray(pixels)


def build(name: str) -> int:
    target = ROOT / "art_src" / "enemies" / name
    folder = target / "spawn"
    shutil.rmtree(folder, ignore_errors=True)
    folder.mkdir(parents=True)
    sources = sorted((RAW / name).glob("*.png"))
    frames = [frame_at(Image.open(sources[0]), FEET[name], sink) for sink in SINK]
    frames += [frame_at(Image.open(path), FEET[name]) for path in sources]
    for index, frame in enumerate(frames):
        frame.save(folder / f"{index:02d}.png")
    meta_path = target / "meta.json"
    meta = json.loads(meta_path.read_text())
    meta["animations"]["spawn"] = META
    meta_path.write_text(json.dumps(meta, indent=2) + "\n")
    return len(frames)


def main() -> None:
    for name in FEET:
        print(f"{name}: spawn com {build(name)} quadros")


if __name__ == "__main__":
    main()
