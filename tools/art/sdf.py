"""Renderizador de personagens: formas 3D simples -> pixel art em 8 direções.

O personagem é montado com cápsulas e elipsoides (ver rig.py), iluminado do
alto à esquerda e reduzido a poucos tons por material, com contorno escuro.
É o mesmo truque dos sprites pré-renderizados dos ARPGs clássicos, só que em
resolução de pixel art: as 8 direções e todas as poses saem coerentes.

Espaço da câmera: X = direita da tela, Y = profundidade (para a câmera),
Z = para cima. Projeção dimétrica 2:1: tela_x = X, tela_y = Y/2 - Z*0.866.
"""
from __future__ import annotations

from contextlib import contextmanager
from dataclasses import dataclass, field

import numpy as np

from common import OUTLINE, RAMPS

VIEW_DIR = np.array([0.0, -0.8660254, -0.5])      # da câmera para a cena
SCREEN_UP = np.array([0.0, -0.5, 0.8660254])
LIGHT = np.array([-0.5, 0.42, 0.76])
LIGHT = LIGHT / np.linalg.norm(LIGHT)
#: Meio-vetor entre a luz e a câmera: onde o metal brilha.
HALF = LIGHT - VIEW_DIR
HALF = HALF / np.linalg.norm(HALF)
SPECULAR_AT = 0.9
#: Luz de recorte fria, vinda de trás à direita: desenha a silhueta do lado
#: da sombra (só nos sprites que pedem, ver ``render(rim=True)``).
RIM = np.array([0.78, -0.45, 0.42])
RIM = RIM / np.linalg.norm(RIM)
SUPERSAMPLE = 3
#: Lado do ladrilho de tela (em unidades) usado para separar as formas por região.
TILE = 6.0
#: Limiares de luz difusa -> desvio de tom.
SHADE_STEPS = ((-0.15, -2), (0.2, -1), (0.55, 0), (0.82, 1))


