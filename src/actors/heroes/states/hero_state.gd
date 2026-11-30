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
	if hero.input_buffer.is_buffered(&"dodge") and hero.can_dodge():
		hero.input_buffer.consume(&"dodge")
		transition_to(&"Dodge")
		return true
	if hero.input_buffer.consume(&"attack") and not hero.combo.is_empty():
		transition_to(&"Attack", {"combo_index": 0})
		return true
	return false
