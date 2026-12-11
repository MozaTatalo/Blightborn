class_name RegionSeal
extends RefCounted
## O selo da região: o pouco que fica na tela sobre a praga. Um medalhão
## pequeno de ferro (o mesmo da HUD do herói) com um líquido que sobe com a
## praga e muda de cor com a faixa, a palavra do estado embaixo e, só quando
## há, o evento em curso e o chefe global desperto.
##
## O retrato inteiro da região fica no mural do Refúgio ([RegionBoardMenu]).
## Só desenha: quem chama é o painel da cena ([code]_draw[/code]), que
## precisa de filtro liso (o ferro é arte fina, reduzida).

const TEXT := Color(0.82, 0.78, 0.70)
const TEXT_DIM := Color(0.55, 0.52, 0.48)
const ASH := Color(0.50, 0.53, 0.60)
const SICK := Color(0.56, 0.74, 0.24)
const BLOOD := Color(0.74, 0.13, 0.10)
const BACK := Color(0.05, 0.04, 0.06)
## Pedaço do ferro da HUD que serve de medalhão, e o vão dele (px da arte).
const MEDALLION := Rect2(0, 0, 104, 124)
const HOLE := Rect2(32, 35, 56, 54)
const SCALE := 0.316
const BAND_NAMES: Array[String] = ["Contida", "Disputada", "Tomada"]
const _POINTS := 28


static func band_color(band: int) -> Color:
	return [ASH, SICK, BLOOD][clampi(band, 0, 2)]


## Desenha o selo com o centro do medalhão em [param center]. [param detail]
## acrescenta os números do evento (no mundo, onde eles importam).
static func draw(canvas: CanvasItem, center: Vector2, font: Font, time: float, detail: bool) -> void:
	# Na introdução o herói acabou de acordar: não sabe nada da região.
	if WorldState.plague < 0 or WorldState.room_id in WorldAtlas.INTRO:
		return
	var band := clampi(WorldState.plague_band, 0, 2)
	var color := band_color(band)
	var hole := Rect2(center - HOLE.size * SCALE * 0.5, HOLE.size * SCALE)
	var radius := hole.size.x * 0.5 + 0.6
	canvas.draw_circle(center, radius, BACK)
	_liquid(canvas, center, radius - 0.4, WorldState.plague / 100.0, color, time)
	canvas.draw_arc(center, radius - 0.6, 0.0, TAU, _POINTS, Color(0, 0, 0, 0.5), 1.2, true)
	var iron: Texture2D = load("res://assets/ui/hud/hud_frame.png")
	var at := hole.position - HOLE.position * SCALE
	canvas.draw_texture_rect_region(iron, Rect2(at, MEDALLION.size * SCALE), MEDALLION)

	var below := center.y + radius + 11.0
	_text(canvas, font, BAND_NAMES[band].to_upper(), Vector2(center.x - 100.0, below), 200.0, 8, color.lightened(0.25))
	below += 10.0
	if WorldState.region_event != 0:
		var line := WorldState.event_line() if detail else WorldState.event_title(WorldState.region_event)
		_text(canvas, font, line.to_upper(), Vector2(center.x - 200.0, below), 400.0, 8, BLOOD.lightened(0.2))
		below += 10.0
	if WorldState.global_boss_awake:
		# Uma brasa vermelha pulsando ao lado do selo: ela está de pé.
		var pulse := 0.6 + 0.4 * sin(time * 4.0)
		var ember := center + Vector2(radius + 9.0, 0.0)
		canvas.draw_circle(ember, 3.6, Color(BLOOD, 0.25 * pulse))
		canvas.draw_circle(ember, 1.8, Color(BLOOD.lightened(0.3), pulse))
		_text(canvas, font, "%s · %d%%" % [WorldAtlas.GLOBAL_BOSS_TITLE.to_upper(), WorldState.global_boss_health],
			Vector2(center.x - 200.0, below), 400.0, 8, Color(BLOOD.lightened(0.2), 0.6 + 0.4 * pulse))


## O líquido dentro do aro: um círculo cortado na altura de [param ratio].
static func _liquid(canvas: CanvasItem, center: Vector2, radius: float, ratio: float, color: Color, time: float) -> void:
	ratio = clampf(ratio, 0.0, 1.0)
	if ratio <= 0.01:
		return
	var level := center.y + radius - 2.0 * radius * ratio
	if ratio >= 0.98:
		canvas.draw_circle(center, radius, color.darkened(0.25))
		return
	# O arco de baixo, de uma ponta à outra da linha do líquido.
	var from := asin(clampf((level - center.y) / radius, -1.0, 1.0))
	var points := PackedVector2Array()
	for index: int in _POINTS + 1:
		points.append(center + Vector2.from_angle(lerpf(from, PI - from, float(index) / _POINTS)) * radius)
	canvas.draw_colored_polygon(points, color.darkened(0.25))
	var half := cos(from) * radius - 0.5
	canvas.draw_line(Vector2(center.x - half, level), Vector2(center.x + half, level), Color(color.lightened(0.45), 0.5 + 0.2 * sin(time * 2.0)), 0.7, true)


static func _text(canvas: CanvasItem, font: Font, text: String, at: Vector2, width: float, font_size: int, color: Color) -> void:
	canvas.draw_string(font, at + Vector2.ONE, text, HORIZONTAL_ALIGNMENT_CENTER, width, font_size, Color(0, 0, 0, color.a * 0.8))
	canvas.draw_string(font, at, text, HORIZONTAL_ALIGNMENT_CENTER, width, font_size, color)
