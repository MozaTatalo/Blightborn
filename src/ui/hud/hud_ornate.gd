class_name HudOrnate
extends RefCounted
## A peça ornamentada da HUD do herói: moldura de ferro do retrato e, saindo
## do lado direito dela, uma espinha com poucas costelas que vira as barras
## de vida e de mana (tubos de vidro presos em gaiolas de costelas).
##
## A arte vem de [code]tools/art/build_hud.py[/code]: o ferro e os ossos numa
## camada, e para cada tubo o líquido cheio e o vidro vazio, todos na mesma
## tela. [constant BOXES] diz onde ficam o vão do retrato e o trecho útil de
## cada tubo. A arte é mais fina que a pixel art do cenário e entra
## reduzida ([constant SCALE]).

const SCALE := 0.5

const TEXT := Color(0.96, 0.92, 0.84)
const TEXT_EDGE := Color(0.03, 0.02, 0.02, 0.9)
const FONT_SIZE := 7
const PORTRAIT_BACK := Color(0.05, 0.04, 0.06)
## Fatia do retrato mostrada no vão (que é mais largo que alto): começa um
## pouco abaixo do topo, para pegar o rosto.
const PORTRAIT_TOP := 0.16

## Vão do retrato e trecho útil de cada tubo, em pixels da arte. São os
## números que build_hud.py imprime e grava em hud.json: mudou a arte,
## copie para cá.
const BOXES := {
	"portrait": Rect2(29, 28, 96, 55),
	"health": Rect2(210, 29, 215, 11),
	"mana": Rect2(223, 68, 134, 11),
}

const _DIR := "res://assets/ui/hud/"

static var _textures: Dictionary = {}


## Tamanho da peça inteira na tela.
static func size() -> Vector2:
	return _texture("hud_frame").get_size() * SCALE


## Trecho útil de um tubo na tela ([param kind]: "health" ou "mana").
static func tube(kind: String, at: Vector2) -> Rect2:
	return _box(kind, at)


## O retrato no vão da moldura, recortado para caber na largura.
static func draw_portrait(canvas: CanvasItem, at: Vector2, id: StringName, accent: Color) -> void:
	var hole := _box("portrait", at).grow(1.0)
	canvas.draw_rect(hole, PORTRAIT_BACK)
	canvas.draw_rect(Rect2(hole.position + Vector2(0, hole.size.y * 0.55), Vector2(hole.size.x, hole.size.y * 0.45)), Color(accent, 0.14))
	var texture := PortraitCatalog.texture(id)
	if texture == null:
		return
	var full := texture.get_size()
	var slice := full.x * hole.size.y / hole.size.x
	canvas.draw_texture_rect_region(texture, hole, Rect2(0, full.y * PORTRAIT_TOP, full.x, slice))


## Vidro vazio e líquido até [param ratio] do tubo. [param tint] colore o
## líquido (pulsar com pouca vida, brilhar com a mana cheia).
static func draw_liquid(canvas: CanvasItem, kind: String, at: Vector2, ratio: float, tint: Color = Color.WHITE) -> void:
	var empty := _texture(kind + "_empty")
	canvas.draw_texture_rect(empty, Rect2(at, empty.get_size() * SCALE), false)
	if ratio <= 0.0:
		return
	var span := tube(kind, at)
	var filled := span.position.x - at.x + span.size.x * clampf(ratio, 0.0, 1.0)
	var height := empty.get_height() * SCALE
	canvas.draw_texture_rect_region(_texture(kind + "_full"), Rect2(at, Vector2(filled, height)),
		Rect2(Vector2.ZERO, Vector2(filled, height) / SCALE), tint)
	if ratio < 1.0:
		# Menisco: um fio claro onde o líquido acaba.
		canvas.draw_rect(Rect2(at.x + filled - 0.5, span.position.y + 0.5, 0.5, span.size.y - 1.0), Color(1, 1, 1, 0.55))


## Faixa clara entre duas frações: a vida que acabou de ser perdida.
static func draw_ghost(canvas: CanvasItem, kind: String, at: Vector2, from: float, to: float, color: Color) -> void:
	if to <= from:
		return
	var span := tube(kind, at).grow_individual(0.0, -0.5, 0.0, -0.5)
	canvas.draw_rect(Rect2(span.position.x + span.size.x * from, span.position.y, span.size.x * (to - from), span.size.y), color)


## Riscos no vidro a cada [param step] pontos de um total de [param total].
static func draw_ticks(canvas: CanvasItem, kind: String, at: Vector2, total: float, step: float, alpha: float) -> void:
	if total <= 0.0 or step <= 0.0:
		return
	var span := tube(kind, at).grow_individual(0.0, -0.5, 0.0, -0.5)
	# Vida muito alta: alarga o passo para os riscos não virarem um pente.
	while span.size.x * step / total < 6.0:
		step *= 2.0
	var value := step
	while value < total - 0.01:
		var x := span.position.x + span.size.x * value / total
		canvas.draw_rect(Rect2(x - 0.34, span.position.y, 0.67, span.size.y), Color(0, 0, 0, alpha))
		value += step


## Ferro e ossos, por cima do retrato e dos líquidos.
static func draw_frame(canvas: CanvasItem, at: Vector2) -> void:
	var frame := _texture("hud_frame")
	canvas.draw_texture_rect(frame, Rect2(at, frame.get_size() * SCALE), false)


## O número "atual/máximo" na metade livre do tubo (depois das costelas).
static func draw_value(canvas: CanvasItem, kind: String, at: Vector2, font: Font, current: int, maximum: int) -> void:
	var text := "%d/%d" % [current, maximum]
	var span := tube(kind, at)
	span = span.grow_individual(-span.size.x * TEXT_SKIP[kind], 0.0, 0.0, 0.0)
	var base := Vector2(span.position.x, span.position.y + span.size.y * 0.5 + FONT_SIZE * 0.36)
	for offset: Vector2 in [Vector2(-1, 0), Vector2(1, 0), Vector2(0, -1), Vector2(0, 1)]:
		canvas.draw_string(font, base + offset * 0.67, text, HORIZONTAL_ALIGNMENT_CENTER, span.size.x, FONT_SIZE, TEXT_EDGE)
	canvas.draw_string(font, base, text, HORIZONTAL_ALIGNMENT_CENTER, span.size.x, FONT_SIZE, TEXT)


## Fração do começo de cada tubo coberta pelas costelas, onde o número não entra.
const TEXT_SKIP := {"health": 0.32, "mana": 0.34}


static func _box(key: String, at: Vector2) -> Rect2:
	var box: Rect2 = BOXES[key]
	return Rect2(at + box.position * SCALE, box.size * SCALE)


static func _texture(key: String) -> Texture2D:
	if not _textures.has(key):
		_textures[key] = load(_DIR + key + ".png")
	return _textures[key]
