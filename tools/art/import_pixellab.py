"""Traz um personagem exportado do PixelLab para o jogo, num comando só.

Recebe o ZIP que o PixelLab baixa ("Download ZIP" do personagem, com quadros
soltos) ou a pasta dele já extraída, escolhe o lado certo, renomeia as
animações para os nomes do jogo, copia os quadros para ``art_src/`` e roda o
montador (``pack_frames.py``), que grava a folha em ``assets/sprites/``.

    python tools/art/import_pixellab.py Downloads/andarilho.zip heroes/wanderer
    python tools/art/import_pixellab.py andarilho.zip heroes/wanderer --map slash=attack_1 --map spin=attack_3
    python tools/art/import_pixellab.py andarilho.zip heroes/wanderer --list   # só mostra o que tem no ZIP

O que ele espera encontrar dentro do ZIP (em qualquer profundidade)::

    animations/<animação>/<direção>/frame_000.png
    rotations/<direção>.png

Só o lado ``east`` é usado (o jogo espelha a esquerda). Se o personagem só
tiver ``west``, ele é espelhado. Especificação em
docs/04_Sistemas/Import de Sprites.md.
"""
from __future__ import annotations

import argparse
import io
import re
import shutil
import sys
import zipfile
from pathlib import Path, PurePosixPath

import numpy as np
from PIL import Image

import pack_frames
from common import save_png

#: Nome da animação no PixelLab (normalizado) -> nome da pasta no jogo.
#: Vale para os modelos prontos do PixelLab e para apelidos óbvios. Qualquer
#: nome que já seja o do jogo (``attack_1``, ``dodge``...) passa direto.
ALIASES = {
    "idle": "idle", "breathing_idle": "idle", "idle_breathing": "idle", "fight_stance_idle": "idle",
    "walk": "move", "walking": "move", "walk_cycle": "move",
    "run": "run", "running": "run", "full_sprinting": "run", "sprint": "run", "sprinting": "run",
    "jump": "jump", "jumping": "jump", "running_jump": "jump",
    "dodge": "dodge", "roll": "dodge", "rolling": "dodge", "dash": "dodge", "running_slide": "dodge", "slide": "dodge",
    "hurt": "hurt", "hit": "hurt", "taking_punch": "hurt", "take_damage": "hurt",
    "dead": "dead", "death": "dead", "dying": "dead", "die": "dead", "falling_back_death": "dead",
    "attack": "attack_1", "slash": "attack_1",
}
EAST = ("east", "right", "e")
WEST = ("west", "left", "w")


def _slug(name: str) -> str:
    return re.sub(r"[^a-z0-9]+", "_", name.lower()).strip("_")


def _read(source: Path) -> dict[str, bytes]:
    """Todos os PNGs da exportação: caminho (com /) -> bytes."""
    if source.is_dir():
        return {path.relative_to(source).as_posix(): path.read_bytes() for path in sorted(source.rglob("*.png"))}
    if not zipfile.is_zipfile(source):
        raise SystemExit(f"não é um ZIP nem uma pasta: {source}")
    with zipfile.ZipFile(source) as archive:
        return {name: archive.read(name) for name in sorted(archive.namelist()) if name.lower().endswith(".png")}


def _collect(files: dict[str, bytes], state: str | None) -> tuple[dict[str, dict[str, list[bytes]]], dict[str, bytes]]:
    """Separa a exportação em animações (nome -> direção -> quadros) e poses paradas (direção -> PNG)."""
    animations: dict[str, dict[str, list[bytes]]] = {}
    rotations: dict[str, bytes] = {}
    for name, data in files.items():
        parts = PurePosixPath(name).parts
        lower = [part.lower() for part in parts]
        if state and state.lower() not in lower:
            continue
        if "animations" in lower:
            rest = parts[lower.index("animations") + 1:]
            if len(rest) == 3:
                animations.setdefault(rest[0], {}).setdefault(rest[1].lower(), []).append(data)
            elif len(rest) == 2:  # sem pasta de direção
                animations.setdefault(rest[0], {}).setdefault("east", []).append(data)
        elif "rotations" in lower:
            rest = parts[lower.index("rotations") + 1:]
            if len(rest) == 1:
                rotations.setdefault(PurePosixPath(rest[0]).stem.lower(), data)
    return animations, rotations


def _side(directions: dict[str, list[bytes]]) -> tuple[list[np.ndarray], str] | None:
    """Quadros olhando para a direita e de qual lado vieram."""
    for name in EAST:
        if name in directions:
            return [_image(data) for data in directions[name]], name
    for name in WEST:
        if name in directions:
            return [_image(data)[:, ::-1] for data in directions[name]], name + " (espelhado)"
    return None


def _image(data: bytes) -> np.ndarray:
    return np.array(Image.open(io.BytesIO(data)).convert("RGBA"))


