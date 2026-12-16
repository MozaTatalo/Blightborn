class_name RoomTerrain
extends Node2D
## Desenha o terreno de uma sala: o maciço (recheio de alvenaria com a capa
## de piso por cima), os andaimes e as miudezas. É estático: desenha uma vez.

const BLOCK := preload("res://assets/stage/block.png")
const PLANKS := preload("res://assets/stage/platform.png")
const POST := preload("res://assets/stage/post.png")
const BRACE_ART := preload("res://assets/stage/brace.png")
## Altura (px) da faixa do chão que serve de capa: o trecho iluminado, antes
## de a textura sumir no escuro.
const CAP_HEIGHT := 64.0
## A céu aberto não há parede atrás: a viga desce em dois esteios (só nas
## pontas) até um apoio a esta distância (px); senão, mãos-francesas.
const POST_REACH := 150.0
## Viga comprida ganha mais um par de mãos-francesas a cada tanto (px).
const BRACE_SPACING := 260.0
## Tábua até esta largura (px), a céu aberto, leva um esteio só, no meio.
const SHORT_BOARD := 160.0
## Uma ponta a esta distância (px) de um maciço ou da borda entra na parede.
const WALL_GAP := 6.0
## Laje de pedra: espessura (px) e sombra de baixo.
const LEDGE_THICKNESS := 14.0
const SINK := 1.0
## Pilar debaixo de laje a céu aberto: quanto é mais estreito que ela de
## cada lado (px) e o véu que o joga para o fundo.
const PIER_INSET := 12.0
const PIER_SHADE := Color(0.02, 0.02, 0.04, 0.28)
## Laje mais larga que isto leva dois pilares, desta largura (px).
const PIER_WIDE := 110.0
const PIER_WIDTH := 34.0
const EDGE := Color(0.03, 0.03, 0.04)
## Na camada da frente, quanto do topo de cada maciço fica de fora (px): pés
## e miudezas que afundam um pouco no piso continuam à mostra.
const FRONT_SKIP := 4.0
## Sombra do maciço na parede do fundo: faixas de [constant WALL_SHADOW_STEP]
## px, da quina para fora.
const WALL_SHADOW: Array[Color] = [Color(0.0, 0.0, 0.02, 0.5), Color(0.0, 0.0, 0.02, 0.28), Color(0.0, 0.0, 0.02, 0.12)]
const WALL_SHADOW_STEP := 3.0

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


## Escurecer do chão para o fundo: começa a tantos px do piso, em degraus
## de tantos px, até a cor (e a opacidade) final.
const DEPTH_START := 22.0
const DEPTH_STEP := 12.0
const DEPTH_STEPS := 6
const DEPTH_SHADE := Color(0.015, 0.012, 0.03, 0.72)


func _draw() -> void:
	if _layout == null:
		return
	var skip := FRONT_SKIP if front else 0.0
	# Terra de fora da muralha: o chão é terra, e só o que é obra (lajes
	# soltas, paredes da borda) continua de pedra (Italo, 2026-12-16).
	var soil := _catalog.floor_fill(_layout.floor)
	if not front:
		_draw_wall_shadows()
	for solid: Rect2 in _solids:
		var body := soil if soil != null and _is_ground(solid) else BLOCK
		_fill(body, solid.grow_side(SIDE_TOP, -skip))
	var cap := _catalog.floor_texture(_layout.floor)
	var stone_cap := _catalog.floor_texture(_stone_floor())
	for solid: Rect2 in _solids:
		var top_cap := cap if soil == null or _is_ground(solid) else stone_cap
		for span: Vector2 in _exposed_top(solid):
			var height := minf(solid.size.y, CAP_HEIGHT)
			_tile(top_cap, span.x, span.y, solid.position.y, height, skip)
		if not front and _wall_behind_strip(solid.grow(2.0)):
			_draw_side_edges(solid)
		# Laje solta: a face de baixo fica em sombra.
		if solid.end.y < 0.0:
			draw_rect(Rect2(solid.position.x, solid.end.y - 2.0, solid.size.x, 2.0), EDGE)
			if not front and not _has_wall_behind(solid):
				_draw_pier(solid)
	if front:
		return
	for bridge: Dictionary in _layout.bridges:
		_draw_bridge(bridge)
	_draw_depth()
	if soil != null:
		_draw_soil_sides()
	_draw_lip(soil != null)
	for platform: Dictionary in _layout.platforms:
		var left := float(platform["x"])
		var top := -float(platform["height"])
		var width := float(platform["width"])
		var style: StringName = platform.get("style", &"beam")
		if style == &"roof":
			# Cumeeira de casa: o desenho da fachada já tem a viga.
			continue
		if style == &"ledge":
			_draw_ledge(left, top, width)
		else:
			_draw_platform(left, top, width)
	for decal: Dictionary in _layout.decals:
		var region := _catalog.decal_region(decal["name"])
		var at: Vector2 = decal["at"]
		var top_left := Vector2(roundf(at.x - region.size.x * 0.5), at.y + SINK - region.size.y)
		var target := Rect2(top_left, region.size)
		if decal.get("flip", false):
			target = Rect2(top_left + Vector2(region.size.x, 0.0), Vector2(-region.size.x, region.size.y))
		draw_texture_rect_region(_catalog.decals_texture, target, region)


