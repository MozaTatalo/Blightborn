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
from common import ASSETS, clean_grey_fringe, pack_atlas, save_json, save_png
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
#: Peças do PixelLab feitas de fios soltos, onde a limpeza de borda não entra.
PIXELLAB_LACY = ("hang_", "ivy")
## Redução de cada peça do PixelLab (1.0 = como veio). As peças saem do
## PixelLab grandes; as que precisam caber no castelo são reduzidas aqui.
PIXELLAB_SCALE = {
    "cell_bars": 0.9, "cell_open": 0.9, "hanged_man": 1.0, "chopping_block": 0.7, "gallows_lever": 0.7,
    "body_pile": 0.8, "corpse_cart": 0.75,
    "stall_0": 0.7, "stall_1": 0.7, "stall_2": 0.7, "well": 0.62, "altar": 0.55,
    "war_board": 0.5, "cart": 0.6, "laundry": 0.6, "cauldron": 0.7, "sacks": 0.6,
    "anvil": 0.55, "barrel": 0.5, "grave_cross": 0.6, "bedroll": 0.6, "statue": 0.65,
    "brazier": 0.5, "beacon": 0.55, "banner_war": 0.8, "banner_furled": 0.8,
    "bell_frame": 0.62, "bell": 0.62,
    "tombstones": 0.5, "dead_tree": 0.9, "dead_tree_side": 0.9, "buttress": 0.72, "ivy": 0.6, "palisade_patch": 0.62,
    "weapon_rack": 0.45, "camp_table": 0.42, "gibbet": 0.62, "gibbet_bare": 0.62, "crate_stack": 0.42, "gate_tower": 0.84, "gate_tower_out": 0.84, "tower_hoarding": 0.84, "tower_crest": 0.84, "chapel_ruin": 0.9,
    "training_dummy": 0.45, "training_dummy_a": 0.45, "stake_skull": 0.5, "stake_body": 0.55,
    "grave_tilted": 0.4, "rubble_1": 0.4, "grave_fill": 0.75,
    "gate_cistern": 0.8, "gate_raid": 0.8, "gate_raid_shut": 0.8, "gate_colossus": 0.9, "gate_nave": 0.9, "rock_rubble": 0.5, "rock_slope": 1.2, "gate_skulls": 0.9, "crypt_hatch": 0.8, "trapdoor": 0.6,
    "floor_collapse": 0.65, "colossus_skull": 0.7, "hang_roots": 0.84, "hang_ladder": 0.84, "hang_beams": 0.84,
    "keep_gate": 0.62, "window_lit": 0.42, "window_dark": 0.42, "pennant": 0.42,
}
## Quantas linhas da base de cada peça ficam enterradas atrás do piso. O
## Italo quer as peças inteiras, apoiadas em cima da linha do piso (0).
PIXELLAB_SINK: dict[str, int] = {"dead_tree": 5, "dead_tree_side": 11}
PIXELLAB_SINK_DEFAULT = 0
## Peças que vieram do PixelLab com a base torta (estacas e pontas de corda
## abaixo do corpo, pedestal em leve perspectiva): o que sobra abaixo da
## primeira linha "cheia" é cortado, para a base ficar reta sobre o piso.
CORPSE_SINK = 2
PIXELLAB_FLAT_BASE = {"body_pile", "ash_pouch", "bandage_cloth", "corpse_cart", "corpse_peasant_a", "corpse_peasant_b", "corpse_guard_a", "corpse_guard_b", "corpse_woman_a", "corpse_woman_b", "corpse_smith_a", "corpse_smith_b", "corpse_elder_a", "corpse_elder_b", "corpse_washer_a", "corpse_washer_b", "corpse_archer_a", "corpse_archer_b", "tent", "tent_front", "tent_b", "pavilion", "statue", "rubble_1", "grave_tilted", "grave_fill", "chapel_ruin", "house_a", "house_a_boarded", "house_a_burnt", "house_b", "house_c", "church_front", "fountain_king", "arcade"}
PIXELLAB_FLAT_MAX = 12


def _loose_rows(pixels: np.ndarray) -> int:
    """Quantas linhas soltas há abaixo da base cheia da peça."""
    solid = pixels[..., 3] > 127
    counts = solid.sum(axis=1)[::-1]  # de baixo para cima
    band = counts[: max(4, solid.shape[0] // 4)]
    full = band.max() * 0.6
    for row, count in enumerate(counts[:PIXELLAB_FLAT_MAX]):
        if count >= full:
            return row
    return PIXELLAB_FLAT_MAX


def _shrink(image: Image.Image, factor: float) -> Image.Image:
    """Reduz pixel art sem borrar: média por área e depois prende as cores
    na paleta da própria peça e o contorno em opaco ou vazio."""
    width = max(1, round(image.width * factor))
    height = max(1, round(image.height * factor))
    pixels = np.asarray(image).astype(np.float32)
    pixels[..., :3] *= pixels[..., 3:4] / 255.0
    small = np.asarray(Image.fromarray(pixels.astype(np.uint8), "RGBA").resize((width, height), Image.BOX)).astype(np.float32)
    alpha = small[..., 3:4]
    rgb = np.where(alpha > 0, small[..., :3] * 255.0 / np.maximum(alpha, 1.0), 0.0)
    palette = image.convert("RGB").quantize(48, method=Image.MEDIANCUT)
    snapped = Image.fromarray(np.clip(rgb, 0, 255).astype(np.uint8), "RGB").quantize(palette=palette, dither=Image.NONE).convert("RGB")
    out = np.dstack([np.asarray(snapped), np.where(small[..., 3] > 110, 255, 0).astype(np.uint8)])
    out[out[..., 3] == 0] = 0
    return Image.fromarray(out, "RGBA")


def register_pixellab() -> None:
    """Peças desenhadas no PixelLab (``props_pixellab/<nome>.png``) entram no
    lugar das geradas com o mesmo nome. O recorte é justo; a âncora fica no
    meio da base, que apoia em cima da linha do piso. Luz e tipo da peça
    gerada são mantidos."""
    for path in sorted(PIXELLAB.glob("*.png")):
        name = path.stem
        image = Image.open(path).convert("RGBA")
        alpha = np.asarray(image)[..., 3]
        image = image.crop(Image.fromarray((alpha > 127).astype(np.uint8) * 255).getbbox())
        factor = PIXELLAB_SCALE.get(name, 1.0)
        if factor != 1.0:
            image = _shrink(image, factor)
        pixels = np.asarray(image).copy()
        pixels[..., 3] = np.where(pixels[..., 3] > 127, 255, 0)
        pixels[pixels[..., 3] == 0] = 0
        # Pontilhado cinza da borda do recorte (ver clean_grey_fringe). Peça
        # rendada (corrente, teia, hera) fica de fora: nela o cinza solto é desenho.
        if not name.startswith(PIXELLAB_LACY):
            pixels = clean_grey_fringe(pixels)
        height, width = pixels.shape[:2]
        if name in PIXELLAB_FLAT_BASE or name.startswith("corpse_"):
            loose = _loose_rows(pixels)
            if loose > 0:
                pixels = pixels[: height - loose]
                height -= loose
        # Corpo no chão afunda até o meio da faixa de pedra do piso, como os
        # pés dos atores (SheetVisual.FOOT_SINK).
        sink = PIXELLAB_SINK.get(name, CORPSE_SINK if name.startswith("corpse_") else PIXELLAB_SINK_DEFAULT)
        entry = PROPS.get(name, {"kind": "prop"})
        entry["anchor"] = [width // 2, height - sink]
        entry["height"] = height - sink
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
    register("wall_torch", castle.wall_torch())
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
