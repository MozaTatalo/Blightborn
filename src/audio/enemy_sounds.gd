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
	&"windup": &"windup", &"spit_windup": &"windup", &"slam_windup": &"windup", &"raise": &"raise",
	&"exhume_windup": &"exhume",
	&"strike": &"strike", &"slam_strike": &"slam",
	&"spit_near": &"spit", &"spit_mid": &"spit", &"spit_far": &"spit",
	&"burrow": &"burrow", &"spawn": &"spawn", &"dead": &"death", &"knockdown": &"fall",
}

## Voz -> momento -> [som, volume dB, altura]. Momento ausente: calado.
## Italo (2026-12-10): bicho comum NÃO grunhe, nem ao nascer nem ao morrer
## (Carcaça e Vigia nascem com som de terra remexida)
## (na morte fica só o corpo batendo no chão); rugido só nos chefes
## (Colosso e Mãe das Carcaças).
const VOICES: Dictionary[StringName, Dictionary] = {
	&"husk": {
		&"strike": [&"claw_swing_heavy", -6.0, 1.0],
		&"spit": [&"spit", -8.0, 1.0], &"spawn": [&"spawn_earth", -5.0, 1.0],
		&"fall": [&"knockdown", -12.0, 1.1],
	},
	&"watcher": {
		&"strike": [&"claw_swing_heavy", -6.0, 1.1],
		&"spit": [&"watcher_shard", -6.0, 1.0], &"spawn": [&"spawn_earth", -5.0, 1.0],
		&"fall": [&"knockdown", -12.0, 1.1],
	},
	# Coveiro. Italo (2026-12-16): afundar = burrow_sink 6, invocar com a
	# chama = summon_flame 7 (fogo mágico subindo), Desenterrar = mão
	# rasgando a terra (exhume_dig 4) + o puxão (EXTRA). Surgir da terra
	# = terra estourando (burrow_emerge2 5) com o monte de terra arremessado
	# (burrow_emerge3 8, EXTRA) logo depois: ele escolheu os dois.
	&"digger": {
		&"strike": [&"digger_shovel", -4.0, 1.0], &"slam": [&"digger_slam", -2.0, 1.0],
		&"burrow": [&"burrow_sink", -4.0, 1.0], &"spit": [&"spit", -8.0, 0.9],
		&"spawn": [&"burrow_emerge2", -3.0, 1.0],
		&"raise": [&"summon_flame", -4.0, 1.0], &"exhume": [&"exhume_dig", -4.0, 1.0],
		&"fall": [&"knockdown", -8.0, 0.9],
	},
	# Carrasco: a voz antiga do Coveiro (sem a chama da invocação).
	&"executioner": {
		&"strike": [&"digger_shovel", -4.0, 1.0], &"slam": [&"digger_slam", -2.0, 1.0],
		&"spit": [&"spit", -8.0, 0.9], &"spawn": [&"digger_burrow", -6.0, 1.1],
		&"fall": [&"knockdown", -8.0, 0.9],
	},
	&"colossus": {
		&"strike": [&"claw_swing_heavy", -3.0, 0.75],
		&"spit": [&"spit", -6.0, 0.8], &"spawn": [&"colossus_roar", -6.0, 1.0],
		&"death": [&"boss_death", -2.0, 1.0], &"fall": [&"boss_stomp", -4.0, 1.0],
	},
	&"mother": {
		&"strike": [&"claw_swing_heavy", -3.0, 0.7],
		&"spit": [&"spit", -6.0, 0.75], &"spawn": [&"colossus_roar", -5.0, 0.9],
		&"death": [&"boss_death", 0.0, 0.9], &"fall": [&"boss_stomp", -3.0, 0.9],
	},
	&"raider": {
		&"strike": [&"raider_hit", -5.0, 1.0], &"death": [&"knockdown", -6.0, 1.0],
		&"fall": [&"knockdown", -10.0, 1.0],
	},
}


## Som a mais, depois do primeiro: voz -> momento -> [som, dB, altura,
## segundos depois]. Desenterrar: o puxão sai quando a Carcaça desponta da
## terra (quadro 12 de 24 da antecipação, a 10 quadros/s).
const EXTRA: Dictionary[StringName, Dictionary] = {
	&"digger": {
		&"exhume": [&"exhume_pull", -3.0, 1.0, 1.15],
		&"spawn": [&"burrow_emerge3", -6.0, 1.0, 0.08],
	},
}


## Som do golpe do herói acertando cada voz: [som, volume dB, camada por
## baixo (ou vazio), volume da camada]. Italo (2026-12-09) escolheu o hit de
## jogo pesado nº 6 ("hit_enemy") para TODOS os inimigos.
const MATERIAL: Dictionary[StringName, Array] = {
	&"husk": [&"hit_enemy", -7.0, &"", 0.0], &"digger": [&"hit_enemy", -7.0, &"", 0.0], &"executioner": [&"hit_enemy", -7.0, &"", 0.0],
	&"watcher": [&"hit_enemy", -7.0, &"", 0.0], &"raider": [&"hit_enemy", -7.0, &"", 0.0],
	&"colossus": [&"hit_enemy", -6.0, &"", 0.0], &"mother": [&"hit_enemy", -6.0, &"", 0.0],
}
## Enquanto o som novo não existe, vale o antigo.
const OLDER: Dictionary[StringName, StringName] = {&"hit_meat": &"hit_flesh", &"hit_meat_big": &"hit_flesh_big"}

## Corpo batendo no chão na morte: [som, volume dB, altura, segundos depois
## do início da morte]. O tempo é o quadro em que o corpo encosta no chão na
## animação "dead" (Carcaça e derivados: quadro 5 a 10 qps; Coveiro: quadro 8 a 9 qps).
const BODY_FALL: Dictionary[StringName, Array] = {
	&"husk": [&"body_thud", -3.0, 1.0, 0.50], &"digger": [&"body_thud", -1.0, 0.9, 0.88],
	&"executioner": [&"body_thud", -1.0, 0.9, 0.88],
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
	var extra: Array = EXTRA.get(voice, {}).get(moment, [])
	if not extra.is_empty() and enemy.is_inside_tree():
		enemy.get_tree().create_timer(extra[3], false).timeout.connect(Sfx.play.bind(extra[0], extra[1], extra[2]))
	if moment == &"death":
		_body_fall(enemy, voice)


## O corpo encosta no chão um pouco depois de a morte começar.
static func _body_fall(enemy: Node, voice: StringName) -> void:
	var fall: Array = BODY_FALL.get(voice, [])
	if fall.is_empty() or not Sfx.has_sound(fall[0]) or not enemy.is_inside_tree():
		return
	enemy.get_tree().create_timer(fall[3], false).timeout.connect(Sfx.play.bind(fall[0], fall[1], fall[2]))
