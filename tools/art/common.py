"""Base comum dos geradores de arte do Blightborn: paleta, ruído e utilitários.

Tudo aqui é determinístico (sementes fixas): rodar de novo gera os mesmos PNGs.
"""
from __future__ import annotations

import json
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
ASSETS = ROOT / "assets"

TILE_W, TILE_H = 64, 32
#: Unidades de chão (cartesianas) por tile. 1 unidade = 1 px na vertical da tela.
TILE_UNITS = 32


def hex_ramp(*codes: str) -> list[tuple[int, int, int]]:
    return [tuple(int(c[i:i + 2], 16) for i in (1, 3, 5)) for c in codes]


#: Rampas de cor, da sombra para a luz. Paleta única do jogo: dessaturada e fria,
#: com poucos acentos quentes (sangue, fogo) e o verde-doente da praga.
RAMPS: dict[str, list[tuple[int, int, int]]] = {
    "stone": hex_ramp("#1a191d", "#29272c", "#3a373b", "#4d494b", "#625d5b", "#7c7670", "#989187"),
    "stone_warm": hex_ramp("#1c1917", "#2c2723", "#3e3731", "#514840", "#665b50", "#807363", "#9b8d79"),
    "stone_dark": hex_ramp("#121116", "#1c1b21", "#28262c", "#353238", "#444045", "#555055", "#6a6466"),
    "dirt": hex_ramp("#15110e", "#201914", "#2c221a", "#3a2e22", "#4a3b2b", "#5c4a36", "#705c44"),
    "moss": hex_ramp("#141a11", "#1e2817", "#2b371f", "#3b4a28", "#4f6034", "#667a43", "#839857"),
    "grass_dead": hex_ramp("#1d1a10", "#2c2716", "#3e371e", "#544a28", "#6b5f33", "#857742", "#a39356"),
    "wood": hex_ramp("#16100c", "#231912", "#33241a", "#463324", "#5a4430", "#72583e", "#8d7050"),
    "bone": hex_ramp("#3a352c", "#575042", "#766d5a", "#958b73", "#b3a98d", "#d0c7aa", "#e6dfc8"),
    "blood": hex_ramp("#1c0808", "#2b0b0b", "#3d0f0f", "#521313", "#691a17", "#82241d", "#9c3226"),
    "blight": hex_ramp("#110c16", "#1b1222", "#28192f", "#371f3c", "#492748", "#5e3156", "#763f66"),
    "pustule": hex_ramp("#2c3312", "#454f18", "#63701f", "#869429", "#aab83a", "#cddb5a", "#ecf58c"),
    "steel": hex_ramp("#1c1e25", "#2d3039", "#444853", "#646a76", "#8b929c", "#b7bdc4", "#e3e7ea"),
    "iron": hex_ramp("#121215", "#1c1c20", "#29292e", "#38383d", "#4a4a4f", "#5f5f63", "#77777a"),
    "cloak": hex_ramp("#0e0c12", "#18151d", "#24202a", "#322d39", "#433d4a", "#57505c", "#6e6672"),
    "leather": hex_ramp("#140e0b", "#211712", "#30221a", "#412f24", "#544031", "#695240", "#806651"),
    "scarf": hex_ramp("#2a090c", "#430e12", "#621519", "#851d1f", "#a52c27", "#c2452f", "#da6a45"),
    "skin": hex_ramp("#3d2f2a", "#5a453c", "#7a5f50", "#9c7c66", "#ba987e", "#d4b497", "#e8d0b5"),
    "rot": hex_ramp("#161a12", "#232a1b", "#343d26", "#475332", "#5e6b41", "#788555", "#96a26f"),
    "rags": hex_ramp("#120e0c", "#1e1713", "#2c221b", "#3b2e24", "#4d3c2f", "#614d3c", "#77604b"),
    "gore": hex_ramp("#1f0a0c", "#330e11", "#4b1316", "#66191b", "#832321", "#a0332a", "#bb4a38"),
    "eye": hex_ramp("#6b5a14", "#99801c", "#c9a927", "#f0cf3c", "#ffe566", "#fff2a0", "#fffbd6"),
    "fire": hex_ramp("#3a0d05", "#6b1a06", "#a03208", "#d2560c", "#f08a1c", "#fbc040", "#fff0a0"),
    "water": hex_ramp("#0b0e14", "#11151d", "#182029", "#212c36", "#2c3a45", "#3d4f5a", "#5a707a"),
    # Rampas "góticas": sombra puxada para o azul/roxo e luz para o quente.
    # Dão cor rica e contraste forte aos personagens.
    "midnight": hex_ramp("#0b0a16", "#141430", "#1d2046", "#2a2f5e", "#3c4678", "#566694", "#7f93b8"),
    "crimson": hex_ramp("#1e0612", "#3a0a1a", "#5c0f22", "#861628", "#b0222b", "#d23f33", "#ee6f4a"),
    "gold": hex_ramp("#2e1a0c", "#53300f", "#7f4d12", "#ad7419", "#d6a12a", "#f0cd55", "#fff2a8"),
    "silver": hex_ramp("#14162a", "#252a44", "#3e4764", "#626e8a", "#909db2", "#c4cfdb", "#f4f8fb"),
    "ivory": hex_ramp("#2a2233", "#4a3d4c", "#6f5e66", "#978680", "#bdae9c", "#dfd3ba", "#f6eedb"),
    "violet": hex_ramp("#120822", "#22103c", "#36185a", "#502478", "#703698", "#9450b4", "#bc78d0"),
    "teal": hex_ramp("#06141a", "#0c242c", "#133842", "#1c505a", "#2a6c74", "#439090", "#70b8ac"),
    "chalk": hex_ramp("#3b3a3c", "#525154", "#6e6c6d", "#8c8987", "#aaa6a1", "#c6c2ba", "#e0dcd2"),
}
OUTLINE = (10, 8, 12)


