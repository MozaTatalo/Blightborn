class_name RoomExitSigns
extends Node2D
## Setas brancas nas passagens: mostram por onde se sai e para onde. Não
## escurecem com a sala (têm que ler de longe) e pulsam de leve.

const COLOR := Color(1.0, 1.0, 1.0)
const LABEL := Color(0.82, 0.78, 0.70)
## Meio tamanho da seta (px).
const SIZE := 5.0

## Setas a desenhar: { "at": Vector2, "direction": Vector2, "label": String }.
var _marks: Array[Dictionary] = []
var _time: float = 0.0
var _font: Font


func _ready() -> void:
	var mat := CanvasItemMaterial.new()
	mat.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	material = mat
	_font = ThemeDB.fallback_font


## Uma seta para cada passagem aberta da sala.
func setup(layout: RoomLayout) -> void:
	for exit: RoomExit in layout.open_exits():
		match exit.edge:
			RoomExit.Edge.LEFT:
				add_mark(Vector2(12.0, -exit.from - 34.0), Vector2.LEFT, _label(exit))
			RoomExit.Edge.RIGHT:
				add_mark(Vector2(layout.size.x - 12.0, -exit.from - 34.0), Vector2.RIGHT, _label(exit))
			RoomExit.Edge.TOP:
				add_mark(Vector2((exit.from + exit.to) * 0.5, -layout.size.y + 14.0), Vector2.UP, _label(exit))
			RoomExit.Edge.BOTTOM:
				add_mark(Vector2((exit.from + exit.to) * 0.5, -12.0), Vector2.DOWN, _label(exit))


## Seta avulsa em [param at] (coordenadas deste nó), apontando para [param direction].
## Nome da passagem; trancada para quem joga aqui, diz o que falta vencer.
static func _label(exit: RoomExit) -> String:
	if exit.requires != &"" and not WorldKeys.has(Profile.state, exit.requires):
		return "%s (%s)" % [exit.label, WorldKeys.hint(exit.requires)]
	return exit.label


func add_mark(at: Vector2, direction: Vector2, label: String = "") -> void:
	_marks.append({"at": at, "direction": direction, "label": label})


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _draw() -> void:
	var pulse := 0.5 + 0.5 * sin(_time * 3.0)
	for mark: Dictionary in _marks:
		var direction: Vector2 = mark["direction"]
		var at: Vector2 = mark["at"] + direction * pulse * 3.0
		var side := direction.orthogonal() * SIZE
		var color := Color(COLOR, 0.45 + 0.4 * pulse)
		for offset: float in [0.0, -6.0]:
			var tip := at + direction * (SIZE + offset)
			draw_polyline(PackedVector2Array([tip - direction * SIZE + side, tip, tip - direction * SIZE - side]), color, 1.0)
		var label: String = mark["label"]
		if label.is_empty():
			continue
		# O nome do outro lado, sempre para dentro da sala.
		var base: Vector2 = mark["at"]
		var width := 160.0
		var origin := base + Vector2(-width * 0.5, -12.0)
		var align := HORIZONTAL_ALIGNMENT_CENTER
		if direction == Vector2.LEFT:
			origin = base + Vector2(-6.0, -12.0)
			align = HORIZONTAL_ALIGNMENT_LEFT
		elif direction == Vector2.RIGHT:
			origin = base + Vector2(6.0 - width, -12.0)
			align = HORIZONTAL_ALIGNMENT_RIGHT
		elif direction == Vector2.UP:
			origin = base + Vector2(-width * 0.5, 20.0)
		draw_string(_font, origin + Vector2.ONE, label, align, width, 8, Color(0, 0, 0, 0.7))
		draw_string(_font, origin, label, align, width, 8, Color(LABEL, 0.75))
