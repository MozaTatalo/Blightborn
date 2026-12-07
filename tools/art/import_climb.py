"""Põe a subida de escada de mão do Aurélio em art_src.

    python tools/art/import_climb.py [pasta com climb/NN.png]
    python tools/art/pack_frames.py heroes/wanderer

Sem pasta, usa os quadros brutos guardados em tools/art/pixellab_raw/climb
(PixelLab, animação "climb" do Aurélio, de costas, 8 quadros de 112x124).

O PixelLab desenha uma escada atrás do personagem. Ela é parada e tem
lugar fixo: dois montantes (colunas 44-47 e 64-67, linhas 19-104) e
degraus de 4 linhas entre eles. Só se apaga o que está nesse lugar E tem
cor de escada (a madeira ou o contorno preto dela); luva, braço e armadura
por cima do montante ficam. O contorno preto que encosta em algo colorido
do corpo volta (é o contorno do próprio corpo), menos nos degraus.
A escada de verdade é desenhada pelo jogo (src/world/ladders/ladder.gd),
com os montantes na mesma largura: centralizar a tela põe as mãos neles.

O jogo escolhe o quadro pela altura do herói na escada (hero_sprite_visual),
não pelo tempo: parado na escada, o quadro para; descendo, volta.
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
RAW = ROOT / "tools" / "art" / "pixellab_raw" / "climb"
CANVAS = (180, 140)
FEET_TARGET = 97
RAILS = ((44, 48), (64, 68))
RAIL_ROWS = (19, 105)
RUNG_SPAN = (48, 64)
RUNG_TOPS = (25, 36, 48, 60, 72, 84, 96)
RUNG_HEIGHT = 4
DARK = (0x020106, 0x170209)
WOOD = (0xBC9150, 0x754E37, 0x835F4F, 0xDD8D57, 0xEB965A, 0xF8AB65, 0x9A613E, 0x663E27)
MIN_PIECE = 25


def ladder_zone(height: int, width: int) -> tuple[np.ndarray, np.ndarray]:
    rails = np.zeros((height, width), bool)
    for left, right in RAILS:
        rails[RAIL_ROWS[0]:RAIL_ROWS[1], left:right] = True
    rungs = np.zeros((height, width), bool)
    for top in RUNG_TOPS:
        rungs[top:top + RUNG_HEIGHT, RUNG_SPAN[0]:RUNG_SPAN[1]] = True
    return rails, rungs


def label(mask: np.ndarray) -> tuple[np.ndarray, int]:
    """Componentes ligados (4 vizinhos) de uma máscara pequena."""
    labels = np.zeros(mask.shape, int)
    count = 0
    for y, x in zip(*np.nonzero(mask)):
        if labels[y, x]:
            continue
        count += 1
        stack = [(y, x)]
        labels[y, x] = count
        while stack:
            cy, cx = stack.pop()
            for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                ny, nx = cy + dy, cx + dx
                if 0 <= ny < mask.shape[0] and 0 <= nx < mask.shape[1] and mask[ny, nx] and not labels[ny, nx]:
                    labels[ny, nx] = count
                    stack.append((ny, nx))
    return labels, count


def strip_ladder(source: np.ndarray) -> np.ndarray:
    red, green, blue = (source[..., channel] for channel in range(3))
    color = (red << 16) | (green << 8) | blue
    opaque = source[..., 3] > 0
    dark = np.isin(color, DARK)
    # Madeira: as cores da escada e os tons alaranjados que o PixelLab varia.
    wood = np.isin(color, WOOD) | ((red > green) & (green > blue) & (red - blue > 50) & (green < 0.76 * red))
    rails, rungs = ladder_zone(*opaque.shape)
    removed = (rails | rungs) & opaque & (wood | dark)
    pixels = source.copy()
    pixels[removed] = 0
    colored = (pixels[..., 3] > 0) & ~dark
    near = np.zeros_like(colored)
    near[1:] |= colored[:-1]
    near[:-1] |= colored[1:]
    near[:, 1:] |= colored[:, :-1]
    near[:, :-1] |= colored[:, 1:]
    back = removed & dark & near & ~rungs
    pixels[back] = source[back]
    labels, count = label(pixels[..., 3] > 0)
    for index in range(1, count + 1):
        piece = labels == index
        if piece.sum() < MIN_PIECE:
            pixels[piece] = 0
    return pixels.astype(np.uint8)


def main(source: Path) -> None:
    files = sorted((source / "climb").glob("*.png"))
    cleaned = [strip_ladder(np.array(Image.open(path).convert("RGBA")).astype(int)) for path in files]
    # Todos os quadros descem juntos: a bota mais baixa fica na linha dos pés.
    bottom = max(int(np.nonzero(pixels[..., 3])[0].max()) for pixels in cleaned)
    folder = TARGET / "climb"
    shutil.rmtree(folder, ignore_errors=True)
    shutil.rmtree(TARGET / "climb_idle", ignore_errors=True)
    folder.mkdir(parents=True)
    for index, pixels in enumerate(cleaned):
        frame = Image.fromarray(pixels)
        canvas = Image.new("RGBA", CANVAS, (0, 0, 0, 0))
        canvas.paste(frame, ((CANVAS[0] - frame.width) // 2, FEET_TARGET - bottom))
        canvas.save(folder / f"{index:02d}.png")
    print(f"climb: {len(cleaned)} quadros")
    meta_path = TARGET / "meta.json"
    meta = json.loads(meta_path.read_text())
    meta["animations"]["climb"] = {"fps": 10, "loop": True}
    meta["animations"].pop("climb_idle", None)
    meta_path.write_text(json.dumps(meta, indent=2) + "\n")


if __name__ == "__main__":
    main(Path(sys.argv[1]) if len(sys.argv) > 1 else RAW)
