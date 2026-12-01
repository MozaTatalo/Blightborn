"""Renderizador de voxels para cenário (props), em duas vistas.

Um modelo é uma grade 3D ``mat[u, v, z]``: ``u`` é a largura, ``v`` a
profundidade (cresce para perto da câmera) e ``z`` a altura.

- ``render_front`` (a vista do jogo): visão lateral. Vê-se a face da frente
  (``v+``) inteira e o topo achatado pela metade, como o chão do palco.
  1 voxel = 1 px de largura e de altura.
- ``render`` (legado): isométrico 2:1, da época da câmera isométrica.

A luz vem do alto à esquerda: topo claro, frente média, borda direita
escura. Textura (tijolo, veio da madeira) é um desvio de tom por face.
"""
from __future__ import annotations

import numpy as np

from common import RAMPS

TOP, LEFT, RIGHT = 0, 1, 2
#: Tom base por face (índice na rampa do material).
FACE_TONE = (4, 3, 1)


class VoxelModel:
    def __init__(self, size_u: int, size_v: int, size_z: int) -> None:
        self.size = (size_u, size_v, size_z)
        self.mat = np.zeros(self.size, dtype=np.uint8)
        #: Desvio de tom por face: tone[face, u, v, z].
        self.tone = np.zeros((3, *self.size), dtype=np.int8)
        self.materials: list[str] = [""]  # índice 0 = vazio
        #: Materiais que brilham: ignoram o sombreamento por face.
        self.emissive: set[int] = set()

    def material(self, name: str, emissive: bool = False) -> int:
        if name not in self.materials:
            self.materials.append(name)
        index = self.materials.index(name)
        if emissive:
            self.emissive.add(index)
        return index

    # --- Construção ---------------------------------------------------------

    def box(self, u0: int, v0: int, z0: int, u1: int, v1: int, z1: int, name: str, tone: int = 0) -> None:
        """Preenche [u0, u1) x [v0, v1) x [z0, z1)."""
        u0, v0, z0 = max(u0, 0), max(v0, 0), max(z0, 0)
        self.mat[u0:u1, v0:v1, z0:z1] = self.material(name)
        self.tone[:, u0:u1, v0:v1, z0:z1] = tone

    def carve(self, u0: int, v0: int, z0: int, u1: int, v1: int, z1: int) -> None:
        self.mat[max(u0, 0):u1, max(v0, 0):v1, max(z0, 0):z1] = 0

    def fill(self, mask: np.ndarray, name: str, tone: int | np.ndarray = 0, emissive: bool = False) -> None:
        """Preenche onde ``mask`` (mesmo formato da grade) é verdadeiro."""
        self.mat[mask] = self.material(name, emissive)
        tone_array = np.broadcast_to(np.asarray(tone, dtype=np.int8), self.size)
        for face in range(3):
            self.tone[face][mask] = tone_array[mask]

    def grid(self) -> tuple[np.ndarray, np.ndarray, np.ndarray]:
        """Coordenadas do centro de cada voxel, prontas para montar máscaras."""
        u, v, z = np.meshgrid(*(np.arange(n) + 0.5 for n in self.size), indexing="ij")
        return u, v, z

    def add_tone(self, face: int, delta: np.ndarray) -> None:
        self.tone[face] = np.clip(self.tone[face].astype(np.int16) + delta, -6, 6).astype(np.int8)

    def scaled(self, factor: int) -> "VoxelModel":
        """Cópia com cada voxel repetido ``factor`` vezes nos três eixos."""
        if factor == 1:
            return self
        out = VoxelModel(*(n * factor for n in self.size))
        out.materials = list(self.materials)
        out.emissive = set(self.emissive)
        mat, tone = self.mat, self.tone
        for axis in range(3):
            mat = np.repeat(mat, factor, axis=axis)
            tone = np.repeat(tone, factor, axis=axis + 1)
        out.mat, out.tone = mat, tone
        return out

    # --- Visão lateral ----------------------------------------------------------

    def anchor_front(self, u: float, v: float) -> tuple[int, int]:
        """Pixel da imagem (visão lateral) onde cai o ponto de chão (u, v, 0)."""
        return int(round(u)) + 1, self.size[2] + int(v) // 2 + 1

    def render_front(self, ground_shadow: bool = True) -> np.ndarray:
        """Visão lateral: frente inteira, topo achatado (2 voxels de fundo = 1 px)."""
        size_u, size_v, size_z = self.size
        width = size_u + 2
        height = size_z + size_v // 2 + 4
        image = np.zeros((height, width, 4), dtype=np.uint8)
        mat, tone = self.mat, self.tone
        solid = np.pad(mat > 0, 1)

        def is_solid(u: int, v: int, z: int) -> bool:
            return bool(solid[u + 1, v + 1, z + 1]) if -1 <= u <= size_u and -1 <= v <= size_v and -1 <= z <= size_z else False

        if ground_shadow:
            footprint = mat[:, :, : max(2, size_z // 6)].any(axis=2)
            us, vs = np.nonzero(footprint)
            for reach, alpha in ((4, 45), (2, 80), (1, 115)):
                for u, v in zip(us, vs):
                    for du, dv in ((reach, 0), (0, reach), (reach, reach)):
                        x, y = u + du + 1, size_z + (v + dv) // 2 + 1
                        if 0 <= y < height and 0 <= x < width and image[y, x, 3] < alpha:
                            image[y, x] = (0, 0, 0, alpha)

        us, vs, zs = np.nonzero(mat)
        order = np.lexsort((zs, vs))  # de trás para a frente, de baixo para cima
        for index in order:
            u, v, z = int(us[index]), int(vs[index]), int(zs[index])
            show_top = not is_solid(u, v, z + 1)
            show_front = not is_solid(u, v + 1, z)
            if not (show_top or show_front):
                continue
            material = int(mat[u, v, z])
            ramp = RAMPS[self.materials[material]]
            glow = material in self.emissive
            x = u + 1
            y = size_z - z + v // 2

            def put(py: int, face: int, base: int, extra: int) -> None:
                level = (4 if glow else base) + int(tone[face, u, v, z]) + (0 if glow else extra)
                image[py, x] = (*ramp[max(0, min(len(ramp) - 1, level))], 255)

            if show_front:
                extra = 0
                # Volume: borda esquerda pega luz, borda direita cai na sombra.
                if not is_solid(u - 1, v, z) or not is_solid(u - 2, v, z):
                    extra += 1
                elif not is_solid(u + 1, v, z) or not is_solid(u + 2, v, z) or not is_solid(u + 3, v, z):
                    extra -= 1
                # Sombra de contato no chão e debaixo de saliências.
                if z <= 1:
                    extra -= 1
                if is_solid(u, v + 1, z + 1) or is_solid(u, v + 2, z + 2):
                    extra -= 1
                put(y + 1, LEFT, 3, extra)
            if show_top:
                extra = 0
                if is_solid(u, v - 1, z + 1) or is_solid(u - 1, v, z + 1):
                    extra -= 1  # algo mais alto logo atrás escurece o topo
                elif not is_solid(u, v + 1, z):
                    extra += 1  # aresta da frente iluminada
                put(y, TOP, 4, extra)
        return image

    # --- Isométrico (legado) -----------------------------------------------------

    def anchor(self, u: float, v: float) -> tuple[int, int]:
        """Pixel da imagem onde cai o ponto de chão (u, v, 0)."""
        _, size_v, size_z = self.size
        return int(round(u - v + size_v)) + 1, int(round((u + v) / 2 + size_z)) + 1

    def render(self, ground_shadow: bool = True) -> np.ndarray:
        size_u, size_v, size_z = self.size
        width = size_u + size_v + 2
        height = (size_u + size_v) // 2 + size_z + 4
        image = np.zeros((height, width, 4), dtype=np.uint8)
        mat, tone = self.mat, self.tone
        solid = np.pad(mat > 0, 1)

        def is_solid(u: int, v: int, z: int) -> bool:
            return bool(solid[u + 1, v + 1, z + 1])

        if ground_shadow:
            self._draw_contact_shadow(image)

        us, vs, zs = np.nonzero(mat)
        order = np.lexsort((zs, us + vs))
        for index in order:
            u, v, z = int(us[index]), int(vs[index]), int(zs[index])
            show_top = not is_solid(u, v, z + 1)
            show_left = not is_solid(u, v + 1, z)
            show_right = not is_solid(u + 1, v, z)
            if not (show_top or show_left or show_right):
                continue
            material = int(mat[u, v, z])
            ramp = RAMPS[self.materials[material]]
            glow = material in self.emissive
            x = u - v + size_v
            y = (u + v) // 2 - z + size_z

            def put(px: int, py: int, face: int, extra: int) -> None:
                base = 4 if glow else FACE_TONE[face]
                level = base + int(tone[face, u, v, z]) + (0 if glow else extra)
                color = ramp[max(0, min(len(ramp) - 1, level))]
                image[py, px] = (*color, 255)

            if show_left or show_right:
                # Sombra de contato perto do chão e debaixo de saliências.
                shade = -1 if z == 0 else 0
                if is_solid(u, v + 1, z + 1) or is_solid(u + 1, v, z + 1):
                    shade -= 1
                put(x, y + 1, LEFT, shade)
                put(x + 1, y + 1, RIGHT, shade)
            if show_top:
                extra = 0
                # Oclusão: algo mais alto logo atrás escurece o topo.
                if is_solid(u - 1, v, z + 1) or is_solid(u, v - 1, z + 1):
                    extra -= 1
                # Aresta da frente iluminada.
                elif not is_solid(u + 1, v, z) or not is_solid(u, v + 1, z):
                    extra += 1
                put(x, y, TOP, extra)
                put(x + 1, y, TOP, extra)
        return image

    def _draw_contact_shadow(self, image: np.ndarray) -> None:
        """Sombra suave no chão, na frente e à direita da base (luz do alto à esquerda)."""
        size_u, size_v, size_z = self.size
        footprint = self.mat[:, :, : max(2, size_z // 6)].any(axis=2)
        us, vs = np.nonzero(footprint)
        for reach, alpha in ((3, 50), (2, 80), (1, 115)):
            for u, v in zip(us, vs):
                for du, dv in ((reach, 0), (0, reach), (reach, reach // 2)):
                    x = (u + du) - (v + dv) + size_v
                    y = ((u + du) + (v + dv)) // 2 + size_z + 1
                    if 0 <= y < image.shape[0] and 0 <= x + 1 < image.shape[1]:
                        for px in (x, x + 1):
                            if image[y, px, 3] < alpha:
                                image[y, px] = (0, 0, 0, alpha)


# --- Máscaras de formas ---------------------------------------------------------

def cylinder(grid: tuple[np.ndarray, np.ndarray, np.ndarray], cu: float, cv: float, radius: float, z0: float, z1: float) -> np.ndarray:
    u, v, z = grid
    return ((u - cu) ** 2 + (v - cv) ** 2 <= radius ** 2) & (z >= z0) & (z < z1)


def ellipsoid(grid: tuple[np.ndarray, np.ndarray, np.ndarray], center: tuple[float, float, float], radii: tuple[float, float, float]) -> np.ndarray:
    u, v, z = grid
    return ((u - center[0]) / radii[0]) ** 2 + ((v - center[1]) / radii[1]) ** 2 + ((z - center[2]) / radii[2]) ** 2 <= 1.0


def capsule(grid: tuple[np.ndarray, np.ndarray, np.ndarray], a: tuple[float, float, float], b: tuple[float, float, float], radius_a: float, radius_b: float | None = None) -> np.ndarray:
    """Segmento grosso de ``a`` a ``b``; o raio pode afinar até ``radius_b``."""
    u, v, z = grid
    radius_b = radius_a if radius_b is None else radius_b
    pa = np.stack([u - a[0], v - a[1], z - a[2]])
    ba = np.array([b[0] - a[0], b[1] - a[1], b[2] - a[2]], dtype=np.float64)
    t = np.clip(np.tensordot(ba, pa, axes=1) / max(float(ba @ ba), 1e-6), 0.0, 1.0)
    distance = np.sqrt(((pa - ba[:, None, None, None] * t) ** 2).sum(axis=0))
    return distance <= radius_a + (radius_b - radius_a) * t
