extends Node
## Autoload [code]KeyBindings[/code]: as teclas que o jogador escolheu.
##
## Guarda até duas teclas por ação (principal e alternativa) em
## [code]user://controls.json[/code] e aplica no
## mapa de entrada ao abrir o jogo. Como as dicas da tela leem o mapa de
## entrada ([Controls]), elas acompanham a troca sozinhas. Só o teclado é
## trocado: os botões de controle definidos no projeto continuam como estão.

signal changed

const SAVE_PATH := "user://controls.json"
## Versão do arquivo. A 5 separou "Subir/Pular" (↑, que já pula sozinha fora
## da escada) de "Pular" (Espaço): arquivo antigo perde o ↑ do Pular ao abrir.
## A 6 pôs o golpe forte no X (era V) e deixou a esquiva só no Shift: arquivo
## antigo que não mexeu nessas duas teclas passa para o padrão novo.
const VERSION := 6
## Ações que o jogador pode trocar, na ordem em que aparecem na tela.
const ACTIONS: Array[Dictionary] = [
	{"action": &"move_left", "label": "Andar para a esquerda"},
	{"action": &"move_right", "label": "Andar para a direita"},
	{"action": &"move_up", "label": "Subir/Pular (sobe na escada, pula fora dela; com Atacar: corte que sobe; menus)"},
	{"action": &"move_down", "label": "Baixo (descer da plataforma, menus; segurar + atacar: crava a lâmina / mergulho no ar)"},
	{"action": &"jump", "label": "Pular (sempre pula; é o jeito de soltar da escada)"},
	{"action": &"attack", "label": "Golpe fraco (confirmar nos menus)"},
	{"action": &"heavy", "label": "Golpe forte (sozinho, no meio do combo ou no ar)"},
	{"action": &"dodge", "label": "Esquivar (fechar menus)"},
	{"action": &"skill_1", "label": "Habilidade I"},
	{"action": &"skill_2", "label": "Habilidade II"},
	{"action": &"skill_3", "label": "Habilidade III"},
	{"action": &"skill_4", "label": "Habilidade IV"},
	{"action": &"use_item", "label": "Atadura"},
	{"action": &"interact", "label": "Interagir"},
	{"action": &"map", "label": "Mapa da região"},
	{"action": &"inventory", "label": "Inventário"},
	{"action": &"leave_mission", "label": "Abandonar a missão (duas vezes)"},
	{"action": &"emote_1", "label": "Gesto 1: guarda baixa"},
	{"action": &"emote_2", "label": "Gesto 2: sentar e descansar"},
	{"action": &"emote_3", "label": "Gesto 3: olhar o mapa"},
	{"action": &"emote_4", "label": "Gesto 4: inspecionar a arma"},
	{"action": &"emote_5", "label": "Gesto 5: (em breve)"},
]
## Teclas que o jogo guarda para si: não podem ser de nenhuma ação.
const RESERVED: Array[Key] = [KEY_ESCAPE, KEY_F11]
## Teclas por ação: principal e alternativa.
const SLOTS := 2
## Resposta de [method rebind] quando a troca não pode ser feita.
const REFUSED := &"__refused"
## Ações que podem dividir a mesma tecla (quem quiser a mesma tecla em Subir/Pular e Pular).
const SHARED: Array[StringName] = [&"move_up", &"jump"]

## ação -> teclas físicas de fábrica (lidas do projeto antes de aplicar o arquivo).
var _defaults: Dictionary = {}


func _ready() -> void:
	for entry: Dictionary in ACTIONS:
		_defaults[entry["action"]] = keys_of(entry["action"])
	_load()


## As [constant SLOTS] teclas físicas de [param action], na ordem
## ([constant KEY_NONE] onde não há tecla).
func keys_of(action: StringName) -> Array[Key]:
	var keys: Array[Key] = []
	for event: InputEvent in InputMap.action_get_events(action):
		var pressed := event as InputEventKey
		if pressed != null and keys.size() < SLOTS:
			keys.append(pressed.physical_keycode if pressed.physical_keycode != KEY_NONE else pressed.keycode)
	while keys.size() < SLOTS:
		keys.append(KEY_NONE)
	return keys


## Tecla principal de [param action].
func key_of(action: StringName) -> Key:
	return keys_of(action)[0]


func is_reserved(key: Key) -> bool:
	return key in RESERVED