## Sombra que cada maciço joga na parede do fundo, dos dois lados, e a
## quina escura da face: sem isso o degrau de alvenaria some na parede de
## alvenaria igual atrás dele (Escadarias do Castelo, pente fino 2026-12-16).
## Desenhada antes dos maciços: o vizinho encostado cobre a sombra.
func _draw_wall_shadows() -> void:
	for solid: Rect2 in _solids:
		for side: float in [-1.0, 1.0]:
			var x := solid.position.x if side < 0.0 else solid.end.x
			if x <= 0.0 or x >= _layout.size.x:
				continue
			for band: int in WALL_SHADOW.size():
				var left := x + WALL_SHADOW_STEP * band if side > 0.0 else x - WALL_SHADOW_STEP * (band + 1)
				var strip := Rect2(left, solid.position.y, WALL_SHADOW_STEP, minf(solid.size.y, _layout.size.y))
				if not _wall_behind_strip(strip):
					break
				draw_rect(strip, WALL_SHADOW[band])


## Linha escura nas faces de lado que não encostam em outro maciço.
func _draw_side_edges(solid: Rect2) -> void:
	for side: float in [-1.0, 1.0]:
		var x := solid.position.x - 1.0 if side < 0.0 else solid.end.x + 1.0
		if x <= 0.0 or x >= _layout.size.x:
			continue
		var covered := false
		for other: Rect2 in _solids:
			if other != solid and other.has_point(Vector2(x, solid.position.y + 2.0)):
				covered = true
				break
		if covered:
			continue
		var edge_x := solid.position.x if side < 0.0 else solid.end.x - 2.0
		draw_rect(Rect2(edge_x, solid.position.y, 2.0, solid.size.y), EDGE)


func _wall_behind_strip(strip: Rect2) -> bool:
	for wall: Rect2 in _layout.back_walls:
		if wall.intersects(strip):
			return true
	return false


## O chão escurece para o fundo, em degraus: quem manda na tela é a linha
## do piso, não meia tela de alvenaria igual. Só nos maciços que descem até
## a base da sala, a partir do topo à mostra de cada um.
func _draw_depth() -> void:
	for solid: Rect2 in _solids:
		if solid.end.y < 0.0:
			continue
		for span: Vector2 in _exposed_top(solid):
			for index: int in DEPTH_STEPS:
				var from := solid.position.y + DEPTH_START + DEPTH_STEP * index
				if from >= solid.end.y:
					break
				var until := solid.end.y if index == DEPTH_STEPS - 1 else minf(from + DEPTH_STEP, solid.end.y)
				var shade := DEPTH_SHADE
				shade.a *= float(index + 1) / DEPTH_STEPS
				draw_rect(Rect2(span.x, from, span.y - span.x, until - from), shade)


