extends CanvasLayer
## Autoload [code]InventoryLayer[/code]: a tecla do inventário abre a tela
## do que o herói tem ([InventoryScreen]) no Refúgio, nas salas do mundo e
## no Pátio de Treino.
##
## O jogo não para (o mundo é de todos): só o herói fica parado enquanto o
## inventário está aberto. Não abre por cima de outro menu, de conversa ou
## da troca de cena.

var _screen: InventoryScreen


func _ready() -> void:
	layer = 91
	_screen = InventoryScreen.new()
	_screen.name = "Inventory"
	_screen.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_screen)
	SceneFlow.scene_changed.connect(_on_scene_changed)


func is_open() -> bool:
	return _screen.is_open()


func open() -> void:
	if _can_open():
		_screen.open()


func close() -> void:
	_screen.close()


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed(&"inventory") or _screen.is_open():
		return
	if not _can_open():
		return
	get_viewport().set_input_as_handled()
	_screen.open()


func _can_open() -> bool:
	if SceneFlow.is_busy() or get_tree().paused:
		return false
	if not get_tree().get_nodes_in_group(Interactable.MODAL_GROUP).is_empty():
		return false
	var scene := get_tree().current_scene
	return scene != null and scene.scene_file_path in [SceneFlow.LOBBY, SceneFlow.ROOM, SceneFlow.TRAINING]


func _on_scene_changed(_path: String) -> void:
	_screen.close()