## Põe [param key] no espaço [param slot] (0 principal, 1 alternativa) de
## [param action]. Se a tecla já era de outra ação, as duas trocam de lugar.
## Devolve a ação que recebeu a tecla antiga (vazio se nenhuma), ou
## [constant REFUSED] quando a troca deixaria a outra ação sem tecla.
func rebind(action: StringName, key: Key, slot: int = 0) -> StringName:
	if is_reserved(key) or key == KEY_NONE:
		return &""
	var mine := keys_of(action)
	var previous := mine[slot]
	var other_slot := 1 - slot
	if mine[other_slot] == key:
		# A tecla já é desta ação no outro espaço: só troca os dois.
		mine[other_slot] = previous
	mine[slot] = key
	# Primeiro vê quem perde a tecla; só aplica se ninguém ficar sem nenhuma.
	var losers: Dictionary = {}
	for entry: Dictionary in ACTIONS:
		var other: StringName = entry["action"]
		if other == action or (other in SHARED and action in SHARED):
			continue
		var theirs := keys_of(other)
		var at := theirs.find(key)
		if at < 0:
			continue
		# A tecla antiga só vai para a outra ação se ninguém mais a usa.
		theirs[at] = previous if previous not in theirs and not _held(previous, [action, other]) else KEY_NONE
		if theirs[0] == KEY_NONE and theirs[1] == KEY_NONE:
			return REFUSED
		losers[other] = theirs
	var swapped: StringName = &""
	for other: StringName in losers:
		_apply(other, losers[other])
		swapped = other
	_apply(action, mine)
	_save()
	changed.emit()
	return swapped


## Alguma ação fora de [param except] usa [param key]?
func _held(key: Key, except: Array[StringName]) -> bool:
	if key == KEY_NONE:
		return false
	for entry: Dictionary in ACTIONS:
		if entry["action"] not in except and key in keys_of(entry["action"]):
			return true
	return false


## Tira a tecla alternativa de [param action].
func clear_alternate(action: StringName) -> void:
	var keys := keys_of(action)
	if keys[0] == KEY_NONE:
		return
	keys[1] = KEY_NONE
	_apply(action, keys)
	_save()
	changed.emit()


## Volta todas as teclas ao que vem no jogo.
func reset() -> void:
	for action: StringName in _defaults:
		_apply(action, _defaults[action])
	_save()
	changed.emit()


## Troca os eventos de teclado da ação, mantendo os de controle. A principal
## vazia cede o lugar à alternativa.
func _apply(action: StringName, keys: Array[Key]) -> void:
	for event: InputEvent in InputMap.action_get_events(action):
		if event is InputEventKey:
			InputMap.action_erase_event(action, event)
	for key: Key in keys:
		if key == KEY_NONE:
			continue
		var event := InputEventKey.new()
		event.physical_keycode = key
		InputMap.action_add_event(action, event)


func _save() -> void:
	var keys := {}
	for entry: Dictionary in ACTIONS:
		var pair := keys_of(entry["action"])
		keys[String(entry["action"])] = [int(pair[0]), int(pair[1])]
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file == null:
		push_warning("KeyBindings: não consegui gravar %s" % SAVE_PATH)
		return
	file.store_string(JSON.stringify({"version": VERSION, "keys": keys}, "\t"))


func _load() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(SAVE_PATH))
	if not (parsed is Dictionary) or not ((parsed as Dictionary).get("keys") is Dictionary):
		push_warning("KeyBindings: arquivo de controles ilegível; usando o padrão.")
		return
	var saved: Dictionary = (parsed as Dictionary)["keys"]
	var before_split := int((parsed as Dictionary).get("version", 1)) < 5
	var before_heavy := int((parsed as Dictionary).get("version", 1)) < 6
	# Forte no V (ou ainda sem tecla gravada) = o jogador não trocou: vai para o X.
	var heavy_moves := before_heavy and _old_heavy(saved.get("heavy"))
	for entry: Dictionary in ACTIONS:
		var action: StringName = entry["action"]
		if not saved.has(String(action)):
			continue
		if heavy_moves and action == &"heavy":
			continue
		var value: Variant = saved[String(action)]
		var keys: Array[Key] = []
		var factory: Array[Key] = _defaults[action]
		if value is Array:
			for item: Variant in value as Array:
				keys.append(int(item) as Key)
		else:
			# Arquivo antigo, de uma tecla só: a alternativa de fábrica continua.
			keys.append(int(value) as Key)
			keys.append(factory[1])
		while keys.size() < SLOTS:
			keys.append(KEY_NONE)
		keys.resize(SLOTS)
		if before_split and action == &"jump" and KEY_UP in keys:
			keys.erase(KEY_UP)
			keys.append(KEY_NONE)
			if keys[0] == KEY_NONE:
				keys.assign([KEY_SPACE, KEY_NONE])
		if heavy_moves and action != &"heavy" and KEY_X in keys:
			# O X agora é do golpe forte (a esquiva fica com a outra tecla).
			keys[keys.find(KEY_X)] = KEY_NONE
			if keys[0] == KEY_NONE and keys[1] == KEY_NONE:
				keys.assign(factory)
		for index: int in SLOTS:
			if is_reserved(keys[index]) or (index > 0 and keys[index] == keys[0]):
				keys[index] = KEY_NONE
		if keys[0] != KEY_NONE or keys[1] != KEY_NONE:
			_apply(action, keys)
	if before_heavy:
		_save()


## O golpe forte gravado ainda é o de antes da versão 6 (V, ou nada)?
func _old_heavy(value: Variant) -> bool:
	if not (value is Array):
		return true
	var keys := value as Array
	return keys.is_empty() or (int(keys[0]) == KEY_V and (keys.size() < 2 or int(keys[1]) == KEY_NONE))
