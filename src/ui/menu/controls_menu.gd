class_name ControlsMenu
extends ListMenu
## Tela de controles: uma linha por ação, com a tecla atual. Confirmar numa
## linha põe o menu à escuta e a próxima tecla apertada passa a ser a da
## ação (Esc desiste). Tecla já usada troca de lugar com a outra ação.
## A última linha devolve tudo ao padrão. Quem grava é o [code]KeyBindings[/code].

const RESET_ROW := &"__reset"

## Ação esperando a tecla nova (vazio = não está à escuta).
var _listening: StringName = &""
## Aviso da última troca, mostrado no subtítulo.
var _notice: String = ""


func _build() -> void:
	title = "CONTROLES"
	subtitle = _notice if _notice != "" else "escolha uma ação e aperte a tecla nova"
	footer = "aperte a tecla nova   ·   Esc desiste" if _listening != &"" else ""
	for entry: Dictionary in KeyBindings.ACTIONS:
		var action: StringName = entry["action"]
		add_row(action, entry["label"], "", "aperte uma tecla..." if action == _listening else Controls.key(action))
	add_row(RESET_ROW, "Restaurar o padrão", "Volta todas as teclas ao que vem no jogo.")


func open() -> void:
	_listening = &""
	_notice = ""
	super()


func _choose(row: Dictionary) -> void:
	if row["id"] == RESET_ROW:
		KeyBindings.reset()
		_notice = "teclas de volta ao padrão"
		Sfx.play(&"bell", -10.0)
	else:
		_listening = row["id"]
		Sfx.play(&"step", -4.0)
	refresh()


func _input(event: InputEvent) -> void:
	if not visible or _listening == &"":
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
	elif KeyBindings.is_reserved(key):
		_notice = "%s é do jogo e não pode ser usada" % OS.get_keycode_string(key)
		Sfx.play(&"deny", -6.0)
	else:
		var swapped := KeyBindings.rebind(action, key)
		_notice = "%s agora é %s" % [_label(action), Controls.key(action)]
		if swapped != &"":
			_notice += "   ·   %s passou para %s" % [_label(swapped), Controls.key(swapped)]
		Sfx.play(&"bell", -10.0)
	refresh()


static func _label(action: StringName) -> String:
	for entry: Dictionary in KeyBindings.ACTIONS:
		if entry["action"] == action:
			return entry["label"]
	return String(action)