def ramp_color(name: str, tone: int) -> tuple[int, int, int]:
    ramp = RAMPS[name]
    return ramp[max(0, min(len(ramp) - 1, int(tone)))]


# --- Ruído determinístico -----------------------------------------------------

def hash2(x: np.ndarray, y: np.ndarray, seed: int = 0) -> np.ndarray:
    """Hash inteiro -> float em [0, 1). Aceita arrays ou escalares."""
    x = np.asarray(x, dtype=np.int64)
    y = np.asarray(y, dtype=np.int64)
    h = (x * 374761393 + y * 668265263 + seed * 2147483647) & 0xFFFFFFFF
    h = ((h ^ (h >> 13)) * 1274126177) & 0xFFFFFFFF
    h = h ^ (h >> 16)
    return (h & 0xFFFFFF) / float(0x1000000)


def value_noise(x: np.ndarray, y: np.ndarray, cell: float, period: int = 0, seed: int = 0) -> np.ndarray:
    """Ruído de valor suave em [0, 1]. ``period`` (em unidades) o torna repetível."""
    fx, fy = np.asarray(x, dtype=np.float64) / cell, np.asarray(y, dtype=np.float64) / cell
    x0, y0 = np.floor(fx).astype(np.int64), np.floor(fy).astype(np.int64)
    tx, ty = fx - x0, fy - y0
    tx, ty = tx * tx * (3 - 2 * tx), ty * ty * (3 - 2 * ty)
    wrap = int(round(period / cell)) if period else 0

    def corner(ix: np.ndarray, iy: np.ndarray) -> np.ndarray:
        if wrap:
            ix, iy = ix % wrap, iy % wrap
        return hash2(ix, iy, seed)

    top = corner(x0, y0) * (1 - tx) + corner(x0 + 1, y0) * tx
    bottom = corner(x0, y0 + 1) * (1 - tx) + corner(x0 + 1, y0 + 1) * tx
    return top * (1 - ty) + bottom * ty


def fbm(x: np.ndarray, y: np.ndarray, cell: float, period: int = 0, seed: int = 0, octaves: int = 3) -> np.ndarray:
    total, amplitude, norm = 0.0, 1.0, 0.0
    for octave in range(octaves):
        total = total + amplitude * value_noise(x, y, cell / (2 ** octave), period, seed + octave * 17)
        norm += amplitude
        amplitude *= 0.5
    return total / norm


