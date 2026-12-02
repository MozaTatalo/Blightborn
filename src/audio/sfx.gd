extends Node
## Autoload [code]Sfx[/code]: toca efeitos sonoros por nome.
##
## Hoje os sons são gerados por [SoundSynth]. Quando existirem arquivos em
## assets/audio/sfx, basta trocar o que [method _build_library] registra: quem
## chama [method play] não muda.

const VOICES := 10
const AMBIENCE_VOLUME_DB := -15.0

## Calado (servidor): ninguém ouve.
var muted: bool = false

var _library: Dictionary = {}  # StringName -> AudioStream
var _voices: Array[AudioStreamPlayer] = []
var _next_voice: int = 0
var _ambience: AudioStreamPlayer


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_library()
	for i: int in VOICES:
		var voice := AudioStreamPlayer.new()
		add_child(voice)
		_voices.append(voice)
	_ambience = AudioStreamPlayer.new()
	_ambience.stream = SoundSynth.to_stream(SoundSynth.ambience(8.0, 0.8), true)
	_ambience.volume_db = AMBIENCE_VOLUME_DB
	add_child(_ambience)
	_ambience.play()


## Toca o som [param id]. A altura varia um pouco a cada vez para não cansar.
func play(id: StringName, volume_db: float = 0.0, pitch: float = 1.0) -> void:
	if muted:
		return
	var stream: AudioStream = _library.get(id)
	if stream == null:
		push_warning("Sfx: som '%s' não existe." % id)
		return
	var voice := _voices[_next_voice]
	_next_voice = (_next_voice + 1) % VOICES
	voice.stream = stream
	voice.volume_db = volume_db
	voice.pitch_scale = pitch * randf_range(0.92, 1.08)
	voice.play()


func _build_library() -> void:
	var s := SoundSynth
	_add(&"swing", s.noise(0.16, 900.0, 3600.0, 0.55, true))
	_add(&"swing_heavy", s.noise(0.26, 500.0, 2600.0, 0.8, true))
	_add(&"hit", s.mix(s.tone(0.12, 190.0, 60.0, 5.0, 0.8), s.noise(0.09, 5200.0, 1200.0, 0.7, false)))
	_add(&"hit_heavy", s.mix(s.tone(0.24, 130.0, 38.0, 4.0, 0.95), s.noise(0.16, 4200.0, 600.0, 0.9, false)))
	_add(&"hurt", s.mix(s.tone(0.28, 120.0, 45.0, 4.0, 0.7, true), s.noise(0.12, 2200.0, 400.0, 0.8, false)))
	_add(&"dodge", s.noise(0.2, 400.0, 1500.0, 0.4, true))
	_add(&"evade", s.mix(s.tone(0.3, 880.0, 1320.0, 6.0, 0.25), s.tone(0.3, 1320.0, 1980.0, 8.0, 0.12)))
	_add(&"step", s.noise(0.05, 700.0, 200.0, 0.5, false))
	_add(&"deny", s.tone(0.09, 150.0, 110.0, 3.0, 0.3, true))
	_add(&"growl", s.growl(0.5, 78.0, 0.25, 0.8))
	_add(&"enemy_swing", s.noise(0.2, 300.0, 1500.0, 0.6, true))
	_add(&"enemy_death", s.mix(s.growl(0.7, 70.0, 0.6, 0.9), s.noise(0.3, 1800.0, 300.0, 0.5, false)))
	_add(&"spawn", s.mix(s.noise(0.5, 150.0, 600.0, 0.8, true), s.tone(0.5, 50.0, 70.0, 2.0, 0.4)))
	_add(&"hero_death", s.mix(s.tone(1.4, 95.0, 28.0, 2.5, 0.8, true), s.bell(1.4, 98.0, 0.6)))
	_add(&"bolt", s.mix(s.noise(0.12, 2400.0, 5200.0, 0.5, true), s.tone(0.1, 520.0, 260.0, 6.0, 0.25)))
	_add(&"skill_cast", s.mix(s.tone(0.32, 330.0, 660.0, 5.0, 0.35), s.noise(0.3, 600.0, 3000.0, 0.45, true)))
	_add(&"skill_ult", s.mix(s.bell(1.2, 196.0, 0.7), s.mix(s.tone(0.6, 110.0, 440.0, 3.0, 0.5), s.noise(0.5, 300.0, 2400.0, 0.6, true))))
	_add(&"bell", s.bell(2.4, 147.0, 0.9))


func _add(id: StringName, samples: PackedFloat32Array) -> void:
	_library[id] = SoundSynth.to_stream(samples)
