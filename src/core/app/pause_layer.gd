extends CanvasLayer
## Autoload [code]PauseLayer[/code]: Esc pausa o jogo e abre a tela de
## controles ([ControlsMenu]) em qualquer cena. Fechar a tela despausa.
##
## Fica por cima de tudo menos do véu de troca de cena. Não abre enquanto
## outro menu ou conversa está na tela (o Esc é deles).

var _menu: ControlsMenu


func _ready() -> void:
	layer = 90
	process_mode = Node.PROCESS_MODE_ALWAYS
	_menu = ControlsMenu.new()
	_menu.name = "ControlsMenu"
	_menu.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_menu)
	_menu.closed.connect(_on_closed)


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed(&"ui_cancel") or _menu.is_open() or SceneFlow.is_busy():
		return
	if not get_tree().get_nodes_in_group(Interactable.MODAL_GROUP).is_empty():
		return
	get_viewport().set_input_as_handled()
	get_tree().paused = true
	_menu.open()


func _on_closed() -> void:
	get_tree().paused = false
