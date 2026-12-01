class_name HeroState
extends State
## Base dos estados do herói: dá acesso tipado ao [Hero] e regras comuns.

var hero: Hero


func _setup() -> void:
	hero = actor as Hero
	assert(hero != null, "%s precisa de um Hero como actor." % name)


## Checa habilidade, esquiva e ataque (nessa prioridade). Retorna [code]true[/code] se
## pediu transição, para o estado chamador parar o próprio frame.
func try_combat_actions() -> bool:
	if try_skill() or try_dodge():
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


## Solta a habilidade pedida no buffer, se houver mana para ela.
func try_skill() -> bool:
	for index: int in Hero.SKILL_ACTIONS.size():
		if not hero.input_buffer.consume(Hero.SKILL_ACTIONS[index]):
			continue
		var skill := hero.skill_at(index)
		if skill == null or not hero.mana.try_spend(skill.mana_cost()):
			return false
		transition_to(&"Skill", {"skill": skill})
		return true
	return false


## Começa o golpe [param combo_index] do combo, se houver fôlego.
func try_attack(combo_index: int) -> bool:
	if not hero.stamina.try_spend(hero.combo[combo_index].stamina_cost):
		return false
	transition_to(&"Attack", {"combo_index": combo_index})
	return true
