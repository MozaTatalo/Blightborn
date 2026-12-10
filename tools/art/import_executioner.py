"""Monta as animações do Carrasco a partir dos quadros do PixelLab.

    python tools/art/import_executioner.py
    python tools/art/pack_frames.py enemies/executioner

Quadros brutos em tools/art/pixellab_raw/executioner/<animação>/NN.png
(personagem PixelLab "Carrasco v2 (chefe)" 87a1609e-2ce1-4852-bf8a-76eb76e7338e,
168 px, vista lateral, só "east"; tela 224x224, pés na linha 186).

Os nomes do jogo reaproveitam os que já viajam na rede:
- machadada no cepo = slam_windup / slam_strike / slam_recover;
- giro de machado = windup / strike / recover (o golpe comum);
- laço = spit_windup (gira a corda) / spit_mid (corda esticada);
- sentença = raise (aponta e julga).

Em cada quadro só fica o maior pedaço do desenho (o PixelLab pinta sangue
e faíscas soltas no dano) e o vermelho vivo do sangue desenhado é apagado:
no jogo o sangue é efeito.
"""
from __future__ import annotations

import json
import shutil
from collections import deque

import numpy as np
from PIL import Image

from common import ROOT

TARGET = ROOT / "art_src" / "enemies" / "executioner"
RAW = ROOT / "tools" / "art" / "pixellab_raw" / "executioner"
#: Pivô: meio dos pés, uma linha abaixo das botas.
PIVOT = [90, 186]

#: animação do jogo -> (pasta de origem, quadros, meta).
ANIMATIONS = {
    "idle": ("idle", range(8), {"fps": 6}),
    "chase": ("chase", range(1, 9), {"fps": 8}),
    "slam_windup": ("cleave", [0, 1, 2, 3, 4], {"fps": 6, "loop": False}),
    "slam_strike": ("cleave", [5, 6], {"fps": 14, "loop": False}),
    "slam_recover": ("cleave", [7, 8, 9, 10, 11], {"fps": 6, "loop": False}),
    "windup": ("spin", [0, 1, 2], {"fps": 6, "loop": False}),
    "strike": ("spin", [7, 8], {"fps": 16, "loop": False}),
    "recover": ("spin", [9, 10, 11], {"fps": 8, "loop": False}),
    "spit_windup": ("lasso", [0, 1, 2, 3, 4, 5, 6], {"fps": 8, "loop": False}),
    "spit_mid": ("lasso", [7, 8, 9, 10, 11], {"fps": 10, "loop": False}),
    "raise": ("sentence", range(8), {"fps": 7, "loop": False}),
    "stagger": ("stagger", range(4), {"fps": 10, "loop": False}),
    "dead": ("dead", range(12), {"fps": 9, "loop": False}),
    # Chega já julgando: abaixa o braço da sentença.
    "spawn": ("sentence", [7, 5, 3, 2, 1, 0], {"fps": 8, "loop": False}),
}


def largest_piece(pixels: np.ndarray) -> np.ndarray:
    """Apaga tudo o que não encosta no maior pedaço do desenho."""
    solid = pixels[..., 3] > 40
    seen = np.zeros(solid.shape, dtype=bool)
    best: list[tuple[int, int]] = []
    height, width = solid.shape
    for y in range(height):
        for x in range(width):
            if not solid[y, x] or seen[y, x]:
                continue
            piece = []
            queue = deque([(y, x)])
            seen[y, x] = True
            while queue:
                cy, cx = queue.popleft()
                piece.append((cy, cx))
                for ny, nx in ((cy - 1, cx), (cy + 1, cx), (cy, cx - 1), (cy, cx + 1),
                               (cy - 1, cx - 1), (cy - 1, cx + 1), (cy + 1, cx - 1), (cy + 1, cx + 1)):
                    if 0 <= ny < height and 0 <= nx < width and solid[ny, nx] and not seen[ny, nx]:
                        seen[ny, nx] = True
                        queue.append((ny, nx))
            if len(piece) > len(best):
                best = piece
    keep = np.zeros(solid.shape, dtype=bool)
    for y, x in best:
        keep[y, x] = True
    out = pixels.copy()
    out[~keep] = 0
    return out


def clean(pixels: np.ndarray, keep_loose: bool) -> np.ndarray:
    red = (pixels[..., 0] > 170) & (pixels[..., 1] < 70) & (pixels[..., 2] < 70)
    pixels = pixels.copy()
    pixels[red] = 0
    return pixels if keep_loose else largest_piece(pixels)


def main() -> None:
    # Giro: uma faixa na altura da cintura (dá para pular por cima); a medida
    # automática pegava o capuz, porque ele luta curvado para a frente.
    meta = {"pivot": PIVOT, "strikes": {"strike": [-10, -74, 128, 54]}, "animations": {}}
    for name, (source, frames, info) in ANIMATIONS.items():
        folder = TARGET / name
        if folder.exists():
            shutil.rmtree(folder)
        folder.mkdir(parents=True)
        for index, frame in enumerate(frames):
            pixels = np.array(Image.open(RAW / source / f"{frame:02d}.png").convert("RGBA"))
            # No laço a corda esticada é fina e pode soltar do corpo: fica tudo.
            pixels = clean(pixels, keep_loose=source in ("lasso", "dead"))
            Image.fromarray(pixels).save(folder / f"{index:02d}.png")
        meta["animations"][name] = info
    (TARGET / "meta.json").write_text(json.dumps(meta, indent=2) + "\n")
    print(f"Carrasco: {len(ANIMATIONS)} animações em {TARGET.relative_to(ROOT)}")


if __name__ == "__main__":
    main()
