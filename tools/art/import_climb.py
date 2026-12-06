"""Põe a subida de escada de mão do Aurélio em art_src.

    python tools/art/import_climb.py [pasta com climb/NN.png]
    python tools/art/pack_frames.py heroes/wanderer

Sem pasta, usa os quadros brutos guardados em tools/art/pixellab_raw/climb.
O PixelLab desenha uma escada atrás do personagem, mesmo pedindo que não.
Ela não se mexe de um quadro para o outro, então sai por gabarito: o que
é madeira ou contorno escuro no mesmo lugar em pelo menos cinco dos oito
quadros é escada. O contorno do corpo que coincidia com ela é devolvido.
A escada de verdade é desenhada pelo jogo (src/world/ladders/ladder.gd).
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
STATIC_FRAMES = 5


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


def largest(pixels: np.ndarray) -> None:
    labels, count = label(pixels[..., 3] > 0)
    if count > 1:
        sizes = [(labels == index).sum() for index in range(1, count + 1)]
        pixels[labels != 1 + int(np.argmax(sizes))] = 0


def strip_ladder(frames: np.ndarray) -> list[np.ndarray]:
    red, green, blue, alpha = (frames[..., channel] for channel in range(4))
    opaque = alpha > 0
    wood = opaque & (red > green) & (green >= blue) & (red - blue > 25)
    dark = opaque & (red + green + blue < 110)
    family = wood | dark
    ladder = family.sum(0) >= STATIC_FRAMES
    cleaned: list[np.ndarray] = []
    for index in range(len(frames)):
        source = frames[index]
        pixels = source.copy()
        removed = ladder & family[index]
        pixels[removed] = 0
        largest(pixels)
        # O que saiu e ficou cercado pelo corpo volta.
        empty = pixels[..., 3] == 0
        holes, _count = label(empty)
        outside = set(holes[0, :]) | set(holes[-1, :]) | set(holes[:, 0]) | set(holes[:, -1])
        inner = empty & ~np.isin(holes, list(outside)) & removed
        pixels[inner] = source[inner]
        # E o contorno escuro encostado no corpo também.
        body = (pixels[..., 3] > 0) & ~dark[index]
        near = np.zeros_like(body)
        near[1:] |= body[:-1]
        near[:-1] |= body[1:]
        near[:, 1:] |= body[:, :-1]
        near[:, :-1] |= body[:, 1:]
        outline = removed & dark[index] & near & (pixels[..., 3] == 0)
        pixels[outline] = source[outline]
        largest(pixels)
        cleaned.append(pixels.astype(np.uint8))
    return cleaned


def main(source: Path) -> None:
    files = sorted((source / "climb").glob("*.png"))
    frames = np.stack([np.array(Image.open(path).convert("RGBA")) for path in files]).astype(int)
    cleaned = strip_ladder(frames)
    # Todos os quadros descem juntos: a bota mais baixa fica na linha dos pés.
    bottom = max(int(np.nonzero(pixels[..., 3])[0].max()) for pixels in cleaned)
    folders = {"climb": range(len(cleaned)), "climb_idle": [0]}
    for name, picks in folders.items():
        folder = TARGET / name
        shutil.rmtree(folder, ignore_errors=True)
        folder.mkdir(parents=True)
        for index, pick in enumerate(picks):
            frame = Image.fromarray(cleaned[pick])
            canvas = Image.new("RGBA", CANVAS, (0, 0, 0, 0))
            canvas.paste(frame, ((CANVAS[0] - frame.width) // 2, FEET_TARGET - bottom))
            canvas.save(folder / f"{index:02d}.png")
        print(f"{name}: {len(list(picks))} quadros")
    meta_path = TARGET / "meta.json"
    meta = json.loads(meta_path.read_text())
    meta["animations"]["climb"] = {"fps": 10, "loop": True}
    meta["animations"]["climb_idle"] = {"fps": 1, "loop": True}
    meta_path.write_text(json.dumps(meta, indent=2) + "\n")


if __name__ == "__main__":
    main(Path(sys.argv[1]) if len(sys.argv) > 1 else RAW)
