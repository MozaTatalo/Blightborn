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
	if try_skill() or try_dodge() or try_jump():
		return true
	if hero.input_buffer.consume(&"attack") and not hero.combo.is_empty():
		return try_attack(0)
	return false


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
func try_skill() -> bool:
	for index: int in Hero.SKILL_ACTIONS.size():
		if not hero.input_buffer.consume(Hero.SKILL_ACTIONS[index]):
			continue
		var skill := hero.skill_at(index)
		if skill == null or hero.skill_cooldown_left(index) > 0.0 or not hero.mana.try_spend(skill.mana_cost()):
			return false
		hero.start_skill_cooldown(index)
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


## Começa o golpe [param combo_index] do combo. Abrindo o combo com a seta
## para cima (no chão) ou para baixo segurada, sai o golpe direcional dela.
func try_attack(combo_index: int) -> bool:
	var tap := hero.held_directional() if combo_index == 0 else 0
	if tap == Hero.TAP_UP and not hero.grounded:
		tap = 0  # no ar não há de onde subir: vira o golpe aéreo comum
	if tap != 0 and hero.directional_attack(tap) != null:
		hero.input_buffer.consume(&"jump")
		transition_to(&"Attack", {"directional": tap, "combo_index": 0})
		return true
	transition_to(&"Attack", {"combo_index": combo_index})
	return true
