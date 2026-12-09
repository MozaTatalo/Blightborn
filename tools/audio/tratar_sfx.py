"""Trata WAV/FLAC bruto do Stable Audio para o jogo.

Uso (efeito curto):  python tools/audio/tratar_sfx.py BRUTO SAIDA.wav [passa_alta_hz]
Uso (som em loop):   python tools/audio/tratar_sfx.py BRUTO SAIDA.ogg [passa_alta_hz] --loop

Curto: passa-alta (tira grave inaudível que só rouba volume), corta silêncio do
começo e a cauda por RMS, fade curto, e iguala o volume pelo RMS da parte
audível (teto de pico -1 dBFS), para as variações de um mesmo som soarem iguais.
Loop: passa-alta, cruza o fim com o começo (1,5 s) e grava OGG.
"""
import subprocess
import sys
import wave

import numpy as np

SR = 44100
TARGET_RMS_DB = -16.0
PEAK_DB = -1.0


def load(path: str, hp: float) -> np.ndarray:
	af = f"highpass=f={hp}:poles=2,highpass=f={hp}:poles=2"
	raw = subprocess.run(
		["ffmpeg", "-loglevel", "error", "-i", path, "-af", af, "-ac", "1", "-ar", str(SR), "-f", "f32le", "-"],
		capture_output=True, check=True).stdout
	return np.frombuffer(raw, np.float32).astype(np.float64)


def envelope_db(d: np.ndarray, win: int) -> np.ndarray:
	n = len(d) // win
	env = np.sqrt(np.mean(d[: n * win].reshape(n, win) ** 2, axis=1) + 1e-12)
	return 20 * np.log10(env / env.max())


def level(d: np.ndarray) -> np.ndarray:
	win = int(SR * 0.01)
	db = envelope_db(d, win)
	loud = np.repeat(db > -20, win)[: len(d)]
	rms = np.sqrt(np.mean(d[: len(loud)][loud] ** 2))
	gain = 10 ** (TARGET_RMS_DB / 20) / rms
	gain = min(gain, 10 ** (PEAK_DB / 20) / np.abs(d).max())
	return d * gain


def quick(d: np.ndarray) -> np.ndarray:
	"""Som de reação (esquiva): o pico fica a 40 ms do começo e dura no máx. 0,35 s."""
	win = int(SR * 0.01)
	peak = int(np.argmax(envelope_db(d, win))) * win
	d = d[max(0, peak - int(SR * 0.04)): peak + int(SR * 0.31)].copy()
	fi = int(SR * 0.015)
	d[:fi] *= np.linspace(0, 1, fi)
	fo = min(int(SR * 0.12), len(d) // 2)
	d[-fo:] *= np.linspace(1, 0, fo) ** 2
	return level(d)


def short(d: np.ndarray, first: bool = False) -> np.ndarray:
	win = int(SR * 0.01)
	db = envelope_db(d, win)
	start = max(0, (int(np.argmax(db > -40)) - 1) * win)
	end = (int(np.where(db > -48)[0][-1]) + 2) * win
	if first:
		# Só a primeira batida (o modelo às vezes dá dois passos seguidos):
		# corta onde o som caiu abaixo de -20 dB e voltou a subir.
		peak = int(np.argmax(db > -10))
		fell = False
		for i in range(peak, len(db)):
			fell = fell or db[i] < -20
			if fell and db[i] > -12:
				end = min(end, (i - 2) * win)
				break
	d = d[start: min(end, len(d))].copy()
	fi = int(SR * 0.003)
	d[:fi] *= np.linspace(0, 1, fi)
	fo = min(int(SR * 0.06), len(d) // 3)
	d[-fo:] *= np.linspace(1, 0, fo) ** 2
	return level(d)


def loop(d: np.ndarray) -> np.ndarray:
	x = int(SR * 1.5)
	d = d[int(SR * 0.3):]  # o começo do modelo costuma ter ataque
	head, body, tail = d[:x], d[x:-x], d[-x:]
	t = np.linspace(0, np.pi / 2, x)
	mixed = tail * np.cos(t) + head * np.sin(t)
	return level(np.concatenate([body, mixed]))


def save(d: np.ndarray, dst: str) -> None:
	pcm = (np.clip(d, -1, 1) * 32767).astype(np.int16)
	if dst.endswith(".wav"):
		with wave.open(dst, "wb") as w:
			w.setnchannels(1)
			w.setsampwidth(2)
			w.setframerate(SR)
			w.writeframes(pcm.tobytes())
		return
	subprocess.run(["ffmpeg", "-loglevel", "error", "-y", "-f", "s16le", "-ar", str(SR), "-ac", "1", "-i", "-",
		"-c:a", "libvorbis", "-q:a", "5", dst], input=pcm.tobytes(), check=True)


if __name__ == "__main__":
	args = [a for a in sys.argv[1:] if not a.startswith("--")]
	src, dst = args[0], args[1]
	hp = float(args[2]) if len(args) > 2 else 45.0
	data = load(src, hp)
	if "--loop" in sys.argv:
		out = loop(data)
	elif "--quick" in sys.argv:
		out = quick(short(data))
	else:
		out = short(data, "--first" in sys.argv)
	save(out, dst)
	print(f"{dst} {len(out) / SR:.2f}s")
