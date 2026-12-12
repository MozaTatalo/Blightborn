class_name HudOrnate
extends RefCounted
## A peça ornamentada da HUD do herói: um medalhão redondo de ferro escuro
## com espinhos para o retrato, um aro pequeno nele (nível do herói), duas
## barras com ponta de lança que saem do medalhão (vida em cima, mana
## embaixo). As casas de habilidade são da [SkillBar].
##
## A arte vem de [code]tools/art/build_hud.py[/code]: o ferro numa camada, e
## para cada barra o líquido cheio e o fundo vazio, todos na mesma tela.
## [constant BOXES] diz onde ficam os vãos. A arte é mais fina que a pixel
## art do cenário e entra reduzida ([constant SCALE]).

const SCALE := 0.7

const TEXT := Color(0.96, 0.92, 0.84)
const TEXT_EDGE := Color(0.03, 0.02, 0.02, 0.9)
const FONT_SIZE := 7
const SLOT_FONT_SIZE := 7
## Quanto do aro pequeno o ícone ocupa.
const SLOT_ICON_FILL := 0.95
## Ícone opcional da poção de vida (PNG quadrado, fundo transparente).
const POTION_ICON := "res://assets/ui/hud/potion_icon.png"
const PORTRAIT_BACK := Color(0.05, 0.04, 0.06)
## Fatia quadrada do retrato mostrada no medalhão (1 = a imagem inteira).
const PORTRAIT_TOP := 0.0
const PORTRAIT_ZOOM := 1.0
const _CIRCLE_POINTS := 40

## Vãos da peça, em pixels da arte. São os números que build_hud.py
## imprime: mudou a arte, copie para cá.
const BOXES := {
	"portrait": Rect2(32, 35, 56, 54),
	"slot": Rect2(81, 81, 12, 13),
	"health": Rect2(114, 43, 218, 12),
	"mana": Rect2(114, 67, 209, 14),
}

const _DIR := "res://assets/ui/hud/"

static var _textures: Dictionary = {}
## Canto da peça no último quadro desenhado (com o tremor de quando o herói
## apanha): quem desenha dentro dela em outro nó ([SkillBar]) acompanha.
static var corner: Vector2 = Vector2.ZERO


## Tamanho da peça inteira na tela.
static func size() -> Vector2:
	return _texture("hud_frame").get_size() * _scale()


## Trecho útil de um tubo na tela ([param kind]: "health" ou "mana").
static func tube(kind: String, at: Vector2) -> Rect2:
	return _box(kind, at)


## O retrato recortado em círculo no vão do medalhão.
## [param scale] troca a escala da peça (o medalhão solto dos menus).
static func draw_portrait(canvas: CanvasItem, at: Vector2, id: StringName, accent: Color, scale: float = -1.0) -> void:
	if scale <= 0.0:
		scale = _scale()
	var box: Rect2 = _boxes()["portrait"]
	var hole := Rect2(at + box.position * scale, box.size * scale).grow(1.5)
	var center := hole.get_center()
	var radius := hole.size * 0.5
	canvas.draw_circle(center, maxf(radius.x, radius.y), PORTRAIT_BACK)
	var texture := PortraitCatalog.texture(id)
	if texture != null:
		var points := PackedVector2Array()
		var uvs := PackedVector2Array()
		var side := PORTRAIT_ZOOM
		var full := texture.get_size()
		# Fatia quadrada em pixels, convertida para UV (0..1) de cada eixo.
		var slice := Vector2(side, side * full.x / full.y)
		var origin := Vector2((1.0 - slice.x) * 0.5, PORTRAIT_TOP)
		for i in _CIRCLE_POINTS:
			var dir := Vector2.from_angle(TAU * i / _CIRCLE_POINTS)
			points.append(center + dir * radius)
			uvs.append(origin + (dir * 0.5 + Vector2(0.5, 0.5)) * slice)
		canvas.draw_colored_polygon(points, Color.WHITE, uvs, texture)
	# Sombra do aro por dentro e um sopro da cor do herói embaixo.
	canvas.draw_arc(center, radius.x - 0.5, 0.0, TAU, _CIRCLE_POINTS, Color(0, 0, 0, 0.45), 1.5, true)
	canvas.draw_arc(center, radius.x - 1.5, PI * 0.15, PI * 0.85, 16, Color(accent, 0.35), 1.0, true)


