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
const UNSEEN_ROW := &"__unseen"
const CLEAR_ROW := &"__clear"
const SUMMON_ROW := &"__summon"
const NEXT_ROW := &"__next_room"
const WARP_ROW := &"__warp"
const ZOOM_ROW := &"__zoom"
const HUD_ROW := &"__hud"
const ELEMENT_ROW := &"__element"
const STYLE_ROW := &"__fx_style"
## Afastamentos da câmera de teste (1 = o de sempre).
const ZOOMS: Array[float] = [1.0, 0.75, 0.5, 0.35]
## Partes da HUD que "Esconder HUD" apaga (menus, conversa e tela de morte ficam).
const HUD_PARTS: Array[StringName] = [&"Bars", &"SkillBar", &"RoomPanel", &"LobbyPanel", &"InteractPrompt"]
const EMPTY := "—"

## Ação esperando a tecla nova (vazio = não está à escuta).
var _listening: StringName = &""
## Espaço escolhido: 0 principal, 1 alternativa.
var _slot: int = 0
## Aviso da última troca, mostrado no subtítulo.
var _notice: String = ""
## Modo Deus como aparece na linha (o servidor confirma depois).
var _god: bool = false
## Invisível como aparece na linha (o servidor confirma depois).
var _unseen: bool = false
## Sala escolhida na linha "Ir para sala" (índice em [method _warp_rooms]).
static var _warp_index: int = 0
static var _zoom_index: int = 0
## HUD escondida (teste); vale também nas cenas seguintes.
static var hud_hidden: bool = false


func _ready() -> void:
	super()
	SceneFlow.scene_changed.connect(func(_path: String) -> void: _apply_hud())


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
		add_row(UNSEEN_ROW, "Invisível", "Os inimigos não te veem nem te acertam. Fica meio transparente.",
			"LIGADO" if _unseen else "DESLIGADO")
		if not _in_refuge():
			add_row(HOME_ROW, "Voltar ao Refúgio", _home_hint())
			add_row(CLEAR_ROW, "Limpar inimigos", _clear_hint())
			add_row(SUMMON_ROW, "Invocar todos", "Põe de pé de novo todo inimigo comum da sala (o chefe segue o tempo dele).")
		elif not Net.in_intro():
			add_row(REPLAY_INTRO_ROW, "Rever introdução", "Acorda de novo na Pilha e refaz as 3 telas até o portão.")
		if WorldState.mission_id != &"":
			add_row(NEXT_ROW, "Próxima sala da raid", "O grupo passa para a sala seguinte sem limpar esta.")
		elif not Net.in_intro():
			var rooms := _warp_rooms()
			_warp_index = wrapi(_warp_index, 0, rooms.size())
			add_row(WARP_ROW, "Ir para sala", "%s %s escolhe a sala   ·   %s vai" % [
				Controls.key(&"move_left"), Controls.key(&"move_right"), Controls.key(&"attack")],
				"◂ %s ▸" % WorldAtlas.title_of(rooms[_warp_index]))
		add_row(ZOOM_ROW, "Câmera afastada", "Mostra mais da sala de uma vez (%s %s ou %s trocam)." % [
			Controls.key(&"move_left"), Controls.key(&"move_right"), Controls.key(&"attack")],
			"%d%%" % roundi(ZOOMS[_zoom_index] * 100.0))
		add_row(HUD_ROW, "Esconder HUD", "Tira vida, habilidades e avisos da tela para ver o mapa limpo.",
			"LIGADO" if hud_hidden else "DESLIGADO")
		add_row(ELEMENT_ROW, "Elemento dos efeitos", "Pinta o fogo do herói com outro elemento, só para comparar (%s %s ou %s trocam)." % [
			Controls.key(&"move_left"), Controls.key(&"move_right"), Controls.key(&"attack")],
			"◂ %s ▸" % ElementPalette.override_name())
		add_row(STYLE_ROW, "Estilo dos efeitos", "Experimento: efeitos lisos em alta resolução (como no MUGEN) ou os de pixel art de antes.",
			ElementPalette.style_name())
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
	_unseen = Net.unseen
	var here := _warp_rooms().find(WorldState.room_id)
	if here >= 0:
		_warp_index = here
	super()
	refresh()