# --- Imagem -------------------------------------------------------------------

def _short(path: Path) -> str:
    return str(path.relative_to(ROOT)) if path.is_relative_to(ROOT) else str(path)


def save_png(rgba: np.ndarray, path: Path) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    Image.fromarray(rgba.astype(np.uint8), "RGBA").save(path, optimize=True)
    print(f"  {_short(path)}  {rgba.shape[1]}x{rgba.shape[0]}")


def save_json(data: dict, path: Path) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(json.dumps(data, indent="\t", ensure_ascii=False) + "\n", encoding="utf-8")
    print(f"  {_short(path)}")


def pack_atlas(sprites: dict[str, np.ndarray], max_width: int = 512, pad: int = 1) -> tuple[np.ndarray, dict[str, list[int]]]:
    """Empacota sprites em prateleiras. Devolve (atlas RGBA, nome -> [x, y, w, h])."""
    order = sorted(sprites, key=lambda name: (-sprites[name].shape[0], name))
    rects: dict[str, list[int]] = {}
    x = y = shelf = 0
    for name in order:
        h, w = sprites[name].shape[:2]
        if x + w > max_width:
            x, y, shelf = 0, y + shelf + pad, 0
        rects[name] = [x, y, w, h]
        x += w + pad
        shelf = max(shelf, h)
    atlas = np.zeros((y + shelf, max_width, 4), dtype=np.uint8)
    for name, (rx, ry, w, h) in rects.items():
        atlas[ry:ry + h, rx:rx + w] = sprites[name]
    return atlas, rects


def crop_to_content(rgba: np.ndarray, anchor: tuple[int, int]) -> tuple[np.ndarray, tuple[int, int]]:
    """Corta a transparência em volta e devolve a âncora corrigida."""
    ys, xs = np.nonzero(rgba[..., 3])
    if len(xs) == 0:
        return rgba[:1, :1], (0, 0)
    x0, x1, y0, y1 = xs.min(), xs.max() + 1, ys.min(), ys.max() + 1
    return rgba[y0:y1, x0:x1], (anchor[0] - int(x0), anchor[1] - int(y0))


# ---------------------------------------------------------------------------
# Limpeza de migalhas brancas (sobras de efeito do PixelLab)
# ---------------------------------------------------------------------------
#: A partir deste valor no canal mais escuro, com pouca cor, o pixel é
#: "branco de efeito": nenhum tom do desenho base dos personagens chega aí.
WHITE_MIN = 200
WHITE_SPREAD = 40
#: Mancha branca até este tamanho é migalha; maior que isso é efeito de
#: verdade (rastro da lâmina, estouro do golpe) e fica como está.
WHITE_CRUMB = 30


def _blobs(mask: np.ndarray) -> list[np.ndarray]:
    """Manchas (vizinhança de 8) de uma máscara, como listas de (y, x)."""
    seen = np.zeros_like(mask)
    height, width = mask.shape
    blobs = []
    for y, x in zip(*np.nonzero(mask)):
        if seen[y, x]:
            continue
        seen[y, x] = True
        stack, cells = [(y, x)], []
        while stack:
            cy, cx = stack.pop()
            cells.append((cy, cx))
            for ny in range(max(cy - 1, 0), min(cy + 2, height)):
                for nx in range(max(cx - 1, 0), min(cx + 2, width)):
                    if mask[ny, nx] and not seen[ny, nx]:
                        seen[ny, nx] = True
                        stack.append((ny, nx))
        blobs.append(np.array(cells))
    return blobs


