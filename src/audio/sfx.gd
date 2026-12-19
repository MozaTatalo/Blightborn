extends Node
## Autoload [code]Sfx[/code]: toca efeitos sonoros por nome.
##
## Cada som tem várias versões gravadas (assets/audio/sfx/<id>/, listadas em
## [SfxManifest], geradas com o Stable Audio Open). A cada toque sorteia uma
## versão diferente da última e varia um pouco a altura, para golpes seguidos
## nunca soarem iguais. Nomes antigos continuam valendo por [constant ALIASES];
## um nome sem arquivo cai no som sintetizado de [SoundSynth].

const VOICES := 16
const AMBIENCE_VOLUME_DB := -14.0
const AMBIENCE_FADE := 1.5
## Quanto a altura pode variar para cima ou para baixo a cada toque.
const PITCH_JITTER := 0.08

## Só estes sorteiam a versão e variam a altura (golpe, acerto, passo e os
## inimigos, onde a repetição cansa). Todo o resto toca sempre a mesma
## versão, na altura pedida (Italo, 2026-12-09: pulo, esquiva, interface,
## habilidades e brasa com som único e fixo).
const VARIED: Array[StringName] = [
	&"swing", &"swing_heavy", &"hit", &"hit_heavy", &"hit_flesh", &"hit_bone", &"hit_armor",
	&"hit_flesh_big", &"hit_meat", &"hit_meat_big", &"hit_enemy", &"body_thud", &"hurt_impact", &"step_stone", &"step_dirt", &"step_wood", &"climb", &"land",
	&"husk_claw", &"claw_bone", &"husk_death", &"husk_growl", &"spit", &"spawn", &"spawn_earth", &"watcher_shard",
	&"shard_break", &"digger_shovel", &"digger_slam", &"digger_burrow", &"raider_hit",
	&"colossus_roar", &"boss_stomp",
]
## Som fixo: qual versão (1, 2, 3...) vale. Sem entrada = a 1.
const CHOSEN: Dictionary[StringName, int] = {
	&"knockdown": 2, &"getup": 3, &"fire_inferno": 2, &"fire_global": 2,
	&"fire_x_burst": 2, &"blade_wave": 2, &"dodge_dark": 1, &"dodge": 2, &"dodge_soft": 6, &"getup_dark": 8,
	&"fire_swirl2": 4, &"fire_wave2": 1, &"grave_burst2": 2, &"fire_slash": 2, &"ignite_sizzle": 5, &"burn_loop": 1,
	&"body_fall": 5, &"spit_hit": 3, &"body_fall_dry": 2, &"claw_swing_heavy": 5, &"burrow_sink": 6, &"summon_flame": 7, &"exhume_dig": 4, &"exhume_pull": 6, &"burrow_emerge2": 5, &"burrow_emerge3": 8, &"body_fall_bone": 6, &"body_fall_armor": 2, &"body_fall_big": 4,
	# 14ª leva (Contrafogo, Passo de Cinza, parada da Suprema): PROVISÓRIAS,
	# escolhidas pela medida do som (ataque e duração), sem ouvir. O Italo escolhe.
	&"chain_cast": 6, &"chain_yank": 3, &"ash_vanish": 4, &"ash_rise": 1, &"super_flash": 6, &"super_inhale": 1,
}

## Nomes antigos (quem chama) -> som novo. Um mesmo nome pode servir a vários lugares.
const ALIASES: Dictionary[StringName, StringName] = {
	&"hurt": &"hurt_impact",
	&"growl": &"husk_growl",
	&"enemy_swing": &"husk_claw",
	&"enemy_death": &"husk_death",
	&"deny": &"ui_deny",
}

## Som que reaproveita outra versão de um som existente: id -> [som, versão].
## A rajada do avanço (A) é da mesma família dos cortes em brasa do D, que o
## Italo adorou, mas numa versão diferente para não soar igual.
const BORROWED: Dictionary[StringName, Array] = {
	&"fire_dash": [&"fire_slash", 4],
	&"hit_enemy": [&"hit_game_heavy", 6],  # acerto em inimigo (Italo escolheu)
	&"body_thud": [&"body_drop", 2],  # corpo caindo no chão (Italo escolheu; um baque só)
}

