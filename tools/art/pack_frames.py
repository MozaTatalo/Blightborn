"""Monta a folha de sprites de um personagem a partir de PNGs soltos.

Para arte feita fora do gerador (PixelLab, Aseprite, à mão). O jogo é em
visão lateral: cada animação tem UM lado só, com o personagem olhando para a
DIREITA (o jogo espelha para a esquerda). Lê

    art_src/<grupo>/<nome>/<animação>/<quadro>.png

e grava ``assets/sprites/<grupo>/<nome>.png`` + ``.json`` no formato que o
jogo lê (``ActorSheet``): uma linha só, colunas = todos os quadros de todas
as animações. Especificação completa em docs/04_Sistemas/Import de Sprites.md.

    python tools/art/pack_frames.py heroes/wanderer     # um personagem
    python tools/art/pack_frames.py                      # todos em art_src/

Os quadros também podem vir dentro de uma subpasta de direção, como algumas
ferramentas exportam: ``east``/``right`` é usada como está e ``west``/``left``
é espelhada. Outras direções são ignoradas.

Um ``meta.json`` opcional na pasta do personagem ajusta pivô, fps e fases.
"""
from __future__ import annotations

import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image

from common import ASSETS, ROOT, clean_grey_fringe, clean_white_crumbs, save_json, save_png
from plant_feet import plant_frames
from strike_boxes import measure as measure_strikes

SOURCE = ROOT / "art_src"
#: Nomes aceitos para a subpasta de direção (opcional): olhando para a
#: direita (usada como está) e para a esquerda (espelhada).
RIGHT = ("east", "e", "right", "side", "leste", "direita", "lado")
LEFT = ("west", "w", "left", "oeste", "esquerda")
#: Ordem das colunas e valores padrão por animação: (fps, em laço).
DEFAULTS = {
    "idle": (6, True), "move": (10, True), "run": (14, True), "jump": (8, False), "attack_1": (12, False), "attack_2": (12, False), "attack_3": (12, False),
    "dodge": (14, False), "hurt": (8, False), "dead": (9, False),
    # Inimigos e NPCs
    "spawn": (8, False), "chase": (9, True), "windup": (8, False), "strike": (16, False), "recover": (6, False),
    "stagger": (8, False),
}
ATTACKS = ("attack_1", "attack_2", "attack_3")


# Máximo de quadros por linha da folha (placas de vídeo limitam a largura da textura).
WRAP = 48


#: Teto de branco do personagem em montagem (``white_cap`` do meta.json): tom
#: para onde vão as migalhas brancas coladas no desenho. Ver ``clean_white_crumbs``.
_white_cap: tuple[int, int, int] | None = None


def _load(folder: Path) -> list[np.ndarray]:
    return [clean_grey_fringe(clean_white_crumbs(np.array(Image.open(path).convert("RGBA")), _white_cap))
            for path in sorted(folder.glob("*.png"))]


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


def _frames(animation: Path) -> list[np.ndarray]:
    """Quadros de uma animação, olhando para a direita."""
    frames = _load(animation)
    if frames:
        return frames
    folders = {folder.name.lower(): folder for folder in animation.iterdir() if folder.is_dir()}
    for name in RIGHT:
        if name in folders and (frames := _load(folders[name])):
            return frames
    for name in LEFT:
        if name in folders and (frames := _load(folders[name])):
            return [frame[:, ::-1] for frame in frames]
    return []


def pack(character: Path) -> None:
    relative = character.relative_to(SOURCE)
    meta_path = character / "meta.json"
    meta = json.loads(meta_path.read_text(encoding="utf-8")) if meta_path.exists() else {}
    global _white_cap
    _white_cap = tuple(meta["white_cap"]) if meta.get("white_cap") else None
    found: dict[str, list[np.ndarray]] = {}
    # Pé que o PixelLab desenha flutuando desce até o chão (ver plant_feet.py).
    feet = meta.get("plant_feet")
    for animation in sorted(path for path in character.iterdir() if path.is_dir()):
        frames = _frames(animation)
        if frames and feet and animation.name in feet.get("animations", ()):
            frames = plant_frames(frames, int(meta["pivot"][1]), feet, animation.name)
        if frames:
            found[animation.name] = frames
    if not found:
        print(f"  {relative}: nenhum quadro encontrado")
        return
    order = [name for name in DEFAULTS if name in found] + [name for name in found if name not in DEFAULTS]
    height, width = found[order[0]][0].shape[:2]
    animations, column, strips = {}, 0, []
    for name in order:
        frames = found[name]
        for frame in frames:
            if frame.shape[:2] != (height, width):
                raise SystemExit(f"{relative}/{name}: quadro de {frame.shape[1]}x{frame.shape[0]}, esperado {width}x{height}")
        count = len(frames)
        strips.append(np.concatenate(frames, axis=1))
        fps, loop = DEFAULTS.get(name, (8, False))
        custom = meta.get("animations", {}).get(name, {})
        info = {"start": column, "count": count, "fps": custom.get("fps", fps), "loop": custom.get("loop", loop)}
        if name in ATTACKS or "phases" in custom:
            info["phases"] = custom.get("phases", _phases(count))
            if sum(info["phases"]) != count:
                raise SystemExit(f"{relative}/{name}: as fases {info['phases']} não somam {count} quadros")
        if custom.get("beat"):
            info["beat"] = True
        if "steps" in custom:
            info["steps"] = custom["steps"]
        animations[name] = info
        column += count
    sheet = np.concatenate(strips, axis=1)
    # Folha comprida demais não cabe numa textura: quebra em linhas de WRAP quadros.
    wrap = WRAP if column > WRAP else 0
    if wrap:
        lines = -(-column // wrap)
        wrapped = np.zeros((height * lines, width * wrap, sheet.shape[2]), dtype=sheet.dtype)
        for line in range(lines):
            piece = sheet[:, line * wrap * width:(line + 1) * wrap * width]
            wrapped[line * height:(line + 1) * height, :piece.shape[1]] = piece
        sheet = wrapped
    pivot = meta.get("pivot") or _pivot(found.get("idle", found[order[0]])[0])
    out = ASSETS / "sprites" / relative
    save_png(sheet, out.with_suffix(".png"))
    data = {"frame": [width, height], "pivot": pivot, "directions": 1, "columns": column, "animations": animations}
    if wrap:
        data["wrap"] = wrap
    if meta.get("scale", 1) != 1:
        data["scale"] = meta["scale"]
    # Área de acerto de cada golpe, medida nos quadros da fase ativa.
    strikes = measure_strikes(sheet, data)
    # O meta pode corrigir à mão a área de um golpe ("strikes": {nome: [x, y,
    # largura, altura]}): quem luta curvado para a frente engana a medida.
    strikes.update(meta.get("strikes", {}))
    if strikes:
        data["strikes"] = strikes
    save_json(data, out.with_suffix(".json"))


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