func _choose(row: Dictionary) -> void:
	if row["id"] == GOD_ROW:
		_god = not _god
		Net.set_god_mode(_god)
		_notice = "Modo Deus %s" % ("ligado" if _god else "desligado")
		Sfx.play(&"ui_confirm", -10.0)
	elif row["id"] == UNSEEN_ROW:
		_unseen = not _unseen
		Net.set_unseen(_unseen)
		_notice = "Invisível %s" % ("ligado" if _unseen else "desligado")
		Sfx.play(&"ui_confirm", -10.0)
	elif row["id"] == CLEAR_ROW or row["id"] == SUMMON_ROW:
		Net.debug_enemies(row["id"] == CLEAR_ROW)
		_notice = "inimigos limpos" if row["id"] == CLEAR_ROW else "inimigos de pé de novo"
		Sfx.play(&"ui_confirm", -10.0)
	elif row["id"] == NEXT_ROW:
		Sfx.play(&"ui_confirm", -10.0)
		close()
		Net.debug_next_room()
		return
	elif row["id"] == WARP_ROW:
		Sfx.play(&"ui_confirm", -10.0)
		close()
		Net.warp(_warp_rooms()[_warp_index])
		return
	elif row["id"] == STYLE_ROW:
		_notice = "efeitos do herói: %s" % ElementPalette.toggle_style()
		Sfx.play(&"ui_confirm", -10.0)
	elif row["id"] == ZOOM_ROW or row["id"] == ELEMENT_ROW:
		_cycle(row["id"], 1)
		return
	elif row["id"] == HUD_ROW:
		hud_hidden = not hud_hidden
		_apply_hud()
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


func _clear_hint() -> String:
	if WorldState.mission_id != &"":
		return "Derruba todos os inimigos da sala: a grade abre como se o grupo tivesse limpado."
	return "Tira todos os inimigos da sala. Voltam no tempo de sempre (ou em Invocar todos)."


## Salas do mundo aberto para o "Ir para sala" (a introdução fica de fora).
static func _warp_rooms() -> Array[StringName]:
	var rooms: Array[StringName] = []
	for room: StringName in WorldAtlas.ROOMS:
		if room not in WorldAtlas.INTRO:
			rooms.append(room)
	return rooms


## Esquerda/direita nas linhas de escolher (sala, câmera).
func _cycle(id: StringName, direction: int) -> void:
	if id == WARP_ROW:
		_warp_index = wrapi(_warp_index + direction, 0, _warp_rooms().size())
		Sfx.play(&"ui_move", -10.0)
	elif id == ZOOM_ROW:
		_zoom_index = wrapi(_zoom_index + direction, 0, ZOOMS.size())
		SideCamera.test_zoom = ZOOMS[_zoom_index]
		_notice = "câmera em %d%%" % roundi(ZOOMS[_zoom_index] * 100.0)
		Sfx.play(&"ui_move", -10.0)
	elif id == ELEMENT_ROW:
		_notice = "efeitos do herói em %s" % ElementPalette.cycle_override(direction)
		Sfx.play(&"ui_move", -10.0)
	refresh()


## Mostra ou esconde as partes da HUD da cena atual.
func _apply_hud() -> void:
	var scene := get_tree().current_scene
	var hud := scene.get_node_or_null(^"HUD") if scene != null else null
	if hud == null:
		return
	for part: StringName in HUD_PARTS:
		var node := hud.get_node_or_null(NodePath(String(part))) as CanvasItem
		if node != null:
			node.visible = not hud_hidden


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
			var id: Variant = rows[selected].get("id") if selected < rows.size() else null
			if id == WARP_ROW or id == ZOOM_ROW or id == ELEMENT_ROW:
				_cycle(id, -1 if event.is_action_pressed(&"move_left", true) else 1)
				return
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
