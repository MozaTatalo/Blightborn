class_name ControlsMenu
extends ListMenu
## Tela de controles: uma linha por ação, com as duas teclas dela (principal
## e alternativa). Esquerda/direita escolhem qual das duas; confirmar põe o
## menu à escuta e a próxima tecla apertada ocupa aquele espaço (Esc desiste,
## Delete esvazia a alternativa). Tecla já usada troca de lugar com a outra
## ação. A última linha devolve tudo ao padrão. Quem grava é o
## [code]KeyBindings[/code].

const RESET_ROW := &"__reset"
const GOD_ROW := &"__god"
const HOME_ROW := &"__home"
const SKIP_INTRO_ROW := &"__skip_intro"
const REPLAY_INTRO_ROW := &"__replay_intro"
const EMPTY := "—"

## Ação esperando a tecla nova (vazio = não está à escuta).
var _listening: StringName = &""
## Espaço escolhido: 0 principal, 1 alternativa.
var _slot: int = 0
## Aviso da última troca, mostrado no subtítulo.
var _notice: String = ""
## Modo Deus como aparece na linha (o servidor confirma depois).
var _god: bool = false


func _build() -> void:
	title = "CONTROLES"
	subtitle = _notice if _notice != "" else "cada ação tem duas teclas: principal e alternativa"
	if _listening != &"":
		footer = "aperte a tecla nova   ·   Esc desiste" + ("   ·   Delete deixa vazia" if _slot == 1 else "")
	else:
		footer = "%s %s ação   ·   %s %s principal ou alternativa   ·   %s trocar   ·   %s fechar" % [
			Controls.key(&"move_up"), Controls.key(&"move_down"), Controls.key(&"move_left"),
			Controls.key(&"move_right"), Controls.key(&"attack"), Controls.key(&"dodge")]
	if Net.in_intro():
		add_header("INTRODUÇÃO")
		add_row(SKIP_INTRO_ROW, "Pular introdução", "Vai direto ao Refúgio. A introdução não volta.")
		if not Net.god_mode_allowed():
			add_header("CONTROLES")
	# Ferramenta de teste: só aparece com o servidor desta máquina.
	if Net.god_mode_allowed():
		add_header("TESTE")
		add_row(GOD_ROW, "Modo Deus", "Não perde vida ao apanhar e a mana não acaba. Ainda leva tranco e derrubada.",
			"LIGADO" if _god else "DESLIGADO")
		if not _in_refuge():
			add_row(HOME_ROW, "Voltar ao Refúgio", _home_hint())
		elif not Net.in_intro():
			add_row(REPLAY_INTRO_ROW, "Rever introdução", "Acorda de novo na Pilha e refaz as 3 telas até o portão.")
		add_header("CONTROLES")
	for entry: Dictionary in KeyBindings.ACTIONS:
		var action: StringName = entry["action"]
		add_row(action, entry["label"])
		rows[-1]["cells"] = _keys_text(action)
		rows[-1]["cell"] = _slot
	add_row(RESET_ROW, "Restaurar o padrão", "Volta todas as teclas ao que vem no jogo.")


func open() -> void:
	_listening = &""
	_notice = ""
	_slot = 0
	_god = Net.god_mode
	super()
	refresh()


func _choose(row: Dictionary) -> void:
	if row["id"] == GOD_ROW:
		_god = not _god
		Net.set_god_mode(_god)
		_notice = "Modo Deus %s" % ("ligado" if _god else "desligado")
		Sfx.play(&"ui_confirm", -10.0)
	elif row["id"] == SKIP_INTRO_ROW:
		Sfx.play(&"ui_confirm", -10.0)
		close()
		Net.skip_intro()
		return
	elif row["id"] == REPLAY_INTRO_ROW:
		Sfx.play(&"ui_confirm", -10.0)
		close()
		Net.replay_intro()
		return
	elif row["id"] == HOME_ROW:
		Sfx.play(&"ui_confirm", -10.0)
		close()
		Net.return_home()
		return
	elif row["id"] == RESET_ROW:
		KeyBindings.reset()
		_notice = "teclas de volta ao padrão"
		Sfx.play(&"ui_confirm", -10.0)
	else:
		_listening = row["id"]
		Sfx.play(&"ui_move", -4.0)
	refresh()


## Já está no Refúgio (aí a linha de voltar nem aparece).
func _in_refuge() -> bool:
	var scene := get_tree().current_scene
	return scene != null and scene.scene_file_path == SceneFlow.LOBBY


func _home_hint() -> String:
	if WorldState.mission_id != &"":
		return "Sai da raid como quem abandona: volta sem as cinzas de lá. O grupo segue."
	return "Volta na hora, sem custo: guarda as cinzas e as ataduras que carrega."


func _input(event: InputEvent) -> void:
	if not visible:
		return
	if _listening == &"":
		if event.is_action_pressed(&"move_left", true) or event.is_action_pressed(&"move_right", true):
			get_viewport().set_input_as_handled()
			_slot = 1 - _slot
			Sfx.play(&"ui_move", -10.0)
			refresh()
			return
		super(event)
		return
	var pressed := event as InputEventKey
	if pressed == null:
		return
	get_viewport().set_input_as_handled()
	if not pressed.pressed or pressed.echo:
		return
	var key := pressed.physical_keycode if pressed.physical_keycode != KEY_NONE else pressed.keycode
	var action := _listening
	_listening = &""
	if key == KEY_ESCAPE:
		_notice = ""
	elif key == KEY_DELETE and _slot == 1:
		KeyBindings.clear_alternate(action)
		_notice = "%s ficou sem tecla alternativa" % _label(action)
		Sfx.play(&"ui_move", -4.0)
	elif KeyBindings.is_reserved(key):
		_notice = "%s é do jogo e não pode ser usada" % OS.get_keycode_string(key)
		Sfx.play(&"deny", -6.0)
	else:
		_rebind(action, key)
	refresh()


func _rebind(action: StringName, key: Key) -> void:
	var swapped: StringName = KeyBindings.rebind(action, key, _slot)
	if swapped == KeyBindings.REFUSED:
		_notice = "%s é a única tecla de outra ação: troque a outra primeiro" % Controls.key_name(key)
		Sfx.play(&"deny", -6.0)
		return
	_notice = "%s agora é %s" % [_label(action), _pair(action)]
	if swapped != &"":
		_notice += "   ·   %s ficou com %s" % [_label(swapped), _pair(swapped)]
	Sfx.play(&"ui_confirm", -10.0)


## As duas teclas da ação, uma por coluna.
func _keys_text(action: StringName) -> Array[String]:
	var keys: Array[Key] = KeyBindings.keys_of(action)
	var parts: Array[String] = []
	for index: int in KeyBindings.SLOTS:
		if action == _listening and index == _slot:
			parts.append("aperte...")
		else:
			parts.append(EMPTY if keys[index] == KEY_NONE else Controls.key_name(keys[index]))
	return parts


static func _pair(action: StringName) -> String:
	var names: Array[String] = []
	for key: Key in KeyBindings.keys_of(action):
		if key != KEY_NONE:
			names.append(Controls.key_name(key))
	return " ou ".join(names)


static func _label(action: StringName) -> String:
	for entry: Dictionary in KeyBindings.ACTIONS:
		if entry["action"] == action:
			return entry["label"]
	return String(action)
