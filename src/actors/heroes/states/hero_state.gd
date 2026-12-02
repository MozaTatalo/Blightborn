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


## Esquiva se houver pedido no buffer, a recarga acabou e há fôlego.
func try_dodge() -> bool:
	if not hero.input_buffer.is_buffered(&"dodge") or not hero.can_dodge():
		return false
	hero.input_buffer.consume(&"dodge")
	if not hero.stamina.try_spend(hero.dodge_stamina_cost):
		return false
	transition_to(&"Dodge")
	return true


## Pula se houver pedido no buffer e chão (ou beirada recém-deixada) sob os
## pés. Com "baixo" apertado em cima de uma plataforma, desce por ela.
func try_jump() -> bool:
	if not hero.input_buffer.is_buffered(&"jump") or not hero.can_jump():
		return false
	hero.input_buffer.consume(&"jump")
	if Input.is_action_pressed(&"move_down") and hero.is_on_floor():
		hero.drop_through()
	else:
		hero.jump()
	transition_to(&"Air")
	return true


## Para onde ir quando uma ação termina: no ar, parado ou andando.
func rest_state() -> StringName:
	if not hero.is_on_floor():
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


## Começa o golpe [param combo_index] do combo, se houver fôlego.
func try_attack(combo_index: int) -> bool:
	if not hero.stamina.try_spend(hero.combo[combo_index].stamina_cost):
		return false
	transition_to(&"Attack", {"combo_index": combo_index})
	return true
