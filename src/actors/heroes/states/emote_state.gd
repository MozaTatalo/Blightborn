extends HeroState
## Fazendo um gesto (teclas 1 a 5): guarda baixa, sentar, olhar o mapa...
##
## Só começa parado no chão. Qualquer coisa tira o herói dele: andar, pular,
## atacar, esquivar, habilidade, apanhar ou perder o chão. Outra tecla de
## gesto troca de gesto, e a mesma tecla de novo encerra. Gesto sem laço acaba sozinho e volta à guarda.
##
## msg: { "index": int } (casa do gesto em [member HeroData.emotes])

var _index: int = 0
var _time: float = 0.0
var _looping: bool = false


func enter(msg: Dictionary = {}) -> void:
	_index = int(msg.get("index", 0))
	_time = 0.0
	_looping = false
	var emote := hero.emote_at(_index)
	if emote == null:
		return
	if emote.intro != &"" and emote.intro_time > 0.0:
		hero.play_animation(emote.intro)
	else:
		_start_loop(emote)


func physics_update(delta: float) -> void:
	var emote := hero.emote_at(_index)
	if emote == null:
		transition_to(&"Idle")
		return
	# A mesma tecla de novo encerra o gesto.
	if hero.input_buffer.consume(Hero.EMOTE_ACTIONS[_index]):
		transition_to(&"Idle")
		return
	if try_combat_actions() or try_emote():
		return
	if not hero.grounded:
		transition_to(&"Air")
		return
	if not hero.get_move_input().is_zero_approx():
		transition_to(&"Move")
		return
	hero.apply_friction(delta)
	if _looping:
		return
	_time += delta
	if _time < emote.intro_time:
		return
	if emote.holds():
		_start_loop(emote)
	else:
		transition_to(&"Idle")


func _start_loop(emote: EmoteData) -> void:
	_looping = true
	if emote.holds():
		hero.play_animation(emote.loop)


func save_state() -> Dictionary:
	return {"index": _index, "time": _time, "looping": _looping}


func load_state(state: Dictionary) -> void:
	_index = state["index"]
	_time = state["time"]
	_looping = state["looping"]