def clean_white_crumbs(frame: np.ndarray, cap: tuple[int, int, int] | None = None) -> np.ndarray:
    """Tira de um quadro RGBA as migalhas brancas que o PixelLab deixa.

    O PixelLab desenha estouros e riscos brancos nos golpes e larga restos
    deles nos quadros seguintes (pontos soltos no ar, fio branco na lâmina).
    Mancha branca pequena **solta** do desenho é apagada; pequena e **colada**
    no desenho (fio da lâmina, olho) é rebaixada para ``cap``, o tom mais
    claro do personagem, quando ``cap`` é dado. Manchas grandes não mudam.
    Também põe o alfa em tudo-ou-nada (sem pixel meio transparente).
    """
    out = frame.copy()
    out[..., 3] = np.where(out[..., 3] > 127, 255, 0)
    out[out[..., 3] == 0] = 0
    rgb = out[..., :3].astype(int)
    solid = out[..., 3] > 0
    white = solid & (rgb.min(-1) >= WHITE_MIN) & (rgb.max(-1) - rgb.min(-1) < WHITE_SPREAD)
    other = np.pad(solid & ~white, 1)
    blobs = _blobs(white)
    for blob in blobs:
        if len(blob) > WHITE_CRUMB:
            continue
        ys, xs = blob[:, 0], blob[:, 1]
        touching = sum(int(other[ys + dy, xs + dx].sum()) for dy in range(3) for dx in range(3))
        if touching == 0:
            out[ys, xs] = 0
        elif cap is not None:
            out[ys, xs, :3] = cap
    # Ponto claro e sem cor boiando fora do corpo (resto de risco com a borda
    # acinzentada). Só em quadro sem efeito grande, para não roer um estouro.
    if not any(len(blob) > WHITE_CRUMB for blob in blobs):
        pieces = _blobs(out[..., 3] > 0)
        body = max((len(piece) for piece in pieces), default=0)
        for piece in pieces:
            if len(piece) == body or len(piece) > WHITE_CRUMB:
                continue
            tones = rgb[piece[:, 0], piece[:, 1]]
            if tones.mean() >= 140 and (tones.max(-1) - tones.min(-1)).mean() < WHITE_SPREAD:
                out[piece[:, 0], piece[:, 1]] = 0
    return out


#: Borda cinza: pixel sem cor, mais claro que o contorno, em grupinho de até
#: FRINGE_SIZE na beira do recorte.
FRINGE_DARK = 34
FRINGE_LIGHT = 40
FRINGE_SPREAD = 34
FRINGE_SIZE = 3


def clean_grey_fringe(frame: np.ndarray) -> np.ndarray:
    """Tira o pontilhado cinza que o PixelLab deixa em volta do contorno.

    As animações do PixelLab saem com pixels cinza soltos na beira do
    desenho (resto de suavização contra o fundo), bem visíveis em volta da
    capa e do cachecol. Grupinho cinza de até ``FRINGE_SIZE`` pixels que
    encosta no vazio e no contorno escuro: se está no lugar do contorno
    (tem desenho colorido atrás), vira contorno; se está do lado de fora,
    é apagado. Cinza de verdade (cabelo, lâmina, armadura) forma manchas
    maiores e não é tocado.
    """
    out = frame.copy()
    rgb = out[..., :3].astype(int)
    solid = out[..., 3] > 0
    luma = 0.299 * rgb[..., 0] + 0.587 * rgb[..., 1] + 0.114 * rgb[..., 2]
    grey = solid & (rgb.max(-1) - rgb.min(-1) < FRINGE_SPREAD) & (luma >= FRINGE_LIGHT)
    dark = solid & (luma < FRINGE_DARK)
    height, width = solid.shape
    for blob in _blobs(grey):
        if len(blob) > FRINGE_SIZE:
            continue
        own = {(int(y), int(x)) for y, x in blob}
        open_air, outline, behind = False, [], False
        for y, x in own:
            for dy in (-1, 0, 1):
                for dx in (-1, 0, 1):
                    ny, nx = y + dy, x + dx
                    if (ny, nx) in own:
                        continue
                    inside = 0 <= ny < height and 0 <= nx < width
                    if not inside or not solid[ny, nx]:
                        open_air = open_air or dy == 0 or dx == 0
                    elif dark[ny, nx]:
                        outline.append((luma[ny, nx], ny, nx))
                    else:
                        behind = True
        if not open_air or not outline:
            continue
        ys, xs = blob[:, 0], blob[:, 1]
        if behind:
            _, oy, ox = min(outline)
            out[ys, xs] = frame[oy, ox]
        else:
            out[ys, xs] = 0
    return out