## Som sorteado entre versões de sons diferentes: id -> [[som, versão], ...].
## Nascer da Carcaça e do Vigia (Italo, 2026-12-10): as 6 terras curtas e a
## terra nº 3 do Coveiro.
const POOLS: Dictionary[StringName, Array] = {
	&"spawn_earth": [
		[&"spawn_dirt_short", 1], [&"spawn_dirt_short", 2], [&"spawn_dirt_short", 3],
		[&"spawn_dirt_short", 4], [&"spawn_dirt_short", 5], [&"spawn_dirt_short", 6],
		[&"digger_burrow", 3],
	],
}

## Som novo ainda sem arquivo -> som sintetizado parecido.
const SYNTH_FALLBACK: Dictionary[StringName, StringName] = {
	&"hurt_impact": &"hurt", &"husk_growl": &"growl", &"husk_claw": &"enemy_swing", &"claw_bone": &"enemy_swing", &"claw_swing_heavy": &"enemy_swing",
	&"husk_death": &"enemy_death", &"ui_deny": &"deny", &"jump": &"dodge", &"dodge_dark": &"dodge", &"dodge_soft": &"dodge", &"getup_dark": &"dodge", &"land": &"step",
	&"step_stone": &"step", &"step_dirt": &"step", &"step_wood": &"step", &"climb": &"step",
	&"knockdown": &"hit_heavy", &"getup": &"dodge", &"level_up": &"bell", &"ui_move": &"step",
	&"ui_open": &"step", &"ui_confirm": &"bell", &"ui_buy": &"step", &"gate_open": &"bell",
	&"spit": &"enemy_swing", &"watcher_shard": &"enemy_swing", &"shard_break": &"enemy_swing",
	&"spit_hit": &"hit", &"digger_shovel": &"enemy_swing", &"digger_slam": &"hit_heavy",
	&"digger_burrow": &"spawn", &"raider_hit": &"enemy_swing", &"colossus_roar": &"growl",
	&"boss_stomp": &"hit_heavy", &"bandage": &"evade", &"ui_back": &"step", &"boss_death": &"enemy_death", &"ember_gain": &"skill_cast",
	&"ember_ready": &"skill_cast", &"ember_1": &"skill_cast", &"ember_2": &"skill_cast",
	&"ember_3": &"skill_ult", &"fire_eruption": &"skill_ult", &"fire_inferno": &"skill_ult",
	&"fire_global": &"skill_ult", &"fire_spin": &"skill_cast", &"fire_swirl": &"skill_cast",
	&"fire_x_burst": &"skill_cast", &"blade_wave": &"swing_heavy", &"grave_burst": &"skill_cast",
	&"hit_flesh": &"hit", &"fire_swirl2": &"skill_cast", &"fire_wave2": &"swing_heavy",
	&"grave_burst2": &"skill_cast", &"fire_slash": &"swing", &"ignite_sizzle": &"skill_cast", &"hit_bone": &"hit", &"hit_armor": &"hit", &"hit_flesh_big": &"hit_heavy",
}

## Calado (servidor): ninguém ouve.
var muted: bool = false
## Chão da sala atual (ver [member RoomLayout.floor]): escolhe o som do passo.
var ground: StringName = &"stone"

var _variants: Dictionary = {}  # StringName -> Array[AudioStream]
var _last: Dictionary = {}  # StringName -> int (última versão tocada)
var _synth: Dictionary = {}  # StringName -> AudioStream (reserva)
var _voices: Array[AudioStreamPlayer] = []
var _next_voice: int = 0
var _ambience: AudioStreamPlayer
var _ambience_id: StringName = &""
var _ambience_tween: Tween
var _loops: Dictionary = {}  # StringName -> {"player": AudioStreamPlayer, "count": int}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	# O servidor não toca nada: não carrega os sons (são a maior parte da memória dele).
	if _silent_process():
		muted = true
	else:
		_load_files()
		_build_synth()
	for i: int in VOICES:
		var voice := AudioStreamPlayer.new()
		add_child(voice)
		_voices.append(voice)
	_ambience = AudioStreamPlayer.new()
	_ambience.volume_db = AMBIENCE_VOLUME_DB
	add_child(_ambience)
	set_ambience(&"ambience_world")