@dataclass
class Scene:
    """Lista de formas com material. Coordenadas já no espaço da câmera."""
    seg_a: list = field(default_factory=list)
    seg_b: list = field(default_factory=list)
    seg_ra: list = field(default_factory=list)
    seg_rb: list = field(default_factory=list)
    seg_info: list = field(default_factory=list)
    ell_c: list = field(default_factory=list)
    ell_r: list = field(default_factory=list)
    ell_info: list = field(default_factory=list)
    slab_a: list = field(default_factory=list)
    slab_b: list = field(default_factory=list)
    slab_u: list = field(default_factory=list)
    slab_wa: list = field(default_factory=list)
    slab_wb: list = field(default_factory=list)
    slab_t: list = field(default_factory=list)
    slab_info: list = field(default_factory=list)
    #: União suave: formas do mesmo grupo se fundem como músculo e junta, em
    #: vez de se cruzarem como bolas. Grupo 0 = união seca.
    seg_group: list = field(default_factory=list)
    ell_group: list = field(default_factory=list)
    slab_group: list = field(default_factory=list)
    group_k: dict = field(default_factory=dict)
    _group: int = 0
    #: Pontos nomeados do quadro (ponta da arma, lanterna...), no espaço da
    #: câmera. Vão para o JSON da folha já em pixels (ver sheet.py).
    markers: dict = field(default_factory=dict)
    #: Corta tudo abaixo do chão (inimigo saindo da terra).
    clip_ground: bool = False

    def capsule(self, a, b, radius_a: float, radius_b: float | None = None, material: str = "cloak",
                tone: int = 0, emissive: bool = False, priority: bool = False, metal: bool = False) -> None:
        self.seg_a.append(np.asarray(a, dtype=np.float64))
        self.seg_b.append(np.asarray(b, dtype=np.float64))
        self.seg_ra.append(radius_a)
        self.seg_rb.append(radius_a if radius_b is None else radius_b)
        self.seg_info.append((material, tone, emissive, priority, metal))
        self.seg_group.append(self._group)

    def sphere(self, center, radius: float, material: str = "cloak", tone: int = 0,
               emissive: bool = False, priority: bool = False, metal: bool = False) -> None:
        self.capsule(center, center, radius, radius, material, tone, emissive, priority, metal)

    def ellipsoid(self, center, radii, material: str = "cloak", tone: int = 0) -> None:
        self.ell_c.append(np.asarray(center, dtype=np.float64))
        self.ell_r.append(np.asarray(radii, dtype=np.float64))
        self.ell_info.append((material, tone, False, False, False))
        self.ell_group.append(self._group)

    def slab(self, a, b, across, width_a: float, width_b: float | None = None, thickness: float = 0.6,
             material: str = "cloak", tone: int = 0, emissive: bool = False, priority: bool = False,
             metal: bool = False) -> None:
        """Placa achatada de ``a`` a ``b``: meia-largura ``width_*`` na direção
        ``across`` e espessura arredondada. Serve para capa, lâmina e chapas."""
        a, b = np.asarray(a, dtype=np.float64), np.asarray(b, dtype=np.float64)
        axis = b - a
        across = np.asarray(across, dtype=np.float64)
        across = across - axis * float(across @ axis) / max(float(axis @ axis), 1e-9)
        self.slab_a.append(a)
        self.slab_b.append(b)
        self.slab_u.append(across / max(float(np.linalg.norm(across)), 1e-9))
        self.slab_wa.append(width_a)
        self.slab_wb.append(width_a if width_b is None else width_b)
        self.slab_t.append(thickness)
        self.slab_info.append((material, tone, emissive, priority, metal))
        self.slab_group.append(self._group)

    @contextmanager
    def blended(self, smoothness: float = 0.8):
        """As formas criadas dentro do bloco se fundem umas nas outras.
        ``smoothness`` é o raio do filete entre elas, em unidades."""
        previous = self._group
        self._group = len(self.group_k) + 1
        self.group_k[self._group] = smoothness
        try:
            yield
        finally:
            self._group = previous

    def mark(self, name: str, point) -> None:
        self.markers[name] = np.asarray(point, dtype=np.float64)

    def info(self) -> list:
        return self.seg_info + self.ell_info + self.slab_info

    def shape_bounds(self, margin: float = 1.6) -> np.ndarray:
        """Caixa em tela (x0, x1, y0, y1, em unidades) de cada forma, na ordem
        de ``info()``. A folga cobre o contorno e o filete das uniões suaves."""
        boxes = []

        def box(points: list, reach: float) -> None:
            points = np.array(points)
            sx, sy = points[:, 0], -(points @ SCREEN_UP)
            boxes.append((sx.min() - reach, sx.max() + reach, sy.min() - reach, sy.max() + reach))

        for a, b, ra, rb in zip(self.seg_a, self.seg_b, self.seg_ra, self.seg_rb):
            box([a, b], max(ra, rb) + margin)
        for c, r in zip(self.ell_c, self.ell_r):
            box([c], float(np.max(r)) + margin)
        for a, b, wa, wb, t in zip(self.slab_a, self.slab_b, self.slab_wa, self.slab_wb, self.slab_t):
            box([a, b], max(wa, wb) + t + margin)
        return np.array(boxes)

    def bounds(self) -> tuple[float, float, float, float]:
        """Caixa em tela (x0, x1, y0, y1, em unidades) que contém todas as formas."""
        boxes = self.shape_bounds(1.0)
        return boxes[:, 0].min(), boxes[:, 1].max(), boxes[:, 2].min(), boxes[:, 3].max()

    def subset(self, keep: np.ndarray) -> "Scene":
        """Cena só com as formas de índice ``keep`` (na ordem de ``info()``):
        o renderizador marcha cada pedaço da tela contra as formas que passam nele."""
        part = Scene(clip_ground=self.clip_ground, group_k=self.group_k)
        segs, ells = len(self.seg_a), len(self.ell_c)
        for index in keep:
            if index < segs:
                for name in ("seg_a", "seg_b", "seg_ra", "seg_rb", "seg_info", "seg_group"):
                    getattr(part, name).append(getattr(self, name)[index])
            elif index < segs + ells:
                for name in ("ell_c", "ell_r", "ell_info", "ell_group"):
                    getattr(part, name).append(getattr(self, name)[index - segs])
            else:
                for name in ("slab_a", "slab_b", "slab_u", "slab_wa", "slab_wb", "slab_t", "slab_info", "slab_group"):
                    getattr(part, name).append(getattr(self, name)[index - segs - ells])
        return part

    def distance(self, points: np.ndarray) -> tuple[np.ndarray, np.ndarray]:
        """Distância até a forma mais próxima e o índice dela, por ponto."""
        parts = []
        if self.seg_a:
            a, b = np.array(self.seg_a), np.array(self.seg_b)
            ra, rb = np.array(self.seg_ra), np.array(self.seg_rb)
            pa = points[:, None, :] - a[None]
            ba = b - a
            t = np.clip((pa * ba[None]).sum(-1) / np.maximum((ba * ba).sum(-1), 1e-9)[None], 0.0, 1.0)
            gap = pa - ba[None] * t[..., None]
            parts.append(np.sqrt((gap * gap).sum(-1)) - (ra[None] + (rb - ra)[None] * t))
        if self.ell_c:
            c, r = np.array(self.ell_c), np.array(self.ell_r)
            q = (points[:, None, :] - c[None]) / r[None]
            parts.append((np.sqrt((q * q).sum(-1)) - 1.0) * r.min(-1)[None])
        if self.slab_a:
            a, b, u = np.array(self.slab_a), np.array(self.slab_b), np.array(self.slab_u)
            wa, wb, th = np.array(self.slab_wa), np.array(self.slab_wb), np.array(self.slab_t)
            pa = points[:, None, :] - a[None]
            ba = b - a
            t = np.clip((pa * ba[None]).sum(-1) / np.maximum((ba * ba).sum(-1), 1e-9)[None], 0.0, 1.0)
            half = wa[None] + (wb - wa)[None] * t
            s = np.clip((pa * u[None]).sum(-1), -half, half)
            gap = pa - ba[None] * t[..., None] - u[None] * s[..., None]
            parts.append(np.sqrt((gap * gap).sum(-1)) - th[None])
        all_d = np.concatenate(parts, axis=1)
        if self.group_k:
            groups = np.array(self.seg_group + self.ell_group + self.slab_group)
            for group, k in self.group_k.items():
                members = np.nonzero(groups == group)[0]
                if len(members) < 2:
                    continue
                raw = all_d[:, members]
                low = raw.min(axis=1)
                # Mínimo suave (log-soma-exp), estável: sempre <= o mínimo seco.
                fused = low - k * np.log(np.exp(-(raw - low[:, None]) / k).sum(axis=1))
                all_d[:, members] = raw + (fused - low)[:, None]
        nearest = all_d.argmin(axis=1)
        d = all_d[np.arange(len(points)), nearest]
        if self.clip_ground:
            d = np.maximum(d, -points[:, 2])
        return d, nearest