## Capim seco e torrõezinhos passando da linha do chão para cima, só no
## chão de terra (desenho, sem colisão; os pés de quem passa ficam na frente).
func _draw_lip(soil: bool) -> void:
	var lip := _catalog.floor_lip(_layout.floor)
	if lip == null:
		return
	var height := float(lip.get_height())
	for solid: Rect2 in _solids:
		if soil and not _is_ground(solid):
			continue
		for span: Vector2 in _exposed_top(solid):
			_tile(lip, span.x, span.y, solid.position.y - height, height)


## Barranco de terra: a face de lado de um chão mais alto ganha uma beira
## escura, para o corte não se confundir com o chão de baixo.
func _draw_soil_sides() -> void:
	for solid: Rect2 in _solids:
		if not _is_ground(solid):
			continue
		for side: float in [-1.0, 1.0]:
			var outside := solid.position.x - 1.0 if side < 0.0 else solid.end.x + 1.0
			if outside <= 0.0 or outside >= _layout.size.x:
				continue
			var until := minf(_support_below(outside, solid.position.y), solid.end.y)
			if until - solid.position.y < 2.0:
				continue
			var edge := solid.position.x if side < 0.0 else solid.end.x - 1.0
			draw_rect(Rect2(edge, solid.position.y + 1.0, 1.0, until - solid.position.y - 1.0), EDGE)
			draw_rect(Rect2(edge - side, solid.position.y + 2.0, 1.0, until - solid.position.y - 2.0),
					Color(EDGE, 0.45))


## Maciço de chão: desce até o fundo da sala e fica dentro dela, ou é o
## pé da parede da borda abaixo da linha do chão (debaixo de uma passagem).
## Laje solta e parede acima do chão não contam.
func _is_ground(solid: Rect2) -> bool:
	if solid.end.y < 0.0:
		return false
	var inside := solid.position.x >= 0.0 and solid.end.x <= _layout.size.x
	return inside or solid.position.y >= -1.0


## O chão das peças de pedra (lajes, degraus) numa sala de terra: as lajes
## gastas de sempre; nas outras salas, o próprio chão da sala.
func _stone_floor() -> StringName:
	return &"earth" if _layout.floor == &"soil" else _layout.floor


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


## Viga de madeira: o tabuado e, por baixo, só o que a segura. Ponta que
## encosta numa parede entra nela; a ponta solta leva uma mão-francesa
## (ou, a céu aberto, um esteio até o chão, se houver chão perto).
func _draw_platform(x: float, top: float, width: float) -> void:
	# Tábua curta a céu aberto: um esteio só, no meio, com duas mãos-francesas
	# (em T). Dois esteios por tábua viravam uma floresta de postes (Italo,
	# 2026-12-09, Passarela da Muralha).
	if _layout.open_sky and width <= SHORT_BOARD:
		var middle := roundf(x + width * 0.5 - POST.get_width() * 0.5)
		var below := _support_below(middle + POST.get_width() * 0.5, top)
		if below - top <= POST_REACH:
			draw_texture_rect(POST, Rect2(middle, top + 4.0, POST.get_width(), below - top - 4.0), true)
			_draw_brace(middle - 1.0, top, -1.0)
			_draw_brace(middle + POST.get_width() + 1.0, top, 1.0)
			_tile(PLANKS, x, x + width, top, PLANKS.get_height())
			return
	var ends: Array[float] = []
	if not _against_wall(x - WALL_GAP, top):
		ends.append(1.0)
	if not _against_wall(x + width + WALL_GAP, top):
		ends.append(-1.0)
	for side: float in ends:
		var edge := x + 4.0 if side > 0.0 else x + width - 4.0 - POST.get_width()
		var support := _support_below(edge + POST.get_width() * 0.5, top)
		if _layout.open_sky and support - top <= POST_REACH:
			draw_texture_rect(POST, Rect2(edge, top + 4.0, POST.get_width(), support - top - 4.0), true)
		else:
			_draw_brace(x + 2.0 if side > 0.0 else x + width - 2.0, top, side)
	# Viga comprida: mãos-francesas no meio, em pares de costas.
	var pairs := floori(width / BRACE_SPACING)
	for index: int in range(1, pairs + 1):
		var mid := roundf(x + width * index / float(pairs + 1))
		_draw_brace(mid - 3.0, top, -1.0)
		_draw_brace(mid + 3.0, top, 1.0)
	_tile(PLANKS, x, x + width, top, PLANKS.get_height())


