class_name SoundSynth
extends RefCounted
## Gera sons placeholder em código (sem arquivos de áudio).
##
## Tudo aqui é provisório: serve para o combate ter resposta sonora até
## existirem efeitos de verdade em assets/audio. Cada função devolve amostras
## mono em [code]PackedFloat32Array[/code] (-1 a 1); [method to_stream] converte.

const RATE := 22050


## Converte amostras em um stream tocável (16 bits, mono).
static func to_stream(samples: PackedFloat32Array, loop: bool = false) -> AudioStreamWAV:
	var data := PackedByteArray()
	data.resize(samples.size() * 2)
	for i: int in samples.size():
		data.encode_s16(i * 2, int(clampf(samples[i], -1.0, 1.0) * 32767.0))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = RATE
	stream.stereo = false
	stream.data = data
	if loop:
		stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
		stream.loop_begin = 0
		stream.loop_end = samples.size()
	return stream


## Ruído filtrado (passa-baixa com corte deslizando de [param cutoff_from] a
## [param cutoff_to]). [param swell] = true: sobe e desce (vento, "whoosh");
## false: ataque seco e decaimento (impacto).
static func noise(
	duration: float, cutoff_from: float, cutoff_to: float, volume: float, swell: bool
) -> PackedFloat32Array:
	var count := int(duration * RATE)
	var out := PackedFloat32Array()
	out.resize(count)
	var low := 0.0
	for i: int in count:
		var t := float(i) / float(count)
		var cutoff := lerpf(cutoff_from, cutoff_to, t)
		var alpha := 1.0 - exp(-TAU * cutoff / RATE)
		low += alpha * (randf_range(-1.0, 1.0) - low)
		var envelope := sin(PI * t) if swell else exp(-5.0 * t) * minf(float(i) / 40.0, 1.0)
		out[i] = low * envelope * volume
	return out


## Tom com a frequência caindo/subindo de [param freq_from] a [param freq_to].
## [param saw] = true dá um timbre mais áspero.
static func tone(
	duration: float, freq_from: float, freq_to: float, decay: float, volume: float, saw: bool = false
) -> PackedFloat32Array:
	var count := int(duration * RATE)
	var out := PackedFloat32Array()
	out.resize(count)
	var phase := 0.0
	for i: int in count:
		var t := float(i) / float(count)
		phase += lerpf(freq_from, freq_to, t * t if freq_to > freq_from else sqrt(t)) / RATE
		var wave := (fposmod(phase, 1.0) * 2.0 - 1.0) if saw else sin(phase * TAU)
		var envelope := exp(-decay * t) * minf(float(i) / 30.0, 1.0) * minf(float(count - i) / 60.0, 1.0)
		out[i] = wave * envelope * volume
	return out


## Soma dois sons (o resultado tem o tamanho do maior).
static func mix(a: PackedFloat32Array, b: PackedFloat32Array) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(maxi(a.size(), b.size()))
	for i: int in out.size():
		var value := 0.0
		if i < a.size():
			value += a[i]
		if i < b.size():
			value += b[i]
		out[i] = value
	return out


## Rosnado: serras graves desafinadas com tremor, abafadas.
static func growl(duration: float, base_freq: float, freq_drop: float, volume: float) -> PackedFloat32Array:
	var count := int(duration * RATE)
	var out := PackedFloat32Array()
	out.resize(count)
	var phase_a := 0.0
	var phase_b := 0.0
	var low := 0.0
	for i: int in count:
		var t := float(i) / float(count)
		var freq := base_freq * (1.0 - freq_drop * t)
		phase_a += freq / RATE
		phase_b += freq * 1.51 / RATE
		var raw := (fposmod(phase_a, 1.0) - 0.5) + (fposmod(phase_b, 1.0) - 0.5) * 0.6
		raw *= 0.65 + 0.35 * sin(t * duration * TAU * 23.0)  # tremor gutural
		raw += randf_range(-0.25, 0.25)
		low += 0.16 * (raw - low)
		out[i] = low * minf(t * 8.0, 1.0) * (1.0 - t) * volume * 2.4
	return out


## Sino rachado: parciais inarmônicas com decaimentos diferentes.
static func bell(duration: float, base_freq: float, volume: float) -> PackedFloat32Array:
	var partials := [1.0, 2.76, 5.4, 8.93, 1.48]
	var gains := [1.0, 0.55, 0.3, 0.15, 0.4]
	var count := int(duration * RATE)
	var out := PackedFloat32Array()
	out.resize(count)
	for i: int in count:
		var seconds := float(i) / RATE
		var value := 0.0
		for p: int in partials.size():
			value += sin(seconds * TAU * base_freq * float(partials[p])) * float(gains[p]) \
				* exp(-seconds * (1.4 + float(p) * 1.1))
		out[i] = value * volume * 0.4 * minf(float(i) / 20.0, 1.0) * minf(float(count - i) / 400.0, 1.0)
	return out


## Ambiente em loop: vento baixo que sobe e desce + zumbido grave.
## As frequências são múltiplos de 1/duração, então o loop fecha sem estalo.
static func ambience(duration: float, volume: float) -> PackedFloat32Array:
	var count := int(duration * RATE)
	var out := PackedFloat32Array()
	out.resize(count)
	var low := 0.0
	var low_2 := 0.0
	for i: int in count:
		var seconds := float(i) / RATE
		var cycle := seconds / duration
		var gust := 0.55 + 0.3 * sin(cycle * TAU) + 0.15 * sin(cycle * TAU * 3.0 + 1.3)
		var alpha := 1.0 - exp(-TAU * (180.0 + 320.0 * gust) / RATE)
		low += alpha * (randf_range(-1.0, 1.0) - low)
		low_2 += alpha * (low - low_2)
		var drone := sin(seconds * TAU * 55.0) * 0.5 + sin(seconds * TAU * 82.5) * 0.3 \
			+ sin(seconds * TAU * 41.25) * 0.4
		drone *= 0.6 + 0.4 * sin(cycle * TAU * 2.0)
		out[i] = (low_2 * gust * 2.2 + drone * 0.11) * volume
	# Cruza o fim com o começo para o ruído fechar o loop.
	var fade := int(0.4 * RATE)
	for i: int in fade:
		var w := float(i) / float(fade)
		out[i] = out[i] * w + out[count - fade + i] * (1.0 - w)
	out.resize(count - fade)
	return out
