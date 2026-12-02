class_name NickPrompt
extends CanvasLayer
## Pergunta o apelido do jogador na primeira vez que ele entra.
##
## É a única coisa que o jogador escolhe sobre a conta (o resto vem do
## login). Enquanto está aberta, o herói não se mexe. Enter confirma; quem
## decide se o apelido vale é o servidor.

signal chosen(nick: String)

const TEXT := Color(0.82, 0.78, 0.70)
const TEXT_DIM := Color(0.55, 0.52, 0.48)

var _field: LineEdit
var _hero: Node


func _ready() -> void:
	layer = 95
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_to_group(Interactable.MODAL_GROUP)
	_hero = get_tree().get_first_node_in_group(&"hero")
	if _hero != null:
		_hero.process_mode = Node.PROCESS_MODE_DISABLED

	var shade := ColorRect.new()
	shade.color = Color(0.02, 0.01, 0.02, 0.78)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_CENTER)
	box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	box.grow_vertical = Control.GROW_DIRECTION_BOTH
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 8)
	shade.add_child(box)
	box.add_child(_label("COMO VOCÊ QUER SER CHAMADO?", 16, TEXT))
	_field = LineEdit.new()
	_field.max_length = NetProtocol.MAX_NICK
	_field.custom_minimum_size = Vector2(180.0, 0.0)
	_field.alignment = HORIZONTAL_ALIGNMENT_CENTER
	_field.add_theme_font_size_override("font_size", 16)
	_field.text_submitted.connect(_on_submitted)
	box.add_child(_field)
	box.add_child(_label("de 2 a %d letras   ·   Enter confirma" % NetProtocol.MAX_NICK, 8, TEXT_DIM))
	_field.grab_focus.call_deferred()


func _exit_tree() -> void:
	if is_instance_valid(_hero) and get_tree().get_nodes_in_group(Interactable.MODAL_GROUP).size() <= 1:
		_hero.process_mode = Node.PROCESS_MODE_INHERIT


func _label(text: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	return label


func _on_submitted(text: String) -> void:
	var nick := text.strip_edges()
	if nick.length() < 2:
		return
	chosen.emit(nick)
	queue_free()
