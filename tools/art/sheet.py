"""Monta a folha de sprites de um personagem: linhas = 8 direções, colunas =
quadros de todas as animações em sequência. Grava o PNG e o JSON de metadados
(tamanho do quadro, pivô e onde começa cada animação).
"""
from __future__ import annotations

import importlib
from multiprocessing import Pool
from pathlib import Path

import numpy as np

import sdf
from common import save_json, save_png
from rig import sheet_layout

DIRECTIONS = 8


def _render_frame(job: tuple[str, str, int, int]) -> np.ndarray:
    module_name, animation, frame, direction = job
    module = importlib.import_module(module_name)
    scene = module.frame_scene(animation, frame, direction)
    return sdf.render(scene, module.FRAME_SIZE, module.PIVOT, module.SCALE)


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
    for index, image in enumerate(frames):
        row, column = divmod(index, columns)
        sheet[row * height:(row + 1) * height, column * width:(column + 1) * width] = image
    save_png(sheet, out_png)
    save_json({
        "frame": [width, height],
        "pivot": list(module.PIVOT),
        "directions": DIRECTIONS,
        "columns": columns,
        "animations": meta,
    }, out_json)
    return sheet
