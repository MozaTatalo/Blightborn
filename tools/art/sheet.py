"""Monta a folha de sprites de um personagem: linhas = 8 direções, colunas =
quadros de todas as animações em sequência. Grava o PNG e o JSON de metadados
(tamanho do quadro, pivô e onde começa cada animação).
"""
from __future__ import annotations

import importlib
import json
from multiprocessing import Pool
from pathlib import Path

import numpy as np

import sdf
from common import RAMPS, save_json, save_png
from rig import sheet_layout

DIRECTIONS = 8
#: Marcadores que são fontes de luz (ver ``marker_lit``).
LIGHT_MARKERS = ("glow",)
#: Materiais que brilham: chama e pústula da praga.
LIGHT_RAMPS = ("fire", "pustule")


def _render_frame(job: tuple[str, str, int, int]) -> tuple[np.ndarray, dict]:
    module_name, animation, frame, direction = job
    module = importlib.import_module(module_name)
    scene = module.frame_scene(animation, frame, direction)
    image = sdf.render(scene, module.FRAME_SIZE, module.PIVOT, module.SCALE, getattr(module, "RIM_LIGHT", False),
                       getattr(module, "DRAMATIC", False))
    markers = {name: sdf.project(point, module.PIVOT, module.SCALE) for name, point in scene.markers.items()}
    return image, markers


def marker_lit(image: np.ndarray, point: list[float]) -> int:
    """1 se há pixel aceso à vista perto do ponto; 0 se o corpo o esconde."""
    x, y = int(point[0]), int(point[1])
    patch = image[max(y - 2, 0):y + 3, max(x - 2, 0):x + 3]
    glow = np.array([color for ramp in LIGHT_RAMPS for color in RAMPS[ramp]], dtype=np.uint8)
    seen = (patch[:, :, None, :3] == glow[None, None]).all(-1).any(-1) & (patch[..., 3] > 0)
    return int(seen.any())


def _append_markers(path: Path, markers: dict[str, list]) -> None:
    """Junta os marcadores ao JSON, uma linha por marcador (são muitos números)."""
    lines = ",\n".join(f'\t\t"{name}": {json.dumps(grid, separators=(",", ":"))}' for name, grid in markers.items())
    text = path.read_text(encoding="utf-8").rstrip().removesuffix("}").rstrip()
    path.write_text(f'{text},\n\t"markers": {{\n{lines}\n\t}}\n}}\n', encoding="utf-8")


def build(module_name: str, out_png: Path, out_json: Path, only: list[str] | None = None) -> np.ndarray:
    module = importlib.import_module(module_name)
    animations = {name: spec for name, spec in module.ANIMATIONS.items() if not only or name in only}
    meta, columns = sheet_layout(animations)
    width, height = module.FRAME_SIZE
    jobs = [(module_name, name, frame, direction)
            for direction in range(DIRECTIONS)
            for name, spec in animations.items()
            for frame in range(spec["frames"])]
    with Pool() as pool:
        frames = pool.map(_render_frame, jobs, chunksize=4)
    sheet = np.zeros((height * DIRECTIONS, width * columns, 4), dtype=np.uint8)
    # Marcadores: nome -> [direção][coluna] -> [x, y] em pixels do quadro.
    markers: dict[str, list] = {}
    for index, (image, points) in enumerate(frames):
        row, column = divmod(index, columns)
        sheet[row * height:(row + 1) * height, column * width:(column + 1) * width] = image
        for name, point in points.items():
            grid = markers.setdefault(name, [[[0, 0]] * columns for _ in range(DIRECTIONS)])
            # Pontos de luz levam um terceiro valor: se a chama aparece no quadro.
            grid[row][column] = point + [marker_lit(image, point)] if name in LIGHT_MARKERS else point
    save_png(sheet, out_png)
    save_json({
        "frame": [width, height],
        "pivot": list(module.PIVOT),
        "directions": DIRECTIONS,
        "columns": columns,
        "animations": meta,
    }, out_json)
    if markers:
        _append_markers(out_json, markers)
    return sheet
