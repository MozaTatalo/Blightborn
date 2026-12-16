"""Monta as animações do Colosso do Portão a partir dos quadros do PixelLab.

    python tools/art/import_colossus_gate.py
    python tools/art/pack_frames.py enemies/colossus_gate

Quadros brutos em tools/art/pixellab_raw/colossus_gate/<animação>/frame_NNN.png
(personagem PixelLab "Colosso do Portão" a5b4bdd8-df06-43fe-a111-63215e15f229,
conceito C escolhido pelo Italo em 2026-12-16; 168 px, vista lateral, "east").
As telas vêm de tamanhos diferentes (224 a 256): cada animação é encaixada
na tela do jogo pelo primeiro quadro, que é a pose de partida conhecida (a
de pé com o portão nas costas, ou a de guarda com o portão na frente, que
é o último quadro da arrancada "tear").

Fase 1 (portão nas costas): feixe de lanças (windup/strike/recover) e a
pancada do braço de escudos (slam_*). Virada (rage): arranca o portão das
costas. Fase 2 (portão de escudo): guard_idle / guard_chase, aríete
(ram_*, e "stuck" cravado na parede) e o portão batido no chão (quake_*).
"""
from __future__ import annotations

import json
import shutil
from collections import deque

import numpy as np
from PIL import Image

from common import ROOT

TARGET = ROOT / "art_src" / "enemies" / "colossus_gate"
RAW = ROOT / "tools" / "art" / "pixellab_raw" / "colossus_gate"
CANVAS = (272, 248)
#: Onde o primeiro quadro de "idle" (tela 224) fica na tela do jogo.
IDLE_AT = (24, 18)

#: Pivô: meio das duas botas do "idle", uma linha abaixo delas (medido à
#: mão: as correntes arrastando enganam a medida automática).
PIVOT = [140, 207]
#: As botas na pose de guarda ficam 6 px à frente e 2 px abaixo das do
#: "idle": a fase 2 é puxada de volta para os pés não escorregarem na virada.
GUARD_NUDGE = (-16, -10)

#: animação do jogo -> (pasta de origem, quadros, meta).
ANIMATIONS = {
    "idle": ("idle", range(8), {"fps": 6}),
    "chase": ("chase", range(1, 9), {"fps": 8}),
    "windup": ("thrust2", [1, 2, 3, 4, 5, 6], {"fps": 9, "loop": False}),
    "strike": ("thrust2", [8, 9], {"fps": 14, "loop": False}),
    "recover": ("thrust2", [10, 11, 12], {"fps": 7, "loop": False}),
    "slam_windup": ("bash", [1, 2, 3, 4, 5, 6, 7], {"fps": 9, "loop": False}),
    "slam_strike": ("bash", [8, 9], {"fps": 14, "loop": False}),
    "slam_recover": ("bash", [10, 11, 12], {"fps": 7, "loop": False}),
    "stagger": ("stagger", range(1, 5), {"fps": 10, "loop": False}),
    "rage": ("tear", [0, 1, 2, 3, 4, 5, 6, 7, 8, 11, 12], {"fps": 7, "loop": False}),
    "guard_idle": ("g_idle", range(8), {"fps": 6}),
    "guard_chase": ("g_walk", range(1, 9), {"fps": 7}),
    "ram_windup": ("g_ram", [0, 1, 2], {"fps": 8, "loop": False}),
    "ram_strike": ("g_ram", [3, 4, 5, 6, 7, 8], {"fps": 12}),
    "ram_recover": ("g_ram", [2, 1, 0], {"fps": 8, "loop": False}),
    "stuck": ("g_stuck", range(1, 9), {"fps": 9}),
    "quake_windup": ("g_slam", [1, 2, 3, 4, 5], {"fps": 8, "loop": False}),
    "quake_strike": ("g_slam", [6, 7], {"fps": 14, "loop": False}),
    "quake_recover": ("g_slam", [8, 9, 10, 11, 12], {"fps": 7, "loop": False}),
    "dead": ("dead", range(13), {"fps": 9, "loop": False}),
}
#: A pose de partida de cada pasta (para encaixar): None = o "idle".
START = {"g_idle": "guard", "g_walk": "guard", "g_ram": "guard", "g_slam": "guard", "g_stuck": "guard"}


