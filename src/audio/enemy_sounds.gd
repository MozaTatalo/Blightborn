class_name EnemySounds
extends RefCounted
## Som de cada inimigo, escolhido pela animação que ele começou.
##
## Cada inimigo tem uma voz ([member Enemy.voice]); a voz diz qual som cada
## momento toca (antecipação, golpe, cuspe, morte...). Usado tanto pelo
## inimigo que roda a lógica quanto pelo boneco do cliente online
## ([code]remote_enemies.gd[/code]), então os dois soam igual.

## Animação -> momento.
const MOMENTS: Dictionary[StringName, StringName] = {
	&"windup": &"windup", &"spit_windup": &"windup", &"slam_windup": &"windup", &"raise": &"windup",
	&"strike": &"strike", &"slam_strike": &"slam",
	&"spit_near": &"spit", &"spit_mid": &"spit", &"spit_far": &"spit",
	&"burrow": &"burrow", &"spawn": &"spawn", &"dead": &"death", &"knockdown": &"fall",
}

## Voz -> momento -> [som, volume dB, altura]. Momento ausente: calado.
## Grunhido só ao surgir e ao morrer (Italo, 2026-12-09: grunhiam demais).
const VOICES: Dictionary[StringName, Dictionary] = {
	&"husk": {
		&"strike": [&"husk_claw", -6.0, 1.0],
		&"spit": [&"spit", -8.0, 1.0], &"spawn": [&"husk_growl", -8.0, 1.0],
		&"death": [&"husk_death", -4.0, 1.0], &"fall": [&"knockdown", -12.0, 1.1],
	},
	&"watcher": {
		&"strike": [&"husk_claw", -6.0, 1.1],
		&"spit": [&"watcher_shard", -6.0, 1.0], &"spawn": [&"husk_growl", -9.0, 1.2],
		&"death": [&"husk_death", -4.0, 1.15], &"fall": [&"knockdown", -12.0, 1.1],
	},
	&"digger": {
		&"strike": [&"digger_shovel", -4.0, 1.0], &"slam": [&"digger_slam", -2.0, 1.0],
		&"burrow": [&"digger_burrow", -4.0, 1.0], &"spit": [&"spit", -8.0, 0.9],
		&"spawn": [&"digger_burrow", -6.0, 1.1], &"death": [&"husk_death", -3.0, 0.8],
		&"fall": [&"knockdown", -8.0, 0.9],
	},
	&"colossus": {
		&"strike": [&"husk_claw", -3.0, 0.75],
		&"spit": [&"spit", -6.0, 0.8], &"spawn": [&"colossus_roar", -6.0, 1.0],
		&"death": [&"boss_death", -2.0, 1.0], &"fall": [&"boss_stomp", -4.0, 1.0],
	},
	&"mother": {
		&"strike": [&"husk_claw", -3.0, 0.7],
		&"spit": [&"spit", -6.0, 0.75], &"spawn": [&"colossus_roar", -5.0, 0.9],
		&"death": [&"boss_death", 0.0, 0.9], &"fall": [&"boss_stomp", -3.0, 0.9],
	},
	&"raider": {
		&"strike": [&"raider_hit", -5.0, 1.0], &"death": [&"knockdown", -6.0, 1.0],
		&"fall": [&"knockdown", -10.0, 1.0],
	},
}


## Material de cada voz: decide o som do golpe do herói acertando.
## [som, volume dB, camada de carne por baixo (ou vazio), volume da camada].
## Italo (2026-12-09): o acerto tem que soar como lâmina batendo em carne;
## osso e armadura levam a carne baixinho por baixo.
const MATERIAL: Dictionary[StringName, Array] = {
	&"husk": [&"hit_meat", -2.0, &"", 0.0], &"digger": [&"hit_meat", -2.0, &"", 0.0],
	&"watcher": [&"hit_bone", -3.0, &"hit_meat", -9.0], &"raider": [&"hit_armor", -3.0, &"hit_meat", -8.0],
	&"colossus": [&"hit_meat_big", -1.0, &"", 0.0], &"mother": [&"hit_meat_big", -1.0, &"", 0.0],
}
## Enquanto o som novo não existe, vale o antigo.
const OLDER: Dictionary[StringName, StringName] = {&"hit_meat": &"hit_flesh", &"hit_meat_big": &"hit_flesh_big"}

## Corpo batendo no chão na morte: [som, volume dB, altura, segundos depois
## do início da morte]. O tempo é o quadro em que o corpo encosta no chão na
## animação "dead" (Carcaça e derivados: quadro 5 a 10 qps; Coveiro: quadro 8 a 9 qps).
const BODY_FALL: Dictionary[StringName, Array] = {
	&"husk": [&"body_fall", -4.0, 1.0, 0.50], &"digger": [&"body_fall", -2.0, 0.9, 0.88],
	&"watcher": [&"body_fall_bone", -4.0, 1.0, 0.50], &"raider": [&"body_fall_armor", -4.0, 1.0, 0.50],
	&"colossus": [&"body_fall_big", -1.0, 1.0, 0.52], &"mother": [&"body_fall_big", 0.0, 0.9, 0.55],
}


## Som do golpe acertando [param target]: pelo material da voz; sem voz
## (boneco de treino, palha) fica o acerto seco de antes. Devolve
## [som, dB] ou [som, dB, camada, dB da camada].
static func hit_sound(target: Node) -> Array:
	var voice: Variant = target.get(&"voice") if target != null else null
	if voice == null:
		return [&"hit", 0.0]
	var entry: Array = MATERIAL.get(voice, [])
	if entry.is_empty():
		return [&"hit", 0.0]
	var out: Array = [_available(entry[0]), entry[1]]
	if entry[2] != &"":
		out.append_array([_available(entry[2]), entry[3]])
	if not Sfx.has_sound(out[0]):
		return [&"hit", 0.0]
	return out


static func _available(sound: StringName) -> StringName:
	if not Sfx.has_sound(sound) and OLDER.has(sound):
		return OLDER[sound]
	return sound


## Toca o som do momento que [param animation] marca, na voz de [param enemy].
static func play(enemy: Node, animation: StringName) -> void:
	var moment: StringName = MOMENTS.get(animation, &"")
	if moment == &"":
		return
	var voice: StringName = enemy.get(&"voice") if enemy.get(&"voice") != null else &"husk"
	var sound: Array = VOICES.get(voice, VOICES[&"husk"]).get(moment, [])
	if not sound.is_empty():
		Sfx.play(sound[0], sound[1], sound[2])
	if moment == &"death":
		_body_fall(enemy, voice)


## O corpo encosta no chão um pouco depois de a morte começar.
static func _body_fall(enemy: Node, voice: StringName) -> void:
	var fall: Array = BODY_FALL.get(voice, [])
	if fall.is_empty() or not Sfx.has_sound(fall[0]) or not enemy.is_inside_tree():
		return
	enemy.get_tree().create_timer(fall[3], false).timeout.connect(Sfx.play.bind(fall[0], fall[1], fall[2]))