## Mão-francesa debaixo do tabuado em [param at] (x da quina), virada para
## dentro da viga ([param side] 1 = a viga segue à direita).
func _draw_brace(at: float, top: float, side: float) -> void:
	var size := BRACE_ART.get_size()
	var y := top + PLANKS.get_height() - 4.0
	if side > 0.0:
		draw_texture_rect(BRACE_ART, Rect2(roundf(at), y, size.x, size.y), false)
	else:
		draw_texture_rect(BRACE_ART, Rect2(roundf(at), y, -size.x, size.y), false)


## Laje de pedra saindo da parede do fundo: alvenaria com a capa do piso e
## a face de baixo em sombra, sem nenhum esteio.
func _draw_ledge(x: float, top: float, width: float) -> void:
	var rect := Rect2(x, top, width, LEDGE_THICKNESS)
	if not _has_wall_behind(rect):
		_draw_pier(rect)
	# A sombra que a laje joga na parede, para ela sair da parede e não boiar.
	draw_rect(Rect2(x + 3.0, rect.end.y, width - 3.0, 4.0), Color(0.0, 0.0, 0.0, 0.35))
	_fill(BLOCK, rect)
	_tile(_catalog.floor_texture(_stone_floor()), x, x + width, top, LEDGE_THICKNESS)
	draw_rect(Rect2(x, rect.end.y - 2.0, width, 2.0), EDGE)
	draw_rect(Rect2(x, top, 1.0, LEDGE_THICKNESS), EDGE)
	draw_rect(Rect2(x + width - 1.0, top, 1.0, LEDGE_THICKNESS), EDGE)


## Os arcos debaixo do tabuleiro da ponte: alvenaria do tabuleiro até a base
## da sala, com um vão de arco redondo em cada lance; pelo vão se vê o fundo.
const BRIDGE_PIER := 26.0
const BRIDGE_CROWN := 10.0


func _draw_bridge(bridge: Dictionary) -> void:
	var from := float(bridge["from"])
	var to := float(bridge["to"])
	var deck := float(bridge["deck"])
	var bottom := RoomLayout.DEPTH
	var bays := maxi(1, roundi((to - from) / float(bridge["bay"])))
	var width := (to - from) / bays
	var radius := (width - BRIDGE_PIER) * 0.5
	var spring := deck + BRIDGE_CROWN + radius
	for row: int in int(bottom - deck):
		var y := deck + row
		var half := radius
		if y < spring:
			var rise := spring - y
			half = sqrt(maxf(0.0, radius * radius - rise * rise))
		var x := from
		for bay: int in bays:
			var middle := from + width * (bay + 0.5)
			var open_from := roundf(middle - half)
			var open_to := roundf(middle + half)
			if half < 1.0:
				open_to = open_from
			_fill(BLOCK, Rect2(x, y, open_from - x, 1.0))
			if open_to > open_from:
				draw_rect(Rect2(open_from - 1.0, y, 1.0, 1.0), EDGE)
				draw_rect(Rect2(open_to, y, 1.0, 1.0), EDGE)
			x = open_to
		_fill(BLOCK, Rect2(x, y, to - x, 1.0))
	# A alvenaria debaixo do tabuleiro fica na sombra; a beira do tabuleiro, escura.
	for bay: int in bays + 1:
		var pier := from + width * bay - BRIDGE_PIER * 0.5
		draw_rect(Rect2(pier, deck, BRIDGE_PIER, bottom - deck), PIER_SHADE)
	draw_rect(Rect2(from, deck - 2.0, to - from, 2.0), EDGE)
	# Lá embaixo é fundo e escuro: o vão e a alvenaria somem em degraus.
	var steps := 4
	var fade_from := deck + (bottom - deck) * 0.35
	var band := (bottom - fade_from) / steps
	for index: int in steps:
		var shade := DEPTH_SHADE
		shade.a *= float(index + 1) / steps
		draw_rect(Rect2(from, fade_from + band * index, to - from, band), shade)


