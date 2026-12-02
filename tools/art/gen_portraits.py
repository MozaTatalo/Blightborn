"""Gera os retratos provisórios (assets/portraits/<id>.png, 64x64).

Cada retrato é um close do próprio sprite: a mesma cena 3D do personagem,
quase de frente, inclinada para trás para o rosto aparecer debaixo do capuz
ou do chapéu, com zoom na cabeça. Servem para ocupar o lugar até os retratos
definitivos chegarem: basta trocar o PNG por outro com o mesmo nome.

Rodar este script SOBRESCREVE os retratos. Não está no build_all.py de
propósito, para não apagar um retrato definitivo sem querer.
"""
from __future__ import annotations

import importlib

import numpy as np

import sdf
from common import ASSETS, save_png

SIZE = 64
#: id do retrato -> módulo gerador do personagem.
CHARACTERS = {
    "wanderer": "gen_hero",
    "penitent": "gen_penitent",
    "husk": "gen_husk",
    "collector": "gen_collector",
}
#: Para onde o personagem olha no retrato: 90 = de frente; menos = três quartos.
FACING_DEG = 68.0
#: Quanto o corpo tomba para trás (graus) para mostrar o rosto à câmera alta.
TILT_DEG = 24.0


class PortraitPlacer:
    """Como o ``rig.Placer``, mas vira o personagem para a câmera e o inclina para trás."""

    def __init__(self, facing_deg: float = FACING_DEG, tilt_deg: float = TILT_DEG) -> None:
        angle = np.radians(facing_deg)
        self.forward = np.array([np.cos(angle), np.sin(angle), 0.0])
        self.left = np.array([self.forward[1], -self.forward[0], 0.0])
        self._cos, self._sin = np.cos(np.radians(tilt_deg)), np.sin(np.radians(tilt_deg))

    def __call__(self, local: np.ndarray) -> np.ndarray:
        x, y, z = self.left * local[0] + self.forward * local[1] + np.array([0.0, 0.0, 1.0]) * local[2]
        return np.array([x, y * self._cos - z * self._sin, y * self._sin + z * self._cos])


def portrait(module_name: str) -> np.ndarray:
    module = importlib.import_module(module_name)
    framing = getattr(module, "PORTRAIT", {})
    scale = framing.get("scale", 4.0)
    offset = framing.get("offset", (0, 0))
    scene = module.build_scene(framing.get("animation", "idle"), 0, PortraitPlacer(tilt_deg=framing.get("tilt", TILT_DEG)))
    head = scene.markers["head"]
    # Pivô que põe a cabeça no centro do quadro (mais o desvio pedido).
    at = sdf.project(head, (0, 0), scale)
    pivot = (SIZE / 2 - at[0] + offset[0], SIZE / 2 - at[1] + offset[1])
    return sdf.render(scene, (SIZE, SIZE), pivot, scale, getattr(module, "RIM_LIGHT", False),
                      getattr(module, "DRAMATIC", False))


def main() -> None:
    print("Retratos provisórios:")
    for name, module_name in CHARACTERS.items():
        save_png(portrait(module_name), ASSETS / "portraits" / f"{name}.png")


if __name__ == "__main__":
    main()
