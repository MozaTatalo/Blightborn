class_name HudGauge
extends RefCounted
## Desenha uma barra da HUD (vida, mana) com moldura de ferro, calha funda,
## enchimento com volume e o número "atual/máximo" por cima.
##
## Só desenha: quem chama diz o retângulo de fora, a fração cheia e as cores.
## A moldura come [constant BORDER] pixels de cada lado; o resto é a calha.

## Espessura da moldura (contorno escuro + filete de metal).
const BORDER := 2
## Largura do reforço de metal em cada ponta da barra.
const CAP := 3

const OUTLINE := Color(0.03, 0.02, 0.02, 0.95)
const METAL := Color(0.42, 0.36, 0.28)
const METAL_LIGHT := Color(0.74, 0.66, 0.50)
const METAL_DARK := Color(0.17, 0.14, 0.12)
const TROUGH := Color(0.09, 0.07, 0.07)
const TROUGH_SHADE := Color(0.03, 0.02, 0.03)
const TEXT := Color(0.96, 0.92, 0.84)
const TEXT_EDGE := Color(0.03, 0.02, 0.02, 0.9)
const FONT_SIZE := 8


## Moldura e calha vazia. Os cantos ficam sem pixel: a barra parece forjada,
## não recortada à régua.
static func draw_frame(canvas: CanvasItem, outer: Rect2) -> void:
	canvas.draw_rect(Rect2(outer.position + Vector2(1, 0), outer.size - Vector2(2, 0)), OUTLINE)
	canvas.draw_rect(Rect2(outer.position + Vector2(0, 1), outer.size - Vector2(0, 2)), OUTLINE)
	var ring := outer.grow(-1.0)
	canvas.draw_rect(ring, METAL)
	canvas.draw_rect(Rect2(ring.position, Vector2(ring.size.x, 1)), METAL_LIGHT)
	canvas.draw_rect(Rect2(ring.position.x, ring.end.y - 1.0, ring.size.x, 1), METAL_DARK)
	canvas.draw_rect(Rect2(ring.end.x - 1.0, ring.position.y + 1.0, 1, ring.size.y - 1.0), METAL_DARK)
	_draw_cap(canvas, Rect2(ring.position + Vector2(0, 1), Vector2(CAP, ring.size.y - 2.0)))
	_draw_cap(canvas, Rect2(ring.end.x - CAP, ring.position.y + 1.0, CAP, ring.size.y - 2.0))
	var well := inner(outer)
	canvas.draw_rect(well, TROUGH)
	# Sombra da moldura caindo dentro da calha.
	canvas.draw_rect(Rect2(well.position, Vector2(well.size.x, 1)), TROUGH_SHADE)
	canvas.draw_rect(Rect2(well.position, Vector2(1, well.size.y)), TROUGH_SHADE)


## A calha: onde o enchimento é desenhado.
static func inner(outer: Rect2) -> Rect2:
	return outer.grow_individual(-float(BORDER + CAP - 1), -float(BORDER), -float(BORDER + CAP - 1), -float(BORDER))


## Enchimento com volume: brilho em cima, cor cheia no meio, sombra embaixo
## e um fio claro na ponta enquanto a barra não está cheia nem vazia.
static func draw_fill(canvas: CanvasItem, outer: Rect2, ratio: float, color: Color, glint: bool = true) -> void:
	var well := inner(outer)
	var width := roundf(well.size.x * clampf(ratio, 0.0, 1.0))
	if width <= 0.0:
		return
	var rows := int(well.size.y)
	for row: int in rows:
		canvas.draw_rect(Rect2(well.position.x, well.position.y + row, width, 1), _row_color(color, row, rows))
	if glint and width < well.size.x and width >= 2.0:
		canvas.draw_rect(Rect2(well.position.x + width - 1.0, well.position.y, 1, well.size.y),
			Color(color.lightened(0.55), 0.9))


## Faixa lisa (a vida que acabou de ser perdida, antes de escoar).
static func draw_flat(canvas: CanvasItem, outer: Rect2, ratio: float, color: Color) -> void:
	var well := inner(outer)
	var width := roundf(well.size.x * clampf(ratio, 0.0, 1.0))
	if width > 0.0:
		canvas.draw_rect(Rect2(well.position, Vector2(width, well.size.y)), color)


## Marcas a cada [param step] pontos de um total de [param total].
## [param solid] corta a barra de cima a baixo (os quartos da mana); sem ele
## é só um entalhe discreto (a régua da vida).
static func draw_ticks(canvas: CanvasItem, outer: Rect2, total: float, step: float, solid: bool) -> void:
	if total <= 0.0 or step <= 0.0:
		return
	var well := inner(outer)
	# Vida muito alta: alarga o passo para as marcas não virarem um pente.
	while well.size.x * step / total < 6.0:
		step *= 2.0
	var value := step
	while value < total - 0.01:
		var x := well.position.x + roundf(well.size.x * value / total)
		if solid:
			canvas.draw_rect(Rect2(x, well.position.y, 1, well.size.y), OUTLINE)
			canvas.draw_rect(Rect2(x - 1.0, well.position.y + 1.0, 1, well.size.y - 1.0), Color(0, 0, 0, 0.25))
		else:
			canvas.draw_rect(Rect2(x, well.position.y, 1, well.size.y), Color(0, 0, 0, 0.32))
			canvas.draw_rect(Rect2(x, well.position.y, 1, 2), Color(0, 0, 0, 0.55))
			canvas.draw_rect(Rect2(x, well.end.y - 2.0, 1, 2), Color(0, 0, 0, 0.55))
		value += step


## O número no meio da barra, com contorno escuro para ler sobre qualquer cor.
static func draw_value(canvas: CanvasItem, outer: Rect2, font: Font, current: int, maximum: int) -> void:
	var text := "%d/%d" % [current, maximum]
	var well := inner(outer)
	var at := Vector2(well.position.x, well.position.y + roundf((well.size.y + FONT_SIZE) * 0.5) - 1.0)
	for offset: Vector2 in [Vector2(-1, 0), Vector2(1, 0), Vector2(0, -1), Vector2(0, 1), Vector2(1, 1)]:
		canvas.draw_string(font, at + offset, text, HORIZONTAL_ALIGNMENT_CENTER, well.size.x, FONT_SIZE, TEXT_EDGE)
	canvas.draw_string(font, at, text, HORIZONTAL_ALIGNMENT_CENTER, well.size.x, FONT_SIZE, TEXT)


## Reforço da ponta: chapa de metal com um rebite no meio.
static func _draw_cap(canvas: CanvasItem, cap: Rect2) -> void:
	canvas.draw_rect(cap, METAL)
	canvas.draw_rect(Rect2(cap.position, Vector2(1, cap.size.y)), METAL_LIGHT)
	canvas.draw_rect(Rect2(cap.end.x - 1.0, cap.position.y, 1, cap.size.y), METAL_DARK)
	var middle := cap.position + Vector2(1, floorf(cap.size.y * 0.5) - 1.0)
	canvas.draw_rect(Rect2(middle, Vector2(1, 1)), METAL_LIGHT.lightened(0.3))
	canvas.draw_rect(Rect2(middle + Vector2(0, 1), Vector2(1, 1)), METAL_DARK)


static func _row_color(color: Color, row: int, rows: int) -> Color:
	if row == 0:
		return color.lightened(0.42)
	if row == 1 and rows >= 5:
		return color.lightened(0.18)
	if row == rows - 1:
		return color.darkened(0.45)
	if row == rows - 2 and rows >= 5:
		return color.darkened(0.22)
	return color
