class_name RoomHints
extends Node2D
## As dicas da introdução pintadas no cenário, estilo cartaz (pedido do
## Italo: texto na tela como o Cuphead). Cada dica fica num ponto da sala
## ([member RoomLayout.hints]) e mostra a tecla que o jogador usa agora:
## [code]{jump}[/code] vira "C", "Espaço"... conforme as teclas dele.
## Não escurecem com a sala e acendem quando o herói chega perto.
##
## A introdução é a mesma para todos os heróis, mas o Z segurado de cada um
## é diferente: [code]{Sig}[/code] vira o nome do recurso do herói em uso
## ("Brasa" no Aurélio) e [code]{sig_cmd}[/code] o comando dele em
## minúsculas ("atiçar"), tirados da ficha ([SignatureData]).

const FONT := preload("res://assets/fonts/GermaniaOne.ttf")
const SIZE := 20
const KEY_SIZE := 16
const INK := Color(0.93, 0.88, 0.76)
const KEY_INK := Color(1.0, 0.82, 0.45)
const SHADOW := Color(0.05, 0.04, 0.04, 0.9)
## Distância (px) em que a dica fica inteira; longe, ela some até [constant FAR_ALPHA].
const NEAR := 260.0
const FAR_ALPHA := 0.25

var hero: Node2D
var _hints: Array[Dictionary] = []


func _ready() -> void:
	var mat := CanvasItemMaterial.new()
	mat.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	material = mat


func setup(layout: RoomLayout) -> void:
	_hints = layout.hints


func _process(_delta: float) -> void:
	if hero == null:
		hero = get_tree().get_first_node_in_group(&"hero") as Node2D
	queue_redraw()


## Troca {Sig} e {sig_cmd} pelo recurso e pelo comando do herói em uso.
func _signature_words(text: String) -> String:
	if not text.contains("{Sig}") and not text.contains("{sig_cmd}"):
		return text
	var data: SignatureData = null
	if hero != null and hero.get(&"signature") != null:
		data = hero.get(&"signature").get(&"data")
	var label := data.label if data != null and data.label != "" else "A força"
	var command := data.command.to_lower() if data != null and data.command != "" else "soltar"
	return text.replace("{Sig}", label).replace("{sig_cmd}", command)


## O texto com as teclas no lugar de {acao}, em pedaços: [texto, é_tecla].
static func pieces(text: String) -> Array:
	var out: Array = []
	var rest := text
	while true:
		var open := rest.find("{")
		var close := rest.find("}", open)
		if open < 0 or close < 0:
			out.append([rest, false])
			break
		out.append([rest.left(open), false])
		out.append([Controls.key(StringName(rest.substr(open + 1, close - open - 1))), true])
		rest = rest.substr(close + 1)
	return out


func _draw() -> void:
	for hint: Dictionary in _hints:
		var at: Vector2 = hint["at"]
		var alpha := 1.0
		if hero != null:
			var gap := absf(to_local(hero.global_position).x - at.x)
			alpha = clampf(1.0 - (gap - NEAR * 0.5) / NEAR, FAR_ALPHA, 1.0)
		var lines: PackedStringArray = _signature_words(str(hint["text"])).split("\n")
		var y := at.y - (lines.size() - 1) * SIZE
		for line: String in lines:
			_draw_line(line, Vector2(at.x, y), alpha)
			y += SIZE + 2


func _draw_line(line: String, center: Vector2, alpha: float) -> void:
	var parts := pieces(line)
	var width := 0.0
	for part: Array in parts:
		width += _width(part)
	var x := center.x - width * 0.5
	for part: Array in parts:
		var text: String = part[0]
		if part[1]:
			# Tecla: dentro de um quadradinho, cor de brasa.
			var w := _width(part)
			var box := Rect2(x, center.y - KEY_SIZE + 1, w, KEY_SIZE + 4)
			draw_rect(box, Color(0.08, 0.06, 0.05, 0.75 * alpha))
			draw_rect(box, Color(KEY_INK, 0.8 * alpha), false, 1.0)
			_text(text, Vector2(x + 4, center.y), KEY_SIZE, Color(KEY_INK, alpha))
		else:
			_text(text, Vector2(x, center.y), SIZE, Color(INK, alpha))
		x += _width(part)


func _width(part: Array) -> float:
	if part[1]:
		return FONT.get_string_size(part[0], HORIZONTAL_ALIGNMENT_LEFT, -1, KEY_SIZE).x + 8.0
	return FONT.get_string_size(part[0], HORIZONTAL_ALIGNMENT_LEFT, -1, SIZE).x


func _text(text: String, at: Vector2, font_size: int, color: Color) -> void:
	draw_string(FONT, at + Vector2(1, 1), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color(SHADOW, SHADOW.a * color.a))
	draw_string(FONT, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)