## Toca o som [param id]. Sorteia uma versão e varia a altura um pouco.
func play(id: StringName, volume_db: float = 0.0, pitch: float = 1.0) -> void:
	if muted:
		return
	id = ALIASES.get(id, id)
	var stream: AudioStream = null
	if BORROWED.has(id):
		var list: Array = _variants.get(BORROWED[id][0], [])
		if not list.is_empty():
			stream = list[clampi(BORROWED[id][1] - 1, 0, list.size() - 1)]
	elif POOLS.has(id):
		stream = _pick_pool(id)
	else:
		stream = _pick(id)
	if stream == null:
		stream = _synth.get(SYNTH_FALLBACK.get(id, id))
	if stream == null:
		push_warning("Sfx: som '%s' não existe." % id)
		return
	var voice := _voices[_next_voice]
	_next_voice = (_next_voice + 1) % VOICES
	voice.stream = stream
	voice.volume_db = volume_db
	var jitter := PITCH_JITTER if id in VARIED else 0.0
	voice.pitch_scale = pitch * randf_range(1.0 - jitter, 1.0 + jitter)
	voice.play()


## Som do passo no chão da sala atual.
func footstep() -> StringName:
	var id := StringName("step_" + String(ground))
	return id if _variants.has(id) else &"step_stone"


## Existe som gravado com esse nome?
func has_sound(id: StringName) -> bool:
	id = ALIASES.get(id, id)
	if POOLS.has(id):
		return _variants.has(POOLS[id][0][0])
	return _variants.has(BORROWED[id][0] if BORROWED.has(id) else id)


## Começa (ou soma mais um pedido a) um som contínuo [param id], como o
## crepitar de quem está pegando fogo. Toca uma vez só por mais pedidos que
## haja; para quando todos chamarem [method loop_end].
func loop_begin(id: StringName, volume_db: float = -10.0) -> void:
	if muted:
		return
	var entry: Dictionary = _loops.get(id, {})
	if entry.is_empty():
		var stream := _pick(id)
		if stream == null:
			return
		if stream is AudioStreamOggVorbis:
			(stream as AudioStreamOggVorbis).loop = true
		var player := AudioStreamPlayer.new()
		player.stream = stream
		player.volume_db = volume_db
		add_child(player)
		player.play()
		entry = {"player": player, "count": 0}
		_loops[id] = entry
	entry["count"] += 1


func loop_end(id: StringName) -> void:
	var entry: Dictionary = _loops.get(id, {})
	if entry.is_empty():
		return
	entry["count"] -= 1
	if entry["count"] > 0:
		return
	_loops.erase(id)
	var player: AudioStreamPlayer = entry["player"]
	var fade := create_tween()
	fade.tween_property(player, ^"volume_db", -60.0, 0.4)
	fade.tween_callback(player.queue_free)


## Troca o som de fundo com fade. [code]&""[/code] silencia.
func set_ambience(id: StringName) -> void:
	if id == _ambience_id or _ambience == null:
		return
	_ambience_id = id
	if _ambience_tween:
		_ambience_tween.kill()
	_ambience_tween = create_tween()
	if _ambience.playing:
		_ambience_tween.tween_property(_ambience, ^"volume_db", -60.0, AMBIENCE_FADE)
	_ambience_tween.tween_callback(_start_ambience.bind(id))


func _start_ambience(id: StringName) -> void:
	_ambience.stop()
	if muted or id == &"":
		return
	var stream := _pick(id)
	if stream == null:
		stream = _synth.get(&"ambience")
	if stream is AudioStreamOggVorbis:
		(stream as AudioStreamOggVorbis).loop = true
	_ambience.stream = stream
	_ambience.volume_db = -60.0
	_ambience.play()
	_ambience_tween = create_tween()
	_ambience_tween.tween_property(_ambience, ^"volume_db", AMBIENCE_VOLUME_DB, AMBIENCE_FADE)


## Sorteia entre as versões de [constant POOLS], sem repetir a última.
func _pick_pool(id: StringName) -> AudioStream:
	var pool: Array = POOLS[id]
	var i := randi() % pool.size()
	if pool.size() > 1 and i == _last.get(id, -1):
		i = (i + 1 + randi() % (pool.size() - 1)) % pool.size()
	_last[id] = i
	var list: Array = _variants.get(pool[i][0], [])
	if list.is_empty():
		return null
	return list[clampi(pool[i][1] - 1, 0, list.size() - 1)]


