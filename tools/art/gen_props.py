"""Gera o atlas de peças do cenário, todas em perfil (visão lateral).

Saída: assets/tilesets/props.png + props.json. Cada peça tem no JSON:

- ``region``: recorte no atlas;
- ``anchor``: pixel do recorte que fica no chão, sob o centro da base;
- ``height``: altura em px;
- ``kind``: ``wall`` (muro do fundo, modular), ``tower`` (pontas do palco)
  ou ``prop``;
- ``light`` (opcional): luz que a peça emite.

O desenho de cada peça está em props_masonry.py e props_objects.py; o kit
de pintura, em side.py.
"""
from __future__ import annotations

from pathlib import Path

import numpy as np
from PIL import Image

import props_castle as castle
import props_masonry as masonry
import props_objects as objects
from common import ASSETS, pack_atlas, save_json, save_png
from side import Sprite

PROPS: dict[str, dict] = {}
SPRITES: dict[str, np.ndarray] = {}

FIRE = [1.0, 0.6, 0.3]
SICK = [0.7, 0.85, 0.25]


def register(name: str, sprite: Sprite, kind: str = "prop", outline: bool = True, light: dict | None = None) -> None:
    image, anchor = sprite.render(outline)
    SPRITES[name] = image
    PROPS[name] = {"anchor": list(anchor), "height": int(anchor[1]), "kind": kind}
    if light:
        PROPS[name]["light"] = light


PIXELLAB = Path(__file__).parent / "props_pixellab"
## Quanto as peças do PixelLab escurecem e perdem cor para casar com o
## resto do cenário (1.0 = como vieram).
PIXELLAB_VALUE = 0.82
PIXELLAB_SATURATION = 0.8


