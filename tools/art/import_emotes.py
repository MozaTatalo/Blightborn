"""Põe os gestos do Aurélio (teclas 1 a 5) em art_src, a partir dos quadros do PixelLab.

    python tools/art/import_emotes.py <pasta com emote_*/NN.png>
    python tools/art/pack_frames.py heroes/wanderer

Os quadros chegam em tela de 124x112 com os pés na linha 83. Aqui cada um
vai para a tela do herói (180x140, pés na linha 97) e é limpo:

- gestos em pé (guarda baixa, mapa): a ponta da espada desce abaixo dos
  pés; o que passa do chão é cortado, e a lâmina fica apoiada na terra
  (no mapa ele finca a espada no chão para segurar o papel com as duas mãos);
- sentar: o corpo sentado sai 1 a 2 px abaixo da linha dos pés; sobe;
- inspecionar: o PixelLab desenha riscos brancos de movimento na ponta da
  lâmina; os riscos (linhas de 1 px) saem.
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
CANVAS = (180, 140)
FEET_SOURCE = 83
FEET_TARGET = 97
#: animação -> (quadros usados, fps, em laço, tratamento)
EMOTES = {
    "emote_guard_in": (range(1, 9), 12, False, "crop"),
    "emote_guard": (range(1, 9), 6, True, "crop"),
    "emote_sit_in": (range(1, 9), 10, False, "lift"),
    "emote_sit": (range(1, 9), 5, True, "lift"),
    "emote_map_in": (range(2, 13), 10, False, "trails+crop"),
    "emote_map": (range(1, 9), 5, True, "crop"),
    "emote_inspect": ([2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 14, 15, 16], 6, False, "trails"),
}


def strip_trails(pixels: np.ndarray) -> np.ndarray:
    """Tira linhas claras de 1 px (riscos de movimento) e pontos soltos."""
    pixels = pixels.copy()
    for _ in range(40):
        solid = pixels[..., 3] > 0
        padded = np.pad(solid, 1)
        around = sum(padded[1 + dy:padded.shape[0] - 1 + dy, 1 + dx:padded.shape[1] - 1 + dx]
            for dy in (-1, 0, 1) for dx in (-1, 0, 1) if (dy, dx) != (0, 0))
        light = pixels[..., :3].astype(int).sum(axis=2) > 480
        loose = solid & light & (around <= 2)
        if not loose.any():
            break
        pixels[loose] = 0
    return drop_specks(pixels)


def drop_specks(pixels: np.ndarray, smallest: int = 20) -> np.ndarray:
    """Apaga ilhas de menos de [smallest] pixels (restos de risco longe do corpo)."""
    solid = pixels[..., 3] > 0
    seen = np.zeros_like(solid)
    for y, x in zip(*np.where(solid)):
        if seen[y, x]:
            continue
        island, stack = [], [(y, x)]
        seen[y, x] = True
        while stack:
            cy, cx = stack.pop()
            island.append((cy, cx))
            for ny in (cy - 1, cy, cy + 1):
                for nx in (cx - 1, cx, cx + 1):
                    if 0 <= ny < solid.shape[0] and 0 <= nx < solid.shape[1] and solid[ny, nx] and not seen[ny, nx]:
                        seen[ny, nx] = True
                        stack.append((ny, nx))
        if len(island) < smallest:
            for cy, cx in island:
                pixels[cy, cx] = 0
    return pixels


def place(frame: Image.Image, fix: str) -> Image.Image:
    pixels = np.array(frame.convert("RGBA"))
    if "trails" in fix:
        pixels = strip_trails(pixels)
    rows = np.where(pixels[..., 3].any(axis=1))[0]
    shift = FEET_TARGET - FEET_SOURCE
    if fix == "lift" and rows.size:
        shift -= max(int(rows[-1]) - FEET_SOURCE, 0)
    if "crop" in fix:
        pixels[FEET_SOURCE + 1:] = 0
    canvas = Image.new("RGBA", CANVAS, (0, 0, 0, 0))
    canvas.paste(Image.fromarray(pixels), ((CANVAS[0] - frame.width) // 2, shift))
    return canvas


def main(source: Path) -> None:
    meta_path = TARGET / "meta.json"
    meta = json.loads(meta_path.read_text())
    for name, (frames, fps, loop, fix) in EMOTES.items():
        folder = TARGET / name
        shutil.rmtree(folder, ignore_errors=True)
        folder.mkdir(parents=True)
        for index, frame in enumerate(frames):
            place(Image.open(source / name / f"{frame:02d}.png"), fix).save(folder / f"{index:02d}.png")
        meta["animations"][name] = {"fps": fps, "loop": loop}
        print(f"{name}: {len(list(frames))} quadros, {fps} fps")
    meta_path.write_text(json.dumps(meta, indent=2) + "\n")


if __name__ == "__main__":
    main(Path(sys.argv[1]))
