class_name HeroState
extends State
## Base dos estados do herói: dá acesso tipado ao [Hero] e regras comuns.

var hero: Hero


func _setup() -> void:
	hero = actor as Hero
	assert(hero != null, "%s precisa de um Hero como actor." % name)


## Checa habilidade, esquiva, pulo e ataque (nessa prioridade). Retorna
## [code]true[/code] se pediu transição, para o estado chamador parar o próprio frame.
func try_combat_actions() -> bool:
	if try_signature() or try_skill() or try_dodge() or try_jump():
		return true
	if hero.input_buffer.consume(&"attack") and not hero.combo.is_empty():
		return try_attack(0)
	return false


## Ataque segurado com carga do recurso próprio: queima 1 carga e solta a
## assinatura do herói (no Aurélio, Atiçar queimando 1 Brasa). Só no chão. Roda no estado Skill,
## sem mana e sem recarga, e sem a invulnerabilidade das habilidades.
func try_signature() -> bool:
	if not hero.grounded or not hero.signature.wants_fire():
		return false
	var skill := hero.signature.fire()
	if skill == null:
		return false
	hero.input_buffer.consume(&"attack")
	transition_to(&"Skill", {"skill": skill, "signature": true})
	return true


## Esquiva se houver pedido no buffer e a recarga acabou.
func try_dodge() -> bool:
	if not hero.input_buffer.is_buffered(&"dodge") or not hero.can_dodge():
		return false
	hero.input_buffer.consume(&"dodge")
	transition_to(&"Dodge")
	return true


## Pula se houver pedido no buffer e chão (ou beirada recém-deixada) sob os
## pés. Com "baixo" apertado em cima de uma plataforma, desce por ela.
func try_jump() -> bool:
	if not hero.input_buffer.is_buffered(&"jump") or not hero.can_jump():
		return false
	hero.input_buffer.consume(&"jump")
	if hero.input.held(HeroInput.DOWN) and hero.grounded:
		hero.drop_through()
	else:
		hero.jump()
	transition_to(&"Air")
	return true


## Agarra a escada de mão ao alcance: segurando "cima" no pé ou no meio dela
## (inclusive no ar), ou "baixo" parado no topo. Retorna [code]true[/code]
## se agarrou.
func try_climb() -> bool:
	if not hero.can_grab_ladder():
		return false
	var up := hero.input.held(HeroInput.UP)
	var down := hero.input.held(HeroInput.DOWN)
	if up == down:
		return false
	var ladder := Ladder.near(hero, hero.global_position)
	if ladder == null:
		return false
	var feet := hero.global_position.y
	# Subir: tem de haver escada acima dos pés. Descer: só de cima do topo.
	if up and feet <= ladder.top_y() + 6.0:
		return false
	if down and (not hero.grounded or feet > ladder.top_y() + 6.0):
		return false
	if down and ladder.height >= ClimbTopState.reach() + 8.0:
		# Entra por cima: desce pela beira (a chegada ao topo ao contrário).
		transition_to(&"ClimbTop", {"top": Vector2(ladder.foot_global().x, ladder.top_y()), "down": true})
		return true
	if down:
		hero.global_position.y = ladder.top_y() + 2.0
	transition_to(&"Climb")
	return true


## Começa o gesto pedido no buffer (teclas 1 a 5), se o herói tem um naquela
## casa. Só vale parado no chão: quem chama são os estados Idle e Emote.
func try_emote() -> bool:
	for index: int in Hero.EMOTE_ACTIONS.size():
		if not hero.input_buffer.consume(Hero.EMOTE_ACTIONS[index]):
			continue
		if hero.emote_at(index) == null or not hero.grounded:
			return false
		transition_to(&"Emote", {"index": index})
		return true
	return false


## Para onde ir quando uma ação termina: no ar, parado ou andando.
func rest_state() -> StringName:
	if not hero.grounded:
		return &"Air"
	return &"Idle" if hero.get_move_input().is_zero_approx() else &"Move"


## Solta a habilidade pedida no buffer, se ela já recarregou e houver mana.
## Só com os pés no chão ou numa plataforma (pedido do Italo, 2026-12-09):
## no ar o aperto NÃO é consumido, fica no buffer (0,2 s) e sai no pouso se
## ele tocar o chão a tempo; senão some, sem gastar mana nem recarga.
func try_skill() -> bool:
	for index: int in Hero.SKILL_ACTIONS.size():
		if not hero.input_buffer.is_buffered(Hero.SKILL_ACTIONS[index]):
			continue
		if not hero.grounded:
			hero.deny_skill(index)
			return false
		hero.input_buffer.consume(Hero.SKILL_ACTIONS[index])
		var skill := hero.skill_at(index)
		# Com todas as cargas queimadas, a casa despertada solta a versão
		# despertada (Aurélio: a Pira da Vila), que consome o bônus.
		var awakened := skill != null and hero.signature.awakens(index)
		if awakened:
			skill = hero.signature.data.awakened
		if skill == null or hero.skill_cooldown_left(index) > 0.0 or not hero.mana.try_spend(skill.mana_cost()):
			return false
		hero.start_skill_cooldown(index)
		if awakened:
			hero.signature.consume_burn()
		transition_to(&"Skill", {"skill": skill})
		return true
	return false


## Aperto de habilidade logo depois de um golpe (até [member Hero.skill_rescue]
## segundos de tranco ou de queda, [param elapsed]): a habilidade sai mesmo
## assim e o dano daquele golpe é devolvido. É o que garante a regra "apertou
## e valeu, nada para": no mesmo quadro o golpe pode ser julgado antes do
## aperto, e no online o aperto chega ao servidor alguns passos depois.
func try_skill_rescue(elapsed: float) -> bool:
	if elapsed > hero.skill_rescue or not try_skill():
		return false
	hero.undo_last_hit()
	return true


## Começa o golpe [param combo_index] do combo. ↑ + Z e ↓ + Z no chão só
## valem no meio de um combo (pedido do Italo); no ar, ↓ + Z abre direto o
## golpe para baixo do ar.
func try_attack(combo_index: int) -> bool:
	if combo_index == 0 and not hero.grounded and hero.held_directional() == Hero.TAP_DOWN \
			and hero.directional_attack(Hero.TAP_DOWN, true) != null:
		transition_to(&"Attack", {"directional": Hero.TAP_DOWN, "combo_index": 0})
		return true
	transition_to(&"Attack", {"combo_index": combo_index})
	return true