def register_pixellab() -> None:
    """Peças desenhadas no PixelLab (``props_pixellab/<nome>.png``) entram no
    lugar das geradas com o mesmo nome. O recorte é justo; a âncora fica no
    meio da base. Luz e tipo da peça gerada são mantidos."""
    for path in sorted(PIXELLAB.glob("*.png")):
        image = Image.open(path).convert("RGBA")
        alpha = np.asarray(image)[..., 3]
        image = image.crop(Image.fromarray((alpha > 127).astype(np.uint8) * 255).getbbox())
        pixels = np.asarray(image).astype(np.float32)
        rgb = pixels[..., :3]
        grey = rgb @ np.array([0.299, 0.587, 0.114], dtype=np.float32)
        rgb = (grey[..., None] + (rgb - grey[..., None]) * PIXELLAB_SATURATION) * PIXELLAB_VALUE
        pixels[..., :3] = np.clip(rgb, 0, 255)
        pixels[..., 3] = np.where(pixels[..., 3] > 127, 255, 0)
        pixels[pixels[..., 3] == 0] = 0
        name = path.stem
        height, width = pixels.shape[:2]
        entry = PROPS.get(name, {"kind": "prop"})
        entry["anchor"] = [width // 2, height]
        entry["height"] = height
        SPRITES[name] = pixels.astype(np.uint8)
        PROPS[name] = entry


def build_all() -> None:
    # Plano do fundo: muro modular, paliçada e o arco da Brecha.
    for kind in masonry.WALL_HEIGHTS:
        for variant in range(3):
            register(f"wall_{kind}_{variant}", masonry.wall(kind, variant), "wall", outline=False)
    register("palisade_u_0", masonry.palisade(0, False), "wall", outline=False)
    register("palisade_u_1", masonry.palisade(1, False), "wall", outline=False)
    register("palisade_u_broken", masonry.palisade(2, True), "wall", outline=False)
    register("gate_arch", masonry.gate_arch(), "wall", outline=False,
             light={"color": SICK, "radius": 150, "energy": 1.0, "height": 44})
    for variant in range(2):
        register(f"tower_{variant}", masonry.tower(variant), "tower", outline=False)

    # Pátio.
    register("pillar", masonry.pillar(118, 3, False))
    register("pillar_broken_0", masonry.pillar(66, 5, True))
    register("pillar_broken_1", masonry.pillar(36, 8, True))
    for index, (width, stones) in enumerate(((26, 7), (36, 11), (48, 16))):
        register(f"rubble_{index}", masonry.rubble(40 + index, width, stones))
    register("statue", objects.statue(7, False))
    register("statue_broken", objects.statue(9, True))
    register("altar", objects.altar(5))
    register("candles", objects.candles(2), light={"color": [1.0, 0.7, 0.4], "radius": 60, "energy": 0.8, "height": 10})
    register("brazier", objects.brazier(1))
    register("campfire", objects.campfire(8))

    # Cemitério e restos.
    register("grave_cross", objects.gravestone("cross", 1))
    register("grave_slab", objects.gravestone("slab", 2))
    register("grave_tilted", objects.gravestone("tilted", 3))
    register("dead_tree_0", objects.dead_tree(60, 78))
    register("dead_tree_1", objects.dead_tree(67, 92))
    register("stump", objects.stump(3))
    register("skull_pile", objects.skull_pile(5))
    register("stake_skull", objects.stake(3, False))
    register("stake_body", objects.stake(4, True))
    register("gibbet", objects.gibbet(2))

    # Provisões e acampamento.
    register("well", objects.well(6))
    register("barrel", objects.barrel(1, False))
    register("barrel_broken", objects.barrel(4, True))
    register("crate", objects.crate(2))
    register("tent", objects.tent(12))
    register("bedroll", objects.bedroll(6))

    # O castelo tomado (o Refúgio).
    for variant in range(4):
        register(f"rampart_{variant}", castle.rampart(variant), "wall", outline=False)
    register("keep", castle.keep(), "wall", outline=False)
    register("chapel_wall", castle.chapel_wall(), "wall", outline=False)
    register("gate_tower", castle.gate_tower(), "tower", outline=False)
    for kind in range(3):
        register(f"stall_{kind}", castle.stall(kind),
                 light={"color": [1.0, 0.7, 0.4], "radius": 70, "energy": 0.7, "height": 38})
    register("pavilion", castle.pavilion())
    register("tent_b", objects.tent(31))
    register("lean_to", castle.lean_to())
    register("cart", castle.cart())
    register("sacks", castle.sacks())
    register("cauldron", castle.cauldron(), light={"color": FIRE, "radius": 70, "energy": 0.8, "height": 6})
    register("laundry", castle.laundry())
    register("table", castle.table())
    register("anvil", castle.anvil())
    register("war_board", castle.war_board(), light={"color": [1.0, 0.7, 0.4], "radius": 80, "energy": 0.8, "height": 24})
    register("beacon", castle.beacon())
    register("bell_frame", castle.bell_frame())
    register("bell", castle.bell())
    register("banner_furled", castle.banner(False))
    register("banner_war", castle.banner(True))

    # A praga.
    for name, size, radius, energy in (("small", 14, 54, 0.55), ("medium", 24, 84, 0.75), ("large", 36, 118, 0.9)):
        register(f"blight_{name}", objects.blight_growth(11 + int(size), size),
                 light={"color": SICK, "radius": radius, "energy": energy, "height": int(size * 0.5)})

    register_pixellab()


def main(preview_dir=None) -> None:
    print("Props:")
    build_all()
    atlas, rects = pack_atlas(SPRITES, max_width=512)
    for name, rect in rects.items():
        PROPS[name]["region"] = rect
    save_png(atlas, ASSETS / "tilesets" / "props.png")
    save_json({"props": dict(sorted(PROPS.items()))}, ASSETS / "tilesets" / "props.json")
    if preview_dir:
        save_png(atlas, preview_dir / "props.png")


if __name__ == "__main__":
    import sys
    from pathlib import Path
    main(Path(sys.argv[1]) if len(sys.argv) > 1 else None)
