class_name RoomTerrain
extends Node2D
## Desenha o terreno de uma sala: o maciço (recheio de alvenaria com a capa
## de piso por cima), os andaimes e as miudezas. É estático: desenha uma vez.

const BLOCK := preload("res://assets/stage/block.png")
const PLANKS := preload("res://assets/stage/platform.png")
const POST := preload("res://assets/stage/post.png")
## Altura (px) da faixa do chão que serve de capa: o trecho iluminado, antes
## de a textura sumir no escuro.
const CAP_HEIGHT := 64.0
## Um esteio só desce até o apoio se ele estiver a esta distância (px);
## senão o andaime fica preso por mãos-francesas curtas.
const POST_REACH := 150.0
const BRACE := 14.0
const POST_SPACING := 64.0
const SINK := 1.0
const EDGE := Color(0.03, 0.03, 0.04)
## Na camada da frente, quanto do topo de cada maciço fica de fora (px): pés
## e miudezas que afundam um pouco no piso continuam à mostra.
const FRONT_SKIP := 4.0

## Camada da frente: repete só os maciços, por cima dos atores, para a
## espada ou a capa de quem encosta numa parede sumir atrás dela em vez de
## aparecer por cima. Sem andaimes nem miudezas.
var front: bool = false

var _layout: RoomLayout
var _catalog: PropCatalog
var _solids: Array[Rect2] = []


func setup(layout: RoomLayout, catalog: PropCatalog, solids: Array[Rect2]) -> void:
	_layout = layout
	_catalog = catalog
	_solids = solids
	queue_redraw()


func _draw() -> void:
	if _layout == null:
		return
	var skip := FRONT_SKIP if front else 0.0
	for solid: Rect2 in _solids:
		_fill(BLOCK, solid.grow_side(SIDE_TOP, -skip))
	var cap := _catalog.floor_texture(_layout.floor)
	for solid: Rect2 in _solids:
		for span: Vector2 in _exposed_top(solid):
			var height := minf(solid.size.y, CAP_HEIGHT)
			_tile(cap, span.x, span.y, solid.position.y, height, skip)
		# Laje solta: a face de baixo fica em sombra.
		if solid.end.y < 0.0:
			draw_rect(Rect2(solid.position.x, solid.end.y - 2.0, solid.size.x, 2.0), EDGE)
	if front:
		return
	for platform: Dictionary in _layout.platforms:
		_draw_platform(float(platform["x"]), -float(platform["height"]), float(platform["width"]))
	for decal: Dictionary in _layout.decals:
		var region := _catalog.decal_region(decal["name"])
		var at: Vector2 = decal["at"]
		var top_left := Vector2(roundf(at.x - region.size.x * 0.5), at.y + SINK - region.size.y)
		var target := Rect2(top_left, region.size)
		if decal.get("flip", false):
			target = Rect2(top_left + Vector2(region.size.x, 0.0), Vector2(-region.size.x, region.size.y))
		draw_texture_rect_region(_catalog.decals_texture, target, region)


## Trechos (x inicial, x final) do topo de [param solid] que ficam à mostra,
## isto é, sem outro maciço encostado por cima.
func _exposed_top(solid: Rect2) -> Array[Vector2]:
	var spans: Array[Vector2] = [Vector2(solid.position.x, solid.end.x)]
	var line := solid.position.y - 1.0
	for other: Rect2 in _solids:
		if other == solid or other.position.y > line or other.end.y <= line:
			continue
		var next: Array[Vector2] = []
		for span: Vector2 in spans:
			if other.end.x <= span.x or other.position.x >= span.y:
				next.append(span)
				continue
			if other.position.x > span.x:
				next.append(Vector2(span.x, other.position.x))
			if other.end.x < span.y:
				next.append(Vector2(other.end.x, span.y))
		spans = next
	return spans


## Altura (y) do apoio mais próximo abaixo do ponto, ou INF se não houver.
func _support_below(x: float, y: float) -> float:
	var best := INF
	for solid: Rect2 in _solids:
		if x >= solid.position.x and x <= solid.end.x and solid.position.y >= y:
			best = minf(best, solid.position.y)
	# Um andaime mais baixo também serve de apoio (andaime sobre andaime).
	for platform: Dictionary in _layout.platforms:
		var left := float(platform["x"])
		var deck := -float(platform["height"])
		if x >= left and x <= left + float(platform["width"]) and deck > y:
			best = minf(best, deck)
	return best


func _draw_platform(x: float, top: float, width: float) -> void:
	var posts := maxi(roundi(width / POST_SPACING), 1) + 1
	for index: int in posts:
		var post_x := roundf(x + 6.0 + (width - 12.0 - POST.get_width()) * index / (posts - 1))
		var support := _support_below(post_x + POST.get_width() * 0.5, top)
		var length := support - top - 4.0 if support - top <= POST_REACH else BRACE
		draw_texture_rect(POST, Rect2(post_x, top + 4.0, POST.get_width(), length), true)
	_tile(PLANKS, x, x + width, top, PLANKS.get_height())


## Repete [param texture] na horizontal de [param from] a [param to], com o
## topo em [param top], mostrando só as [param height] primeiras linhas
## (menos as [param skip] de cima).
func _tile(texture: Texture2D, from: float, to: float, top: float, height: float, skip: float = 0.0) -> void:
	var period := float(texture.get_width())
	var x := floorf(from / period) * period
	while x < to:
		var left := maxf(x, from)
		var right := minf(x + period, to)
		draw_texture_rect_region(texture, Rect2(left, top + skip, right - left, height - skip),
			Rect2(left - x, skip, right - left, height - skip))
		x += period


## Preenche [param rect] repetindo [param texture] nos dois sentidos, sempre
## alinhada ao mundo (maciços vizinhos emendam sem costura).
func _fill(texture: Texture2D, rect: Rect2) -> void:
	var period := Vector2(texture.get_size())
	var y := floorf(rect.position.y / period.y) * period.y
	while y < rect.end.y:
		var top := maxf(y, rect.position.y)
		var bottom := minf(y + period.y, rect.end.y)
		var x := floorf(rect.position.x / period.x) * period.x
		while x < rect.end.x:
			var left := maxf(x, rect.position.x)
			var right := minf(x + period.x, rect.end.x)
			draw_texture_rect_region(texture, Rect2(left, top, right - left, bottom - top),
				Rect2(left - x, top - y, right - left, bottom - top))
			x += period.x
		y += period.y