## A laje tem de onde sair: a parede do fundo passa atrás dela ou uma das
## pontas encosta num maciço.
func _has_wall_behind(rect: Rect2) -> bool:
	for wall: Rect2 in _layout.back_walls:
		if wall.has_point(rect.get_center()):
			return true
	return _against_wall(rect.position.x - WALL_GAP, rect.position.y) \
		or _against_wall(rect.end.x + WALL_GAP, rect.position.y)


## A céu aberto não há parede de onde a laje saia: ela vira o topo de um
## pilar de alvenaria em ruína que desce até o chão, mais estreito que ela
## e escurecido (fica atrás de quem passa). Sem isso a laje boiava no céu
## (Italo, 2026-12-11).
func _draw_pier(slab: Rect2) -> void:
	var below := _support_below(slab.get_center().x, slab.end.y)
	if below == INF:
		return
	var bottom := below - slab.end.y
	if bottom <= 0.0:
		return
	# Laje curta: um pilar só. Laje comprida: um em cada ponta (um maciço
	# do tamanho dela viraria um prédio preto no meio do céu).
	var shafts: Array[Rect2] = []
	if slab.size.x <= PIER_WIDE:
		shafts.append(Rect2(slab.position.x + PIER_INSET, slab.end.y, slab.size.x - PIER_INSET * 2.0, bottom))
	else:
		shafts.append(Rect2(slab.position.x + PIER_INSET, slab.end.y, PIER_WIDTH, bottom))
		shafts.append(Rect2(slab.end.x - PIER_INSET - PIER_WIDTH, slab.end.y, PIER_WIDTH, bottom))
	for shaft: Rect2 in shafts:
		var foot := _support_below(shaft.get_center().x, slab.end.y)
		if foot == INF:
			continue
		shaft.size.y = foot - slab.end.y
		if not _is_solid_top(shaft.get_center().x, foot):
			# Em cima de tabuado não vai pilar de pedra: um esteio de madeira.
			var post := roundf(shaft.get_center().x - POST.get_width() * 0.5)
			draw_texture_rect(POST, Rect2(post, slab.end.y, POST.get_width(), shaft.size.y), true)
			continue
		_fill(BLOCK, shaft)
		# O capitel: uma fiada um pouco mais larga debaixo da laje.
		var collar := Rect2(shaft.position.x - 4.0, slab.end.y, shaft.size.x + 8.0, minf(8.0, shaft.size.y))
		_fill(BLOCK, collar)
		draw_rect(shaft, PIER_SHADE)
		draw_rect(collar, PIER_SHADE)
		draw_rect(Rect2(shaft.position.x, shaft.position.y, 1.0, shaft.size.y), EDGE)
		draw_rect(Rect2(shaft.end.x - 1.0, shaft.position.y, 1.0, shaft.size.y), EDGE)
		draw_rect(Rect2(collar.position.x, collar.end.y - 1.0, collar.size.x, 1.0), EDGE)


## O apoio na altura [param y] debaixo de [param x] é maciço (e não tábua).
func _is_solid_top(x: float, y: float) -> bool:
	for solid: Rect2 in _solids:
		if x >= solid.position.x and x <= solid.end.x and is_equal_approx(solid.position.y, y):
			return true
	# Laje de pedra (plataforma &"ledge") também segura pilar de pedra.
	for platform: Dictionary in _layout.platforms:
		if platform.get("style", &"beam") != &"ledge":
			continue
		var left := float(platform["x"])
		if x >= left and x <= left + float(platform["width"]) and is_equal_approx(-float(platform["height"]), y):
			return true
	return false


## Há maciço (ou a borda da sala) encostado no ponto, à altura do tabuado.
func _against_wall(x: float, top: float) -> bool:
	if x <= 0.0 or x >= _layout.size.x:
		return true
	for solid: Rect2 in _solids:
		if solid.grow(1.0).has_point(Vector2(x, top + 6.0)):
			return true
	return false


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
