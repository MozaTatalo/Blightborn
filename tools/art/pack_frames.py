"""Monta a folha de sprites de um personagem a partir de PNGs soltos.

Para arte feita fora do gerador (PixelLab, Aseprite, à mão). Lê

    art_src/<grupo>/<nome>/<animação>/<direção>/<quadro>.png

e grava ``assets/sprites/<grupo>/<nome>.png`` + ``.json`` no formato que o
jogo lê (``ActorSheet``): linhas = 8 direções, colunas = todos os quadros de
todas as animações. Especificação completa em
docs/04_Sistemas/Import de Sprites.md.

    python tools/art/pack_frames.py heroes/wanderer     # um personagem
    python tools/art/pack_frames.py                      # todos em art_src/

Um ``meta.json`` opcional na pasta do personagem ajusta pivô, fps e fases.
"""
from __future__ import annotations

import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image

from common import ASSETS, ROOT, save_json, save_png

SOURCE = ROOT / "art_src"
#: Linha da folha -> nomes aceitos para a pasta da direção (para onde o
#: personagem olha NA TELA). 0 = leste, sentido horário, como IsoMath.direction_8.
DIRECTIONS = [
    ("east", "e", "right", "leste", "direita"),
    ("south-east", "southeast", "se", "sudeste"),
    ("south", "s", "down", "sul", "baixo"),
    ("south-west", "southwest", "sw", "sudoeste"),
    ("west", "w", "left", "oeste", "esquerda"),
    ("north-west", "northwest", "nw", "noroeste"),
    ("north", "n", "up", "norte", "cima"),
    ("north-east", "northeast", "ne", "nordeste"),
]
#: Direção que falta -> de onde copiar: (linha de origem, espelhar?), em ordem de preferência.
FALLBACK = {
    4: [(0, True)], 3: [(1, True), (2, False), (4, False)], 5: [(7, True), (6, False), (4, False)],
    0: [(4, True)], 1: [(3, True), (2, False), (0, False)], 7: [(5, True), (6, False), (0, False)],
    2: [(1, False), (3, False), (0, False)], 6: [(7, False), (5, False), (0, False)],
}
#: Ordem das colunas e valores padrão por animação: (fps, em laço).
DEFAULTS = {
    "idle": (6, True), "move": (10, True), "attack_1": (12, False), "attack_2": (12, False), "attack_3": (12, False),
    "dodge": (14, False), "hurt": (8, False), "dead": (9, False),
    # Inimigos e NPCs
    "spawn": (8, False), "chase": (9, True), "windup": (8, False), "strike": (16, False), "recover": (6, False),
    "stagger": (8, False),
}
ATTACKS = ("attack_1", "attack_2", "attack_3")


def _direction_row(name: str) -> int | None:
    name = name.lower().replace("_", "-").replace(" ", "-")
    for row, names in enumerate(DIRECTIONS):
        if name in names:
            return row
    return None


def _load(folder: Path) -> list[np.ndarray]:
    return [np.array(Image.open(path).convert("RGBA")) for path in sorted(folder.glob("*.png"))]


def _phases(count: int) -> list[int]:
    """Fases de um golpe quando o meta.json não diz: ~30% antecipação, ~20% ativo, resto recuperação."""
    windup = max(1, round(count * 0.3))
    active = max(1, round(count * 0.2))
    return [windup, active, max(count - windup - active, 1)]


def _pivot(frame: np.ndarray) -> list[int]:
    """Pés do personagem: centro do quadro, duas linhas acima do último pixel opaco."""
    rows = np.nonzero(frame[..., 3].any(axis=1))[0]
    bottom = int(rows[-1]) if len(rows) else frame.shape[0] - 1
    return [frame.shape[1] // 2, max(bottom - 2, 0)]


def pack(character: Path) -> None:
    relative = character.relative_to(SOURCE)
    meta_path = character / "meta.json"
    meta = json.loads(meta_path.read_text(encoding="utf-8")) if meta_path.exists() else {}
    found: dict[str, dict[int, list[np.ndarray]]] = {}
    for animation in sorted(path for path in character.iterdir() if path.is_dir()):
        rows = {}
        for folder in animation.iterdir():
            row = _direction_row(folder.name) if folder.is_dir() else None
            frames = _load(folder) if row is not None else []
            if frames:
                rows[row] = frames
        if rows:
            found[animation.name] = rows
    if not found:
        print(f"  {relative}: nenhum quadro encontrado")
        return
    order = [name for name in DEFAULTS if name in found] + [name for name in found if name not in DEFAULTS]
    sample = next(iter(next(iter(found.values())).values()))[0]
    height, width = sample.shape[:2]
    animations, column, strips = {}, 0, []
    for name in order:
        rows = found[name]
        count = max(len(frames) for frames in rows.values())
        grid = []
        for row in range(8):
            frames, flip = rows.get(row), False
            for source, mirrored in ([] if frames else FALLBACK[row]):
                if source in rows:
                    frames, flip = rows[source], mirrored
                    break
            if frames is None:
                frames = next(iter(rows.values()))
            line = []
            for index in range(count):
                frame = frames[min(index, len(frames) - 1)]
                if frame.shape[:2] != (height, width):
                    raise SystemExit(f"{relative}/{name}: quadro de {frame.shape[1]}x{frame.shape[0]}, esperado {width}x{height}")
                line.append(frame[:, ::-1] if flip else frame)
            grid.append(np.concatenate(line, axis=1))
        strips.append(np.concatenate(grid, axis=0))
        fps, loop = DEFAULTS.get(name, (8, False))
        custom = meta.get("animations", {}).get(name, {})
        info = {"start": column, "count": count, "fps": custom.get("fps", fps), "loop": custom.get("loop", loop)}
        if name in ATTACKS or "phases" in custom:
            info["phases"] = custom.get("phases", _phases(count))
            if sum(info["phases"]) != count:
                raise SystemExit(f"{relative}/{name}: as fases {info['phases']} não somam {count} quadros")
        animations[name] = info
        column += count
    sheet = np.concatenate(strips, axis=1)
    idle = found.get("idle", next(iter(found.values())))
    pivot = meta.get("pivot") or _pivot(idle.get(2, next(iter(idle.values())))[0])
    out = ASSETS / "sprites" / relative
    save_png(sheet, out.with_suffix(".png"))
    save_json({"frame": [width, height], "pivot": pivot, "directions": 8, "columns": column, "animations": animations},
              out.with_suffix(".json"))


def main(targets: list[str]) -> None:
    if targets:
        characters = [SOURCE / target for target in targets]
    else:
        characters = [path for group in sorted(SOURCE.iterdir()) if group.is_dir() for path in sorted(group.iterdir()) if path.is_dir()]
    print("Folhas a partir de art_src/:")
    for character in characters:
        if not character.is_dir():
            raise SystemExit(f"pasta não encontrada: {character}")
        pack(character)


if __name__ == "__main__":
    main(sys.argv[1:])
