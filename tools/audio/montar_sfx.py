"""Monta os sons do jogo a partir dos brutos do Stable Audio.

Lê art_src/audio/brutos/<id>/<n>.flac (e as amostras antigas em
art_src/audio/amostras/<id>/bruto_<n>.wav), trata cada um com tratar_sfx.py,
grava em assets/audio/sfx/<id>/<id>_<n>.wav (.ogg para loops) e reescreve
src/audio/sfx_manifest.gd com a lista de arquivos.

Uso: python tools/audio/montar_sfx.py
Para tirar uma versão ruim, ponha em DESCARTAR ("hit": [5]) e rode de novo.
"""
import glob
import os
import re
import shutil
import subprocess
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
TRATAR = os.path.join(ROOT, "tools", "audio", "tratar_sfx.py")
OUT = os.path.join(ROOT, "assets", "audio", "sfx")
MANIFEST = os.path.join(ROOT, "src", "audio", "sfx_manifest.gd")

## Sons de fundo: viram loop OGG.
LOOPS = {"burn_loop", "fire_loop", "ambience_world", "ambience_refuge", "ambience_crypt"}
## Passa-alta mais alto para sons leves (tira o ronco que o modelo põe).
PASSA_ALTA = {"swing": 90, "hit": 90, "ui_move": 150, "ui_confirm": 120, "ui_back": 120, "ui_deny": 80,
	"step_stone": 70, "step_wood": 70, "step_dirt": 70, "climb": 80, "jump": 80, "ember_gain": 120, "dodge_soft": 250, "hit_meat": 80, "hit_game": 80, "hit_game_heavy": 60, "hit_slash": 90}
## Só a primeira batida do som (passos, escada, pulo).
SO_A_PRIMEIRA = {"dodge", "dodge_dark", "step_stone", "step_wood", "step_dirt", "climb", "jump", "ui_move", "ui_confirm", "ui_deny"}
## Reação rápida: pico logo no começo, curtinho (esquiva sutil).
RAPIDO = {"dodge_soft"}
## Amostras que o Italo não quis (2026-12-08: espada batendo no chão).
FORA = {"ground_slam", "fire_burst"}
## Versões ruins a descartar: {"id": [n, ...]}.
DESCARTAR: dict[str, list[int]] = {
	"hit_meat": [5],  # 5: chiado agudo, sem corpo
	"ash_vanish": [3, 6],  # saíram mudas do modelo (pico abaixo de -48 dB): tratadas viram só chiado
}


def brutos() -> dict[str, list[str]]:
	found: dict[str, list[str]] = {}
	for path in sorted(glob.glob(os.path.join(ROOT, "art_src", "audio", "amostras", "*", "bruto_*.wav"))):
		found.setdefault(os.path.basename(os.path.dirname(path)), []).append(path)
	for path in sorted(glob.glob(os.path.join(ROOT, "art_src", "audio", "brutos", "*", "*.flac"))):
		found.setdefault(os.path.basename(os.path.dirname(path)), []).append(path)
	return found


def num(path: str) -> int:
	return int(re.findall(r"(\d+)\.\w+$", path)[0])


def main() -> None:
	manifest: dict[str, list[str]] = {}
	for sid, paths in sorted(brutos().items()):
		if sid in FORA:
			continue
		shutil.rmtree(os.path.join(OUT, sid), ignore_errors=True)
		os.makedirs(os.path.join(OUT, sid), exist_ok=True)
		ext = "ogg" if sid in LOOPS else "wav"
		files = []
		for i, src in enumerate(p for p in paths if num(p) not in DESCARTAR.get(sid, [])):
			dst = os.path.join(OUT, sid, f"{sid}_{i + 1}.{ext}")
			cmd = [sys.executable, "-I", TRATAR, src, dst, str(PASSA_ALTA.get(sid, 45))]
			if sid in LOOPS:
				cmd.append("--loop")
			elif sid in RAPIDO:
				cmd.append("--quick")
			elif sid in SO_A_PRIMEIRA:
				cmd.append("--first")
			subprocess.run(cmd, check=True, stdout=subprocess.DEVNULL)
			files.append(f"res://assets/audio/sfx/{sid}/{sid}_{i + 1}.{ext}")
		manifest[sid] = files
	lines = ["class_name SfxManifest", "extends RefCounted",
		"## Gerado por tools/audio/montar_sfx.py: não editar à mão.", "",
		"const FILES: Dictionary[StringName, Array] = {"]
	for sid, files in manifest.items():
		lines.append(f'\t&"{sid}": [')
		lines += [f'\t\t"{f}",' for f in files]
		lines.append("\t],")
	lines.append("}")
	with open(MANIFEST, "w", encoding="utf-8") as fh:
		fh.write("\n".join(lines) + "\n")
	print(f"{len(manifest)} sons, {sum(len(v) for v in manifest.values())} arquivos")


if __name__ == "__main__":
	main()
