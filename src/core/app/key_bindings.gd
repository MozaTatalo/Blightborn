extends Node
## Autoload [code]KeyBindings[/code]: as teclas que o jogador escolheu.
##
## Guarda uma tecla por ação em [code]user://controls.json[/code] e aplica no
## mapa de entrada ao abrir o jogo. Como as dicas da tela leem o mapa de
## entrada ([Controls]), elas acompanham a troca sozinhas. Só o teclado é
## trocado: os botões de controle definidos no projeto continuam como estão.

signal changed

const SAVE_PATH := "user://controls.json"
## Ações que o jogador pode trocar, na ordem em que aparecem na tela.
const ACTIONS: Array[Dictionary] = [
	{"action": &"move_left", "label": "Andar para a esquerda"},
	{"action": &"move_right", "label": "Andar para a direita"},
	{"action": &"move_up", "label": "Cima (menus)"},
	{"action": &"move_down", "label": "Baixo (descer da plataforma, menus)"},
	{"action": &"jump", "label": "Pular"},
	{"action": &"attack", "label": "Atacar (confirmar nos menus)"},
	{"action": &"dodge", "label": "Esquivar (fechar menus)"},
	{"action": &"skill_1", "label": "Habilidade I"},
	{"action": &"skill_2", "label": "Habilidade II"},
	{"action": &"skill_3", "label": "Habilidade III"},
	{"action": &"skill_4", "label": "Habilidade IV"},
	{"action": &"use_item", "label": "Atadura"},
	{"action": &"interact", "label": "Interagir"},
]
## Teclas que o jogo guarda para si: não podem ser de nenhuma ação.
const RESERVED: Array[Key] = [KEY_ESCAPE, KEY_F11]

## ação -> tecla física de fábrica (lida do projeto antes de aplicar o arquivo).
var _defaults: Dictionary = {}


func _ready() -> void:
	for entry: Dictionary in ACTIONS:
		_defaults[entry["action"]] = key_of(entry["action"])
	_load()


## Tecla física ligada a [param action] agora ([constant KEY_NONE] se nenhuma).
func key_of(action: StringName) -> Key:
	for event: InputEvent in InputMap.action_get_events(action):
		var pressed := event as InputEventKey
		if pressed != null:
			return pressed.physical_keycode if pressed.physical_keycode != KEY_NONE else pressed.keycode
	return KEY_NONE


func is_reserved(key: Key) -> bool:
	return key in RESERVED


## Liga [param key] a [param action]. Se a tecla já era de outra ação, as
## duas trocam de lugar: nenhuma ação fica sem tecla. Devolve a ação que
## recebeu a tecla antiga, ou vazio.
func rebind(action: StringName, key: Key) -> StringName:
	if is_reserved(key) or key == KEY_NONE:
		return &""
	var previous := key_of(action)
	var swapped := &""
	for entry: Dictionary in ACTIONS:
		var other: StringName = entry["action"]
		if other != action and key_of(other) == key:
			_apply(other, previous)
			swapped = other
	_apply(action, key)
	_save()
	changed.emit()
	return swapped


## Volta todas as teclas ao que vem no jogo.
func reset() -> void:
	for action: StringName in _defaults:
		_apply(action, _defaults[action])
	_save()
	changed.emit()


## Troca o evento de teclado da ação, mantendo os de controle.
func _apply(action: StringName, key: Key) -> void:
	for event: InputEvent in InputMap.action_get_events(action):
		if event is InputEventKey:
			InputMap.action_erase_event(action, event)
	if key == KEY_NONE:
		return
	var event := InputEventKey.new()
	event.physical_keycode = key
	InputMap.action_add_event(action, event)


func _save() -> void:
	var keys := {}
	for entry: Dictionary in ACTIONS:
		keys[String(entry["action"])] = int(key_of(entry["action"]))
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file == null:
		push_warning("KeyBindings: não consegui gravar %s" % SAVE_PATH)
		return
	file.store_string(JSON.stringify({"version": 1, "keys": keys}, "\t"))


func _load() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(SAVE_PATH))
	if not (parsed is Dictionary) or not ((parsed as Dictionary).get("keys") is Dictionary):
		push_warning("KeyBindings: arquivo de controles ilegível; usando o padrão.")
		return
	var keys: Dictionary = (parsed as Dictionary)["keys"]
	for entry: Dictionary in ACTIONS:
		var action: StringName = entry["action"]
		var key := int(keys.get(String(action), 0)) as Key
		if key != KEY_NONE and not is_reserved(key):
			_apply(action, key)
