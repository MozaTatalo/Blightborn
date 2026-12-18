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
	if try_riposte() or try_heavy():
		return true
	if hero.input_buffer.consume(&"attack") and not hero.combo.is_empty():
		return try_attack(0)
	return false


## Revide: Z dentro da janela aberta por uma esquiva perfeita
## ([member Hero.riposte_left]) sai como um corte rápido que já lança, virado
## para quem errou o golpe. Vale no chão, uma vez por janela.
func try_riposte() -> bool:
	if hero.riposte_left <= 0.0 or not hero.grounded or not hero.heavies.has(ClassData.RIPOSTE):
		return false
	if not hero.input_buffer.is_buffered(&"attack"):
		return false
	hero.input_buffer.consume(&"attack")
	hero.riposte_left = 0.0
	if hero.riposte_side != 0.0:
		hero.set_facing(Vector2(hero.riposte_side, 0.0))
	transition_to(&"Attack", {"heavy": ClassData.RIPOSTE})
	return true


## Golpe forte pedido no buffer, de fora de um golpe: no chão sai a estocada
## pesada (com ↑ o corte que sobe junto, com ↓ a crava); no ar, o martelo
## (com ↑ o corte que sobe de novo). Ver docs/04_Sistemas/Combate Aereo.md.
func try_heavy() -> bool:
	if not hero.input_buffer.is_buffered(&"heavy"):
		return false
	var key := heavy_route(&"", -1)
	if key == &"":
		hero.input_buffer.consume(&"heavy")
		return false
	hero.input_buffer.consume(&"heavy")
	hero.input_buffer.consume(&"attack")
	transition_to(&"Attack", {"heavy": key})
	return true


## Qual golpe forte sai agora ([ClassData]) ou vazio. [param after]: golpe
## forte em curso (forte não emenda em forte); [param combo_index]: golpe do Z
## no chão em curso (-1 = nenhum). A seta segurada no aperto manda primeiro.
func heavy_route(after: StringName, combo_index: int) -> StringName:
	if after != &"":
		return &""
	var aim := hero.heavy_aim
	var key := &""
	if not hero.grounded:
		key = ClassData.AIR_RISE if aim == Hero.TAP_UP else (ClassData.AIR_STAKE if aim == Hero.TAP_DOWN else ClassData.AIR_HEAVY)
		if key != ClassData.AIR_HEAVY and (hero.combo_has_spent(key) or not hero.heavies.has(key)):
			key = ClassData.AIR_HEAVY
	elif aim == Hero.TAP_UP:
		key = ClassData.RISE
	elif aim == Hero.TAP_DOWN:
		key = ClassData.HEAVY_SLAM
	else:
		match combo_index:
			-1:
				# Correndo, o Forte vira o arrastão (se ainda não saiu neste combo).
				var sweeps := hero.is_sprinting() and hero.heavies.has(ClassData.RUN_HEAVY) \
						and not hero.combo_has_spent(ClassData.RUN_HEAVY)
				key = ClassData.RUN_HEAVY if sweeps else ClassData.HEAVY
			0:
				key = ClassData.LAUNCH
			1:
				key = ClassData.HEAVY_SPIN
			_:
				key = ClassData.HEAVY_SLAM
	if not hero.heavies.has(key) or hero.combo_has_spent(key):
		return &""
	return key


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
##
## As habilidades de sempre só saem com os pés no chão ou numa plataforma
## (pedido do Italo, 2026-12-09): no ar o aperto NÃO é consumido, fica no
## buffer (0,2 s) e sai no pouso se ele tocar o chão a tempo; senão some, sem
## gastar mana nem recarga.
##
## As peças de combo ([member SkillData.airborne]) saem também no ar: livres
## com o combo valendo; sem ter acertado ninguém, uma por pulo. E cada uma
## sai uma vez por combo ([member SkillData.once_per_combo]). Ver
## docs/04_Sistemas/Habilidades no Combo.md.
##
## [param only]: só aceita habilidades deste papel que entram no combo
## ([member SkillData.chains]: a suprema cancelando outra habilidade); vazio =
## qualquer uma.
func try_skill(only: StringName = &"") -> bool:
	for index: int in Hero.SKILL_ACTIONS.size():
		if not hero.input_buffer.is_buffered(Hero.SKILL_ACTIONS[index]):
			continue
		var skill := hero.skill_now(index)
		if only != &"" and (skill == null or skill.role != only or not skill.chains):
			continue
		var in_air := not hero.grounded
		if in_air and (skill == null or not skill.airborne):
			hero.deny_skill(index)
			return false
		if skill != null and in_air and hero.air_skill_spent and not hero.combo_meter.connected():
			# Pular e soltar habilidade sem ter acertado nada: uma por pulo.
			hero.input_buffer.consume(Hero.SKILL_ACTIONS[index])
			hero.deny_skill(index)
			return false
		if hero.skill_spent(index):
			hero.input_buffer.consume(Hero.SKILL_ACTIONS[index])
			hero.deny_skill(index)
			return false
		hero.input_buffer.consume(Hero.SKILL_ACTIONS[index])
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
		if in_air:
			hero.air_skill_spent = true
		var in_combo := hero.combo_meter.connected()
		# Gasta a vez pelo id da casa (as versões por nota têm o mesmo id).
		if skill.once_per_combo:
			hero.combo_meter.spend_skill(skill.id)
		transition_to(&"Skill", {"skill": skill, "in_combo": in_combo})
		return true
	return false


## Habilidade de chão pedida no meio do combo aéreo, com o golpe já
## conectado: o herói larga o combo, mergulha reto até o chão e ela sai no
## pouso. Só começa se a habilidade pode sair agora (recarga e mana), para
## não mergulhar à toa. As peças de combo não passam por aqui: saem no ar
## mesmo ([method try_skill]).
func try_skill_dive() -> bool:
	if hero.grounded:
		return false
	for index: int in Hero.SKILL_ACTIONS.size():
		if not hero.input_buffer.is_buffered(Hero.SKILL_ACTIONS[index]):
			continue
		var skill := hero.skill_at(index)
		if skill != null and skill.airborne:
			continue
		if skill == null or hero.skill_cooldown_left(index) > 0.0 or not hero.mana.can_afford(skill.mana_cost()):
			return false
		hero.input_buffer.consume(Hero.SKILL_ACTIONS[index])
		hero.skill_dive = index
		transition_to(&"Air")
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
	if combo_index == 0 and not hero.grounded and not hero.air_combo.is_empty():
		# Z no ar: a corrente aérea.
		transition_to(&"Attack", {"air_index": 0})
		return true
	transition_to(&"Attack", {"combo_index": combo_index})
	return true