def project(point: np.ndarray, pivot: tuple[int, int], scale: float = 1.0) -> list[float]:
    """Pixel do quadro (x, y) onde cai um ponto do espaço da câmera."""
    return [round(pivot[0] + scale * float(point[0]), 1), round(pivot[1] - scale * float(point @ SCREEN_UP), 1)]


def render(scene: Scene, size: tuple[int, int], pivot: tuple[int, int], scale: float = 1.0,
           rim: bool = False, dramatic: bool = False) -> np.ndarray:
    """Renderiza a cena num quadro RGBA. ``pivot`` é o pixel do ponto de chão (0, 0, 0).

    ``rim`` liga a luz de recorte na borda do lado da sombra; ``dramatic``
    abre o contraste (sombra mais funda, luz mais alta)."""
    width, height = size
    ss = SUPERSAMPLE
    py, px = np.mgrid[0:height * ss, 0:width * ss]
    sx = ((px + 0.5) / ss - pivot[0]) / scale
    sy = ((py + 0.5) / ss - pivot[1]) / scale
    origin = sx.reshape(-1, 1) * np.array([1.0, 0, 0]) - sy.reshape(-1, 1) * SCREEN_UP - VIEW_DIR * 70.0
    count = origin.shape[0]
    travel = np.zeros(count)
    hit = np.zeros(count, dtype=bool)
    shape_id = np.zeros(count, dtype=np.int64)
    info = scene.info()
    diffuse = np.zeros(count)
    specular = np.zeros(count)
    rim_light = np.zeros(count)
    # Raios paralelos: cada um só pode tocar as formas cuja caixa em tela o
    # contém. A tela é cortada em ladrilhos e cada ladrilho marcha só contra
    # as formas que passam por ele.
    boxes = scene.shape_bounds()
    flat_x, flat_y = sx.reshape(-1), sy.reshape(-1)
    x0, y0 = boxes[:, 0].min(), boxes[:, 2].min()
    tile_x = np.floor((flat_x - x0) / TILE).astype(np.int64)
    tile_y = np.floor((flat_y - y0) / TILE).astype(np.int64)
    inside = (flat_x >= x0) & (flat_x <= boxes[:, 1].max()) & (flat_y >= y0) & (flat_y <= boxes[:, 3].max())
    for ty in range(int(tile_y[inside].max()) + 1 if inside.any() else 0):
        for tx in range(int(tile_x[inside].max()) + 1):
            left, top = x0 + tx * TILE, y0 + ty * TILE
            keep = np.nonzero((boxes[:, 0] <= left + TILE) & (boxes[:, 1] >= left)
                              & (boxes[:, 2] <= top + TILE) & (boxes[:, 3] >= top))[0]
            if len(keep) == 0:
                continue
            rays = np.nonzero(inside & (tile_x == tx) & (tile_y == ty))[0]
            part = scene.subset(keep)
            active = rays
            for _ in range(56):
                if len(active) == 0:
                    break
                points = origin[active] + travel[active, None] * VIEW_DIR
                d, nearest = part.distance(points)
                done = d < 0.06
                hit[active[done]] = True
                shape_id[active[done]] = keep[nearest[done]]
                travel[active] += np.maximum(d, 0.03) * 0.85
                active = active[~done & (travel[active] < 150.0)]
            hits = rays[hit[rays]]
            if len(hits) == 0:
                continue
            points = origin[hits] + travel[hits, None] * VIEW_DIR
            eps = 0.25
            normal = np.zeros((len(hits), 3))
            for axis in range(3):
                offset = np.zeros(3)
                offset[axis] = eps
                normal[:, axis] = part.distance(points + offset)[0] - part.distance(points - offset)[0]
            normal /= np.maximum(np.linalg.norm(normal, axis=1, keepdims=True), 1e-9)
            diffuse[hits] = normal @ LIGHT
            specular[hits] = normal @ HALF
            rim_light[hits] = normal @ RIM

    # --- Redução: de 3x3 amostras para 1 pixel -----------------------------------
    def blocks(values: np.ndarray) -> np.ndarray:
        return values.reshape(height, ss, width, ss).transpose(0, 2, 1, 3).reshape(height, width, ss * ss)

    hit_b = blocks(hit)
    shape_b = blocks(shape_id)
    diffuse_b = blocks(diffuse)
    depth_b = blocks(np.where(hit, travel, 1e9))
    votes = np.zeros((height, width, len(info)), dtype=np.int32)
    for index in range(len(info)):
        weight = 3 if info[index][3] else 1  # formas finas (lâmina, olhos) pesam mais
        votes[..., index] = (hit_b & (shape_b == index)).sum(-1) * weight
    winner = votes.argmax(-1)
    covered = hit_b.sum(-1) >= (ss * ss) // 2
    covered |= (votes.max(-1) >= 6) & np.array([entry[3] for entry in info])[winner]
    same = hit_b & (shape_b == winner[..., None])
    light = (diffuse_b * same).sum(-1) / np.maximum(same.sum(-1), 1)
    count_same = np.maximum(same.sum(-1), 1)
    shine = (blocks(specular) * same).sum(-1) / count_same
    back = (blocks(rim_light) * same).sum(-1) / count_same
    depth = depth_b.min(-1)

    image = np.zeros((height, width, 4), dtype=np.uint8)
    tone_shift = np.full((height, width), 2)
    for threshold, shift in reversed(SHADE_STEPS):
        tone_shift = np.where(light < threshold, shift, tone_shift)
    # Separação: pixel logo atrás de algo mais próximo fica um tom mais escuro.
    padded = np.pad(depth, 1, constant_values=1e9)
    nearer = np.minimum.reduce([padded[:-2, 1:-1], padded[2:, 1:-1], padded[1:-1, :-2], padded[1:-1, 2:]])
    tone_shift = tone_shift - (depth - nearer > 2.2 / max(scale, 1e-6))
    if dramatic:
        # Degrau fundo (braço na frente do tronco): linha interna mais marcada.
        tone_shift = tone_shift - (depth - nearer > 5.0 / max(scale, 1e-6))
    if dramatic:
        tone_shift = np.where(tone_shift <= -2, -3, np.where(tone_shift >= 2, 3, tone_shift))
    metal = np.array([entry[4] for entry in info])[winner]
    tone_shift = tone_shift + 2 * (metal & (shine > SPECULAR_AT)) + (metal & (shine > 0.975))
    if rim:
        # Borda da silhueta virada para a luz de trás ganha um filete claro.
        empty = np.pad(~covered, 1, constant_values=True)
        edge = empty[1:-1, 2:] | empty[:-2, 2:] | (empty[:-2, 1:-1] & (back > 0.55))
        tone_shift = np.where(edge & (back > 0.3) & (tone_shift < 1), np.maximum(tone_shift, -1) + 2, tone_shift)
    for index, (material, tone, emissive, _, _) in enumerate(info):
        mask = covered & (winner == index)
        if not mask.any():
            continue
        ramp = np.array(RAMPS[material], dtype=np.uint8)
        levels = np.full((height, width), 4 + tone) if emissive else 3 + tone + tone_shift
        image[mask, :3] = ramp[np.clip(levels, 0, len(ramp) - 1)[mask]]
        image[mask, 3] = 255
    return add_outline(image)


def add_outline(image: np.ndarray) -> np.ndarray:
    solid = image[..., 3] > 0
    padded = np.pad(solid, 1)
    near = padded[:-2, 1:-1] | padded[2:, 1:-1] | padded[1:-1, :-2] | padded[1:-1, 2:]
    out = image.copy()
    out[near & ~solid] = (*OUTLINE, 255)
    return out