func _pick(id: StringName) -> AudioStream:
	var list: Array = _variants.get(id, [])
	if list.is_empty():
		return null
	if not id in VARIED:
		return list[clampi(CHOSEN.get(id, 1) - 1, 0, list.size() - 1)]
	var i := randi() % list.size()
	if list.size() > 1 and i == _last.get(id, -1):
		i = (i + 1 + randi() % (list.size() - 1)) % list.size()
	_last[id] = i
	return list[i]


## Este processo é só o servidor (aberto com [code]--server[/code]): sem som.
static func _silent_process() -> bool:
	return OS.get_cmdline_user_args().has("--server") or OS.get_cmdline_args().has("--server") \
		or OS.has_feature("dedicated_server")


func _load_files() -> void:
	for id: StringName in SfxManifest.FILES:
		var list: Array[AudioStream] = []
		for path: String in SfxManifest.FILES[id]:
			var stream := load(path) as AudioStream
			if stream:
				list.append(stream)
		if not list.is_empty():
			_variants[id] = list


## Sons sintetizados: reserva para nomes que ainda não têm arquivo.
func _build_synth() -> void:
	var s := SoundSynth
	_synth[&"swing"] = s.to_stream(s.noise(0.16, 900.0, 3600.0, 0.55, true))
	_synth[&"swing_heavy"] = s.to_stream(s.noise(0.26, 500.0, 2600.0, 0.8, true))
	_synth[&"hit"] = s.to_stream(s.mix(s.tone(0.12, 190.0, 60.0, 5.0, 0.8), s.noise(0.09, 5200.0, 1200.0, 0.7, false)))
	_synth[&"hit_heavy"] = s.to_stream(s.mix(s.tone(0.24, 130.0, 38.0, 4.0, 0.95), s.noise(0.16, 4200.0, 600.0, 0.9, false)))
	_synth[&"hurt"] = s.to_stream(s.mix(s.tone(0.28, 120.0, 45.0, 4.0, 0.7, true), s.noise(0.12, 2200.0, 400.0, 0.8, false)))
	_synth[&"dodge"] = s.to_stream(s.noise(0.2, 400.0, 1500.0, 0.4, true))
	_synth[&"evade"] = s.to_stream(s.mix(s.tone(0.3, 880.0, 1320.0, 6.0, 0.25), s.tone(0.3, 1320.0, 1980.0, 8.0, 0.12)))
	_synth[&"step"] = s.to_stream(s.noise(0.05, 700.0, 200.0, 0.5, false))
	_synth[&"deny"] = s.to_stream(s.tone(0.09, 150.0, 110.0, 3.0, 0.3, true))
	_synth[&"growl"] = s.to_stream(s.growl(0.5, 78.0, 0.25, 0.8))
	_synth[&"enemy_swing"] = s.to_stream(s.noise(0.2, 300.0, 1500.0, 0.6, true))
	_synth[&"enemy_death"] = s.to_stream(s.mix(s.growl(0.7, 70.0, 0.6, 0.9), s.noise(0.3, 1800.0, 300.0, 0.5, false)))
	_synth[&"spawn"] = s.to_stream(s.mix(s.noise(0.5, 150.0, 600.0, 0.8, true), s.tone(0.5, 50.0, 70.0, 2.0, 0.4)))
	_synth[&"hero_death"] = s.to_stream(s.mix(s.tone(1.4, 95.0, 28.0, 2.5, 0.8, true), s.bell(1.4, 98.0, 0.6)))
	_synth[&"bolt"] = s.to_stream(s.mix(s.noise(0.12, 2400.0, 5200.0, 0.5, true), s.tone(0.1, 520.0, 260.0, 6.0, 0.25)))
	_synth[&"skill_cast"] = s.to_stream(s.mix(s.tone(0.32, 330.0, 660.0, 5.0, 0.35), s.noise(0.3, 600.0, 3000.0, 0.45, true)))
	_synth[&"skill_ult"] = s.to_stream(s.mix(s.bell(1.2, 196.0, 0.7), s.mix(s.tone(0.6, 110.0, 440.0, 3.0, 0.5), s.noise(0.5, 300.0, 2400.0, 0.6, true))))
	_synth[&"bell"] = s.to_stream(s.bell(2.4, 147.0, 0.9))
	_synth[&"ambience"] = s.to_stream(s.ambience(8.0, 0.8), true)
