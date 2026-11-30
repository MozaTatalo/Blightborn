class_name HeroState
extends State
## Base dos estados do herói: dá acesso tipado ao [Hero] e regras comuns.

var hero: Hero


func _setup() -> void:
	hero = actor as Hero
	assert(hero != null, "%s precisa de um Hero como actor." % name)


## Checa esquiva e ataque (nessa prioridade). Retorna [code]true[/code] se
## pediu transição, para o estado chamador parar o próprio frame.
func try_combat_actions() -> bool:
	if try_dodge():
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


## Começa o golpe [param combo_index] do combo, se houver fôlego.
func try_attack(combo_index: int) -> bool:
	if not hero.stamina.try_spend(hero.combo[combo_index].stamina_cost):
		return false
	transition_to(&"Attack", {"combo_index": combo_index})
	return true
