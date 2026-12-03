class_name HudOrnate
extends RefCounted
## Barra ornamentada da HUD: uma bola de ossos entrelaçados na ponta e uma
## trança de espinha enrolada num tubo de vidro que enche de sangue (vida)
## ou de azul (mana). A bola faz parte da medida: é a última a esvaziar.
##
## A arte vem de [code]tools/art/build_hud.py[/code] em três camadas do mesmo
## tamanho: tubo vazio, tubo cheio (recortado aqui pela fração) e a caveira
## por cima. Ela é mais fina que a pixel art do jogo: cada pixel do desenho
## vale um terço de pixel do cenário ([constant SCALE]).

const SCALE := 1.0 / 3.0
## Onde o tubo fica dentro da peça, em pixels da arte (ver build_hud.py).
const TUBE_X := 4.0
const TUBE_Y := 33.0
const TUBE_HEIGHT := 21.0
## Parte do começo do tubo que não conta como medida.
const TUBE_HIDDEN := 0.0
## Onde acabam os ossos: dali para a frente o tubo fica livre para o número.
const TEXT_FROM := 190.0
## Tampa de ferro no fim da peça, depois do tubo.
const TUBE_END := 34.0

## Pescoço do encaixe de ferro, à esquerda da bola (ver build_hud.py).
const SOCKET_NECK := 14.0

const TEXT := Color(0.96, 0.92, 0.84)
const TEXT_EDGE := Color(0.03, 0.02, 0.02, 0.9)
const FONT_SIZE := 7

const _DIR := "res://assets/ui/hud/"

static var _textures: Dictionary = {}


## Tamanho da barra na tela (em pixels do jogo).
static func size(kind: StringName) -> Vector2:
	return _texture(kind, &"head").get_size() * SCALE


## Trecho útil do tubo na tela: de onde a medida começa até onde acaba.
static func tube(kind: StringName, at: Vector2) -> Rect2:
	var length := _texture(kind, &"head").get_width() - TUBE_X - TUBE_HIDDEN - TUBE_END
	return Rect2(at + Vector2(TUBE_X + TUBE_HIDDEN, TUBE_Y) * SCALE, Vector2(length, TUBE_HEIGHT) * SCALE)


## Desenha a barra com [param ratio] do tubo cheio. [param tint] colore o
## líquido (pulsar com pouca vida, brilhar com a mana cheia).
static func draw(canvas: CanvasItem, kind: StringName, at: Vector2, ratio: float, tint: Color = Color.WHITE) -> void:
	var empty := _texture(kind, &"empty")
	var full := _texture(kind, &"full")
	var whole := Rect2(at, empty.get_size() * SCALE)
	canvas.draw_texture_rect(empty, whole, false)
	var span := tube(kind, at)
	var filled := span.position.x - at.x + span.size.x * clampf(ratio, 0.0, 1.0)
	if ratio >= 1.0:
		filled = whole.size.x
	if ratio > 0.0:
		canvas.draw_texture_rect_region(full, Rect2(at, Vector2(filled, whole.size.y)),
			Rect2(Vector2.ZERO, Vector2(filled, whole.size.y) / SCALE), tint)
	if ratio > 0.0 and ratio < 1.0:
		# Menisco: um fio claro onde o líquido acaba.
		canvas.draw_rect(Rect2(at.x + filled - SCALE, span.position.y + SCALE * 2.0, SCALE, span.size.y - SCALE * 4.0),
			Color(1, 1, 1, 0.55))


## Faixa clara entre duas frações: a vida que acabou de ser perdida.
static func draw_ghost(canvas: CanvasItem, kind: StringName, at: Vector2, from: float, to: float, color: Color) -> void:
	if to <= from:
		return
	var span := tube(kind, at).grow_individual(0.0, -SCALE * 2.0, 0.0, -SCALE * 2.0)
	canvas.draw_rect(Rect2(span.position.x + span.size.x * from, span.position.y, span.size.x * (to - from), span.size.y), color)


## Riscos no vidro a cada [param step] pontos de um total de [param total].
static func draw_ticks(canvas: CanvasItem, kind: StringName, at: Vector2, total: float, step: float, alpha: float) -> void:
	if total <= 0.0 or step <= 0.0:
		return
	var span := tube(kind, at).grow_individual(0.0, -SCALE * 2.0, 0.0, -SCALE * 2.0)
	# Vida muito alta: alarga o passo para os riscos não virarem um pente.
	while span.size.x * step / total < 6.0:
		step *= 2.0
	var value := step
	while value < total - 0.01:
		var x := span.position.x + span.size.x * value / total
		canvas.draw_rect(Rect2(x - SCALE, span.position.y, SCALE * 2.0, span.size.y), Color(0, 0, 0, alpha))
		canvas.draw_rect(Rect2(x + SCALE, span.position.y, SCALE, span.size.y), Color(1, 1, 1, alpha * 0.25))
		value += step


## A gaiola de ossos, por cima do líquido.
static func draw_head(canvas: CanvasItem, kind: StringName, at: Vector2) -> void:
	var head := _texture(kind, &"head")
	canvas.draw_texture_rect(head, Rect2(at, head.get_size() * SCALE), false)
	# O encaixe de ferro abraça a bola e entra na moldura do retrato.
	var socket := _load(&"bar_socket")
	canvas.draw_texture_rect(socket, Rect2(at - Vector2(SOCKET_NECK, 0) * SCALE, socket.get_size() * SCALE), false)


## O número "atual/máximo" no meio do tubo, com contorno escuro.
static func draw_value(canvas: CanvasItem, kind: StringName, at: Vector2, font: Font, current: int, maximum: int) -> void:
	var text := "%d/%d" % [current, maximum]
	var span := tube(kind, at)
	span = span.grow_individual(-(TEXT_FROM - TUBE_X - TUBE_HIDDEN) * SCALE, 0.0, 0.0, 0.0)
	var base := Vector2(span.position.x, span.position.y + span.size.y * 0.5 + FONT_SIZE * 0.36)
	for offset: Vector2 in [Vector2(-1, 0), Vector2(1, 0), Vector2(0, -1), Vector2(0, 1)]:
		canvas.draw_string(font, base + offset * 0.67, text, HORIZONTAL_ALIGNMENT_CENTER, span.size.x, FONT_SIZE, TEXT_EDGE)
	canvas.draw_string(font, base, text, HORIZONTAL_ALIGNMENT_CENTER, span.size.x, FONT_SIZE, TEXT)


static func _texture(kind: StringName, layer: StringName) -> Texture2D:
	return _load("%s_%s" % [kind, layer])


static func _load(key: String) -> Texture2D:
	if not _textures.has(key):
		_textures[key] = load(_DIR + key + ".png")
	return _textures[key]
