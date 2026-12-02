class_name LoginPrompt
extends CanvasLayer
## A tela "Entrar com Discord", mostrada quando o servidor não sabe quem é
## o jogador. Enquanto está aberta, o herói não se mexe. Enter, Z ou clique
## abre o navegador; quem confere o login é o servidor.

signal login_pressed

const TEXT := Color(0.82, 0.78, 0.70)
const TEXT_DIM := Color(0.55, 0.52, 0.48)
const DISCORD := Color(0.35, 0.40, 0.95)

var _button: Button
var _status: Label
var _frozen: Node


func _ready() -> void:
	layer = 96
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_to_group(Interactable.MODAL_GROUP)

	var shade := ColorRect.new()
	shade.color = Color(0.02, 0.01, 0.02, 0.86)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_CENTER)
	box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	box.grow_vertical = Control.GROW_DIRECTION_BOTH
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 10)
	shade.add_child(box)
	box.add_child(_label("BLIGHTBORN", 24, TEXT))
	box.add_child(_label("O mundo é um só. Entre com a sua conta do Discord.", 8, TEXT_DIM))
	_button = Button.new()
	_button.text = "ENTRAR COM DISCORD"
	_button.custom_minimum_size = Vector2(200.0, 26.0)
	_button.add_theme_font_size_override("font_size", 16)
	var style := StyleBoxFlat.new()
	style.bg_color = DISCORD
	style.set_content_margin_all(6.0)
	for state: StringName in [&"normal", &"hover", &"pressed", &"focus"]:
		_button.add_theme_stylebox_override(state, style)
	var off := style.duplicate() as StyleBoxFlat
	off.bg_color = DISCORD.darkened(0.6)
	_button.add_theme_stylebox_override(&"disabled", off)
	_button.pressed.connect(func() -> void: login_pressed.emit())
	box.add_child(_button)
	_status = _label("O jogo só vê o seu id e o seu nome do Discord.", 8, TEXT_DIM)
	_status.custom_minimum_size = Vector2(300.0, 24.0)
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(_status)
	_button.grab_focus.call_deferred()


## O herói pode nascer depois desta tela (a cena ainda está carregando): segura quando aparecer.
func _process(_delta: float) -> void:
	if is_instance_valid(_frozen):
		return
	_frozen = get_tree().get_first_node_in_group(&"hero")
	if _frozen != null:
		_frozen.process_mode = Node.PROCESS_MODE_DISABLED


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"attack") and not _button.disabled:
		login_pressed.emit()


func _exit_tree() -> void:
	if is_instance_valid(_frozen) and get_tree().get_nodes_in_group(Interactable.MODAL_GROUP).size() <= 1:
		_frozen.process_mode = Node.PROCESS_MODE_INHERIT


## Mostra o andamento. [param waiting]: o botão fica apagado (já há um login em curso).
func show_status(text: String, waiting: bool) -> void:
	_status.text = text
	_status.add_theme_color_override("font_color", TEXT_DIM if waiting else TEXT)
	_button.disabled = waiting
	if not waiting:
		_button.grab_focus.call_deferred()


func _label(text: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	return label
