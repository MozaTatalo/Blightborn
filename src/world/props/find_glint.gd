class_name FindGlint
extends Node2D
## Um achado do mapa ([Finds]) no chão: a peça, sem sombra da luz da sala,
## piscando devagar para chamar o olho. Quando a conta diz que foi pego,
## some e solta o texto do que se ganhou, subindo.

const FONT := preload("res://assets/fonts/GermaniaOne.ttf")
const TEXT := Color(0.92, 0.84, 0.62)
const PULSE := 1.6
const RISE := 26.0
const SHOWN := 2.6

var find_id: StringName
var kind: StringName

var _sprite: Sprite2D
var _time: float = 0.0
var _note: String = ""
var _note_left: float = 0.0


static func make(find: Dictionary) -> FindGlint:
	var glint := FindGlint.new()
	glint.find_id = find["id"]
	glint.kind = find["kind"]
	glint.name = "Find_%s" % glint.find_id
	return glint


func _ready() -> void:
	z_index = -1
	var unshaded := CanvasItemMaterial.new()
	unshaded.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	_sprite = PropCatalog.shared().make_sprite(Finds.prop_of(kind))
	_sprite.material = unshaded
	add_child(_sprite)
	_time = randf() * PULSE


func _process(delta: float) -> void:
	_time += delta
	if _note_left > 0.0:
		_note_left -= delta
		queue_redraw()
		if _note_left <= 0.0:
			queue_free()
		return
	var glow := 0.5 + 0.5 * sin(_time * TAU / PULSE)
	_sprite.modulate = Color(1.0, 1.0, 1.0).lerp(Color(1.7, 1.55, 1.2), glow)


## Foi pego: a peça some e o texto sobe.
func taken(note: String) -> void:
	_sprite.visible = false
	_note = note
	_note_left = SHOWN
	z_index = 20
	queue_redraw()


func _draw() -> void:
	if _note_left <= 0.0 or _note == "":
		return
	var progress := 1.0 - _note_left / SHOWN
	var alpha := clampf(_note_left / 0.8, 0.0, 1.0)
	var size := FONT.get_string_size(_note, HORIZONTAL_ALIGNMENT_LEFT, -1, 10)
	var at := Vector2(-size.x * 0.5, -24.0 - RISE * progress)
	draw_string(FONT, at + Vector2.ONE, _note, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(0, 0, 0, alpha * 0.85))
	draw_string(FONT, at, _note, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(TEXT, alpha))
