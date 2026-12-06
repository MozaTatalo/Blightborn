"""Mede, na própria folha de sprites, a área que cada golpe alcança.

Para cada animação com fases (``phases`` no JSON da folha), junta os quadros
da fase ATIVA (no golpe dos inimigos, ``strike``, a animação inteira) e mede até onde a arma e o rastro dela chegam. O resultado vai
para a chave ``strikes`` do JSON, um retângulo por animação, relativo aos pés
e com o personagem olhando para a direita:

    "strikes": { "attack_1": [x, y, largura, altura], ... }

O jogo usa esse retângulo como área de acerto do golpe (``ActorSheet.strike_box``),
então o golpe pega exatamente onde a lâmina aparece. Quem monta a folha
(``pack_frames.py``) já chama isto; rode à mão só para refazer as medidas:

    python tools/art/strike_boxes.py heroes/wanderer
"""
from __future__ import annotations

import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image

from common import ASSETS

#: Animações sem fases em que todos os quadros são o golpe (inimigos; também
#: as próprias de um golpe, como ``slam_strike``).
WHOLE = ("strike",)
#: Pixel conta como desenho a partir desta opacidade (0 a 255).
SOLID = 40
#: A área começa um pouco atrás do centro do corpo: quem está colado também apanha.
BACK = -10
#: A altura da área é medida só do que passa à frente do tronco (arma e rastro).
TORSO = 12


def measure(sheet: np.ndarray, data: dict) -> dict[str, list[int]]:
    """Retângulos de acerto das animações de golpe de uma folha já montada."""
    width, height = data["frame"]
    pivot_x, pivot_y = data["pivot"]
    wrap = data.get("wrap", 0)
    boxes: dict[str, list[int]] = {}
    for name, info in data["animations"].items():
        phases = info.get("phases")
        if not phases and (name in WHOLE or name.endswith("_strike")):
            # Golpe de inimigo: a animação inteira é a fase ativa.
            phases = [0, info["count"], 0]
        if not phases:
            continue
        reach, top, bottom = None, None, None
        for index in range(phases[0], phases[0] + phases[1]):
            column = info["start"] + index
            cell_x, cell_y = (column % wrap, column // wrap) if wrap else (column, 0)
            frame = sheet[cell_y * height:(cell_y + 1) * height, cell_x * width:(cell_x + 1) * width, 3]
            ahead = frame[:, pivot_x + TORSO:] >= SOLID
            if not ahead.any():
                continue
            rows = np.flatnonzero(ahead.any(axis=1))
            columns = np.flatnonzero(ahead.any(axis=0))
            far = TORSO + int(columns[-1]) + 1
            reach = far if reach is None else max(reach, far)
            top = int(rows[0]) if top is None else min(top, int(rows[0]))
            bottom = int(rows[-1]) + 1 if bottom is None else max(bottom, int(rows[-1]) + 1)
        if reach is not None:
            boxes[name] = [BACK, top - pivot_y, reach - BACK, bottom - top]
    return boxes


def update(base: Path) -> dict[str, list[int]]:
    """Mede a folha ``base`` (sem extensão) e grava ``strikes`` no JSON dela."""
    path = base.with_suffix(".json")
    data = json.loads(path.read_text(encoding="utf-8"))
    sheet = np.array(Image.open(base.with_suffix(".png")).convert("RGBA"))
    boxes = measure(sheet, data)
    if boxes:
        data["strikes"] = boxes
    else:
        data.pop("strikes", None)
    path.write_text(json.dumps(data, indent="\t") + "\n", encoding="utf-8")
    return boxes


if __name__ == "__main__":
    for target in sys.argv[1:] or ["heroes/wanderer"]:
        print(target)
        for name, box in update(ASSETS / "sprites" / target).items():
            print(f"  {name}: alcança {box[0] + box[2]} px, de {box[1]} a {box[1] + box[3]} na altura")