def load(folder: str, frame: int) -> np.ndarray:
    return np.asarray(Image.open(RAW / folder / f"frame_{frame:03d}.png").convert("RGBA")).copy()


def largest_piece(pixels: np.ndarray) -> np.ndarray:
    """Só o maior pedaço conexo (o PixelLab solta faíscas e fagulhas)."""
    solid = pixels[..., 3] > 0
    seen = np.zeros_like(solid)
    best: list = []
    h, w = solid.shape
    for y, x in zip(*np.nonzero(solid)):
        if seen[y, x]:
            continue
        piece = []
        queue = deque([(y, x)])
        seen[y, x] = True
        while queue:
            cy, cx = queue.popleft()
            piece.append((cy, cx))
            for ny in range(cy - 1, cy + 2):
                for nx in range(cx - 1, cx + 2):
                    if 0 <= ny < h and 0 <= nx < w and solid[ny, nx] and not seen[ny, nx]:
                        seen[ny, nx] = True
                        queue.append((ny, nx))
        if len(piece) > len(best):
            best = piece
    out = np.zeros_like(pixels)
    ys, xs = zip(*best)
    out[ys, xs] = pixels[ys, xs]
    # Fogo e faíscas pintados (laranja vivo) saem: no jogo, efeito é efeito.
    r, g, b = out[..., 0].astype(int), out[..., 1].astype(int), out[..., 2].astype(int)
    fire = (r > 170) & (r - b > 90) & (out[..., 3] > 0)
    out[fire] = 0
    return out


def offset_of(frame: np.ndarray, reference: np.ndarray, at: tuple[int, int]) -> tuple[int, int]:
    """Onde pôr [frame] para o desenho dele cair em cima de [reference]
    (que está em [at] na tela do jogo): procura o encaixe dos contornos."""
    a = frame[..., 3] > 0
    b = reference[..., 3] > 0
    best, where = -1, (0, 0)
    for dy in range(-24, 25):
        for dx in range(-40, 41):
            ys0, ys1 = max(0, dy), min(a.shape[0], b.shape[0] + dy)
            xs0, xs1 = max(0, dx), min(a.shape[1], b.shape[1] + dx)
            if ys1 <= ys0 or xs1 <= xs0:
                continue
            score = int((a[ys0:ys1, xs0:xs1] & b[ys0 - dy:ys1 - dy, xs0 - dx:xs1 - dx]).sum())
            if score > best:
                best, where = score, (dx, dy)
    return at[0] - where[0], at[1] - where[1]


def main() -> None:
    idle0 = load("idle", 0)
    guard0 = load("tear", 12)
    guard_at = IDLE_AT  # a arrancada sai da mesma tela do "idle"
    starts = {None: (idle0, IDLE_AT), "guard": (guard0, guard_at)}
    shifts: dict[str, tuple[int, int]] = {}
    if TARGET.exists():
        shutil.rmtree(TARGET)
    meta: dict = {"animations": {}}
    for name, (folder, frames, info) in ANIMATIONS.items():
        if folder not in shifts:
            reference, at = starts[START.get(folder)]
            shifts[folder] = offset_of(load(folder, 0), reference, at)
        ox, oy = shifts[folder]
        if START.get(folder) == "guard":
            ox, oy = ox + GUARD_NUDGE[0], oy + GUARD_NUDGE[1]
        out_dir = TARGET / name
        out_dir.mkdir(parents=True)
        for index, frame in enumerate(frames):
            pixels = largest_piece(load(folder, frame))
            canvas = Image.new("RGBA", CANVAS)
            canvas.alpha_composite(Image.fromarray(pixels), (ox, oy)) if ox >= 0 and oy >= 0 else canvas.paste(
                Image.fromarray(pixels), (ox, oy), Image.fromarray(pixels))
            canvas.save(out_dir / f"{index + 1:02d}.png")
        meta["animations"][name] = info
    meta["pivot"] = PIVOT
    # Estocada na altura do peito: dá para pular por cima.
    meta["strikes"] = {"strike": [10, -105, 100, 50]}
    (TARGET / "meta.json").write_text(json.dumps(meta, indent=2), encoding="utf-8")
    print("pivô", meta["pivot"], "encaixes", shifts)


if __name__ == "__main__":
    main()
