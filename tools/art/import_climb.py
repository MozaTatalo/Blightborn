"""Põe a subida de escada de mão do Aurélio em art_src.

    python tools/art/import_climb.py [pasta com climb/NN.png]
    python tools/art/pack_frames.py heroes/wanderer

Sem pasta, usa os quadros brutos guardados em tools/art/pixellab_raw/climb_v2.

Como foi gerada (PixelLab, 2026-12-07): a pose de costas do Aurélio
(rotação north) editada com edit-images-v2 para ficar com a espada na
bainha nas costas, braços erguidos e joelho dobrado; reduzida para 80 px
com /resize (tools/art/pixellab_base/wanderer_climb_back_80.png); animada
em pixminimax, 8 quadros, com essa pose de início e de fim (ciclo fechado).
Pedindo "não desenhe a escada" ela veio sem escada, então não há recorte.
A escada de verdade é desenhada pelo jogo (src/world/ladders/ladder.gd).

O jogo escolhe o quadro pela altura do herói na escada (hero_sprite_visual),
não pelo tempo: parado na escada, o quadro para; descendo, volta.
"""
from __future__ import annotations

import json
import shutil
import sys
from pathlib import Path

from PIL import Image

from common import ROOT

TARGET = ROOT / "art_src" / "heroes" / "wanderer"
RAW = ROOT / "tools" / "art" / "pixellab_raw" / "climb_v2"
CANVAS = (180, 140)
FEET_TARGET = 97


def main(source: Path) -> None:
    files = sorted((source / "climb").glob("*.png"))
    frames = [Image.open(path).convert("RGBA") for path in files]
    # Todos os quadros descem juntos: a bota mais baixa fica na linha dos pés.
    bottom = max(frame.getbbox()[3] for frame in frames)
    folder = TARGET / "climb"
    shutil.rmtree(folder, ignore_errors=True)
    shutil.rmtree(TARGET / "climb_idle", ignore_errors=True)
    folder.mkdir(parents=True)
    for index, frame in enumerate(frames):
        canvas = Image.new("RGBA", CANVAS, (0, 0, 0, 0))
        canvas.paste(frame, ((CANVAS[0] - frame.width) // 2, FEET_TARGET - bottom), frame)
        canvas.save(folder / f"{index:02d}.png")
    print(f"climb: {len(frames)} quadros")
    meta_path = TARGET / "meta.json"
    meta = json.loads(meta_path.read_text())
    meta["animations"]["climb"] = {"fps": 10, "loop": True}
    meta["animations"].pop("climb_idle", None)
    meta_path.write_text(json.dumps(meta, indent=2) + "\n")


if __name__ == "__main__":
    main(Path(sys.argv[1]) if len(sys.argv) > 1 else RAW)