def _fit(frame: np.ndarray, width: int, height: int) -> np.ndarray:
    """Centraliza o quadro numa tela de width x height (o PixelLab centraliza o personagem na tela dele)."""
    if frame.shape[:2] == (height, width):
        return frame
    out = np.zeros((height, width, 4), dtype=np.uint8)
    top, left = (height - frame.shape[0]) // 2, (width - frame.shape[1]) // 2
    out[top:top + frame.shape[0], left:left + frame.shape[1]] = frame
    return out


def main() -> None:
    parser = argparse.ArgumentParser(description="Importa um personagem exportado do PixelLab.")
    parser.add_argument("source", type=Path, help="ZIP baixado do PixelLab ou pasta extraída")
    parser.add_argument("target", nargs="?", help="personagem no jogo, ex.: heroes/wanderer")
    parser.add_argument("--map", action="append", default=[], metavar="PIXELLAB=JOGO",
                        help="renomeia uma animação, ex.: --map slash=attack_1 (pode repetir)")
    parser.add_argument("--state", help="se o ZIP tiver mais de uma versão (state) do personagem, qual usar")
    parser.add_argument("--list", action="store_true", help="só mostra o que há no ZIP, sem importar")
    parser.add_argument("--clean", action="store_true",
                        help="apaga as animações do personagem em art_src/ que não vieram nesta exportação")
    args = parser.parse_args()

    animations, rotations = _collect(_read(args.source), args.state)
    if not animations and not rotations:
        raise SystemExit("não achei animations/<animação>/<direção>/*.png nem rotations/<direção>.png nessa exportação.\n"
                         "Baixe o personagem pelo botão de ZIP (quadros soltos), não a folha pronta nem o GIF.")
    renames = {}
    for item in args.map:
        if "=" not in item:
            raise SystemExit(f"--map espera PIXELLAB=JOGO, recebi: {item}")
        source_name, game_name = item.split("=", 1)
        renames[_slug(source_name)] = game_name.strip()

    # Escolhe o lado e o nome de jogo de cada animação.
    chosen: dict[str, list[np.ndarray]] = {}
    report: list[str] = []
    for name, directions in animations.items():
        slug = _slug(name)
        game = renames.get(slug) or (slug if slug in pack_frames.DEFAULTS else ALIASES.get(slug, slug))
        side = _side(directions)
        if side is None:
            report.append(f"  {name}: sem lado east/west (tem {', '.join(sorted(directions))}), ignorada")
            continue
        frames, origin = side
        if game in chosen:
            report.append(f"  {name}: também viraria '{game}', ignorada (use --map para dar outro nome)")
            continue
        chosen[game] = frames
        known = "" if game in pack_frames.DEFAULTS else "   <- nome que o jogo não usa; renomeie com --map"
        report.append(f"  {name} -> {game}: {len(frames)} quadros, {frames[0].shape[1]}x{frames[0].shape[0]}, lado {origin}{known}")
    if "idle" not in chosen:
        for name in EAST + WEST:
            if name in rotations:
                frame = _image(rotations[name])
                chosen["idle"] = [frame[:, ::-1] if name in WEST else frame]
                report.append(f"  rotations/{name} -> idle: 1 quadro (pose parada, até existir uma animação de idle)")
                break

    print(f"Exportação do PixelLab: {args.source}")
    print("\n".join(report) if report else "  nada aproveitável")
    if args.list:
        return
    if not args.target:
        raise SystemExit("diga o personagem de destino, ex.: heroes/wanderer")
    if not chosen:
        raise SystemExit("nenhuma animação com lado east ou west. Gere o personagem em vista 'side'.")

    width = max(frame.shape[1] for frames in chosen.values() for frame in frames)
    height = max(frame.shape[0] for frames in chosen.values() for frame in frames)
    character = pack_frames.SOURCE / args.target
    character.mkdir(parents=True, exist_ok=True)
    for game, frames in chosen.items():
        folder = character / game
        if folder.exists():
            shutil.rmtree(folder)
        for index, frame in enumerate(frames):
            save_png(_fit(frame, width, height), folder / f"{index:02d}.png")
    if args.clean:
        for folder in character.iterdir():
            if folder.is_dir() and folder.name not in chosen:
                shutil.rmtree(folder)

    pack_frames.main([args.target])
    missing = [name for name in ("idle", "move", "attack_1", "attack_2", "attack_3", "dodge", "hurt", "dead") if name not in chosen]
    if args.target.startswith("heroes/") and missing:
        print(f"Ainda faltam para um herói completo: {', '.join(missing)}")
    print(f"Pronto: assets/sprites/{args.target}.png e .json (quadro {width}x{height})")


if __name__ == "__main__":
    sys.path.insert(0, str(Path(__file__).resolve().parent))
    main()