## Fundo escuro e um número dentro do aro pequeno ("slot").
## Com [param icon], o ícone enche o aro e o número fica por cima.
static func draw_slot(canvas: CanvasItem, key: String, at: Vector2, font: Font, text: String, color: Color = TEXT, icon: Texture2D = null) -> void:
	var hole := _box(key, at)
	var center := hole.get_center()
	canvas.draw_circle(center, hole.size.x * 0.5 + 0.5, PORTRAIT_BACK)
	if icon != null:
		# Ícone encaixado no aro, com o número por cima dele.
		var side := hole.size.x * SLOT_ICON_FILL
		canvas.draw_texture_rect(icon, Rect2(center - Vector2(side, side) * 0.5, Vector2(side, side)), false)
	var base := Vector2(hole.position.x, center.y + SLOT_FONT_SIZE * 0.36)
	for offset: Vector2 in [Vector2(-1, 0), Vector2(1, 0), Vector2(0, -1), Vector2(0, 1)]:
		canvas.draw_string(font, base + offset * 0.67, text, HORIZONTAL_ALIGNMENT_CENTER, hole.size.x, SLOT_FONT_SIZE, TEXT_EDGE)
	canvas.draw_string(font, base, text, HORIZONTAL_ALIGNMENT_CENTER, hole.size.x, SLOT_FONT_SIZE, color)


## Fundo vazio e líquido até [param ratio] da barra. [param tint] colore o
## líquido (pulsar com pouca vida, brilhar com a mana cheia).
static func draw_liquid(canvas: CanvasItem, kind: String, at: Vector2, ratio: float, tint: Color = Color.WHITE) -> void:
	var empty := _texture(kind + "_empty")
	canvas.draw_texture_rect(empty, Rect2(at, empty.get_size() * _scale()), false)
	if ratio <= 0.0:
		return
	var span := tube(kind, at)
	var filled := span.position.x - at.x + span.size.x * clampf(ratio, 0.0, 1.0)
	var height := empty.get_height() * _scale()
	canvas.draw_texture_rect_region(_texture(kind + "_full"), Rect2(at, Vector2(filled, height)),
		Rect2(Vector2.ZERO, Vector2(filled, height) / _scale()), tint)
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


## O ferro, por cima do retrato e dos líquidos.
static func draw_frame(canvas: CanvasItem, at: Vector2) -> void:
	var frame := _texture("hud_frame")
	canvas.draw_texture_rect(frame, Rect2(at, frame.get_size() * _scale()), false)


## O número "atual/máximo" no meio da barra.
static func draw_value(canvas: CanvasItem, kind: String, at: Vector2, font: Font, current: int, maximum: int) -> void:
	var text := "%d/%d" % [current, maximum]
	var span := tube(kind, at)
	var base := Vector2(span.position.x, span.position.y + span.size.y * 0.5 + FONT_SIZE * 0.36)
	for offset: Vector2 in [Vector2(-1, 0), Vector2(1, 0), Vector2(0, -1), Vector2(0, 1)]:
		canvas.draw_string(font, base + offset * 0.67, text, HORIZONTAL_ALIGNMENT_CENTER, span.size.x, FONT_SIZE, TEXT_EDGE)
	canvas.draw_string(font, base, text, HORIZONTAL_ALIGNMENT_CENTER, span.size.x, FONT_SIZE, TEXT)


## O ícone da poção de vida, ou null enquanto o arquivo não existir.
static func potion_icon() -> Texture2D:
	if not _textures.has("potion_icon"):
		_textures["potion_icon"] = load(POTION_ICON) if ResourceLoader.exists(POTION_ICON) else null
	return _textures["potion_icon"]


## PROVISÓRIO: opções novas da peça para o Italo escolher (pastas em
## assets/ui/hud, números de tools/art/build_hud_options.py). "" = a atual.
const OPTIONS := {
	"r1": {"scale": 0.65, "tip": 14.0, "boxes": {
		"portrait": Rect2(28, 32, 60, 60), "slot": Rect2(87, 84, 19, 19),
		"health": Rect2(100, 43, 234, 12), "mana": Rect2(101, 67, 216, 13)}},
	"r2": {"scale": 0.9, "tip": 22.0, "boxes": {
		"portrait": Rect2(12, 21, 43, 43), "slot": Rect2(51, 60, 10, 10),
		"health": Rect2(79, 23, 189, 15), "mana": Rect2(80, 47, 122, 14)}},
}
static var option: String = "":
	set(value):
		option = value
		_textures.clear()


## Quanto a ponta de lança da mana passa do padrão (a brasa vem depois dela).
static func tip_extra() -> float:
	return OPTIONS[option]["tip"] if option != "" else 0.0


static func _scale() -> float:
	return OPTIONS[option]["scale"] if option != "" else SCALE


static func _boxes() -> Dictionary:
	return OPTIONS[option]["boxes"] if option != "" else BOXES


static func _box(key: String, at: Vector2) -> Rect2:
	var box: Rect2 = _boxes()[key]
	return Rect2(at + box.position * _scale(), box.size * _scale())


static func _texture(key: String) -> Texture2D:
	if not _textures.has(key):
		_textures[key] = load(_DIR + option + ("/" if option != "" else "") + key + ".png")
	return _textures[key]
