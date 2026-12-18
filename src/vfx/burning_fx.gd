class_name BurningFx
extends Node2D
## Inimigo em chamas: enquanto a queimadura dura, labaredas pequenas lambem
## o corpo (umas atrás da silhueta, poucas na frente, nas bordas), brasas
## sobem, fumaça escura sai de cima e uma luz laranja tremula em volta.
##
## Vive como filho do inimigo (anda e cai junto). Quem acende é
## [method kindle]: no jogo local pela [Affliction], no online a cada pulso
## de queimadura que o servidor avisa. Folhas de chama da Pira
## (tools/art/gen_fx.py), sem esticar o pixel.

## Chamas pequenas (degrau 0) e médias (1) de [FlameSheets], pixel ou lisas.
const SMALL := 0
const MID := 1
const FRAMES := FlameSheets.FRAMES
const FPS := 13.0
const SMOKE := Color(0.13, 0.11, 0.10)
## Segundos para a chama baixar e apagar quando a queimadura acaba.
const FADE := 0.45

## Na frente do corpo (poucas chamas, nas bordas) ou atrás da silhueta.
var front: bool = false
## Corpo (relativo aos pés): tirado da área de acerto do inimigo.
var body: Rect2 = Rect2(-8.0, -40.0, 16.0, 40.0)

var _left: float = 0.0
var _time: float = 0.0
var _seed: int = 0
var _ember_wait: float = 0.0
var _light: PointLight2D
## Estilo liso dos efeitos (ver [ElementPalette]).
var _smooth: bool = false


## Acende (ou mantém aceso) o fogo em [param target] por [param seconds].
static func kindle(target: Node2D, seconds: float) -> void:
	if target == null or not target.is_inside_tree():
		return
	if DisplayServer.get_name() == "headless":
		return
	for is_front: bool in [false, true]:
		var key := "BurningFx_front" if is_front else "BurningFx_back"
		var node := target.get_node_or_null(key) as BurningFx
		if node == null:
			node = BurningFx.new()
			node.name = key
			node.front = is_front
			node.body = _body_of(target)
			target.add_child(node)
			if not is_front:
				# O corpo acende: chiado de carne pegando fogo e o crepitar
				# baixo enquanto ele arde (um só, por mais que queimem).
				Sfx.play(&"ignite_sizzle", -6.0)
				Sfx.loop_begin(&"burn_loop", -12.0)
				node.tree_exiting.connect(Sfx.loop_end.bind(&"burn_loop"))
				# Atrás da silhueta: antes do sprite filho e do desenho do pai.
				node.show_behind_parent = true
				target.move_child(node, 0)
		node._left = maxf(node._left, seconds)


static func _body_of(target: Node2D) -> Rect2:
	var shape: CollisionShape2D = null
	for child: Node in target.get_children():
		if child is Hurtbox:
			for part: Node in child.get_children():
				if part is CollisionShape2D:
					shape = part
					break
			break
	if shape != null and shape.shape is RectangleShape2D:
		var size := (shape.shape as RectangleShape2D).size
		var centre := target.to_local(shape.global_position)
		# A área de acerto é folgada: o corpo desenhado é um pouco menor.
		size *= Vector2(0.7, 0.85)
		return Rect2(centre.x - size.x * 0.5, minf(centre.y + size.y * 0.5, 0.0) - size.y, size.x, size.y)
	return Rect2(-8.0, -40.0, 16.0, 40.0)


func _ready() -> void:
	_seed = randi()
	# Queimadura é fogo: pintada pela rampa do fogo (ver ElementPalette).
	_smooth = ElementPalette.is_smooth()
	material = ElementPalette.material(&"fire", false, &"smooth" if _smooth else &"drawn")
	if _smooth:
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	if material == null:
		var mat := CanvasItemMaterial.new()
		mat.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
		material = mat
	if not front:
		_light = PointLight2D.new()
		_light.range_item_cull_mask = SideView.LIGHT_ALL
		_light.texture = SkillFx.glow_texture()
		_light.color = ElementPalette.light(&"fire", PyreFx.FLAME)
		_light.position = body.get_center()
		_light.scale = Vector2.ONE * (body.size.y + 40.0) / 32.0
		add_child(_light)


func _process(delta: float) -> void:
	_time += delta
	_left -= delta
	if _left <= -FADE:
		queue_free()
		return
	var health := get_parent().get_node_or_null(^"HealthComponent") as HealthComponent
	if health != null and health.is_dead:
		_left = minf(_left, 0.0)
	var strength := _strength()
	if _light:
		_light.energy = strength * (0.7 + 0.25 * sin(_time * 23.0) + 0.15 * sin(_time * 7.0))
	if not front and strength > 0.5:
		_ember_wait -= delta
		if _ember_wait <= 0.0:
			_ember_wait = 0.12
			var top := get_parent() as Node2D
			Vfx.embers(top.global_position + Vector2(randf_range(body.position.x, body.end.x), body.position.y + 4.0), 1, &"fire")
	queue_redraw()


func _strength() -> float:
	var on := minf(_time / 0.12, 1.0)
	return on * (1.0 if _left > 0.0 else clampf(1.0 + _left / FADE, 0.0, 1.0))


func _draw() -> void:
	var strength := _strength()
	if strength <= 0.0:
		return
	if front:
		_front_flames(strength)
	else:
		_back_flames(strength)
		_smoke(strength)


## Atrás: chamas altas espalhadas pela largura do corpo, saindo por cima e
## pelos lados da silhueta (o corpo fica na frente, em silhueta contra o fogo).
func _back_flames(strength: float) -> void:
	var count := clampi(int(body.size.x / 7.0) + 1, 2, 6)
	for index: int in count:
		var u := (index + 0.5) / count
		var x := lerpf(body.position.x - 3.0, body.end.x + 3.0, u)
		var flicker := 0.5 + 0.5 * sin(_time * (8.0 + 4.0 * _noise(index)) + index * 2.1)
		var high := absf(u - 0.5) < 0.3
		var sheet := MID if high and strength * (0.6 + 0.4 * flicker) > 0.55 else SMALL
		if _smooth:
			sheet = MID if high else SMALL
		# A chama nasce na altura do quadril (alto) ou mais baixa nas bordas.
		var base_y := body.position.y + body.size.y * (0.55 if high else 0.8)
		base_y -= roundf(flicker * 3.0)
		_flame(sheet, Vector2(x, base_y), index, Color.WHITE if strength > 0.5 else PyreFx.BACK_TINT)


## Na frente: 2 ou 3 labaredas pequenas nas bordas e nos pés, para o fogo
## estar "no" corpo sem tampar o inimigo.
func _front_flames(strength: float) -> void:
	var spots: Array[Vector2] = [
		Vector2(body.position.x + 2.0, body.end.y - body.size.y * 0.35),
		Vector2(body.end.x - 2.0, body.end.y - body.size.y * 0.6),
		Vector2(body.get_center().x + 3.0, body.end.y + 1.0),
	]
	for index: int in spots.size():
		# Cada uma apaga e reacende no seu ritmo (lambida).
		var on := sin(_time * (3.0 + _noise(index + 10) * 2.0) + index * 2.0)
		if on < -0.35 or strength < 0.35:
			continue
		_flame(SMALL, spots[index], index + 20, Color.WHITE)


func _flame(tier: int, base: Vector2, index: int, tint: Color) -> void:
	var frame := int(_time * FPS + _noise(index) * FRAMES) % FRAMES
	var flip := _noise(index + 5) > 0.5
	if _smooth:
		# Liso: a chama cresce e baixa com o tremor, sem pular de folha.
		var flicker := 0.5 + 0.5 * sin(_time * (8.0 + 4.0 * _noise(index)) + index * 2.1)
		var height := FlameSheets.cell(tier).y * (0.7 + 0.3 * flicker) * clampf(_strength() * 1.4, 0.3, 1.0)
		FlameSheets.draw(self, tier, base, frame, flip, tint, true, false, height)
		return
	FlameSheets.draw(self, tier, base, frame, flip, tint)


## Fumaça escura saindo de cima do corpo e subindo torta.
func _smoke(strength: float) -> void:
	for index: int in 5:
		var period := 0.9 + 0.3 * _noise(index + 30)
		var life := fmod(_time + _noise(index + 31) * period, period) / period
		var x := lerpf(body.position.x, body.end.x, _noise(index + 32)) + sin(life * 4.0 + index) * 3.0 + life * 5.0
		var y := body.position.y - 8.0 - 30.0 * life
		var size := 2.0 + floorf(3.0 * life)
		var alpha := 0.5 * (1.0 - life) * strength
		if _smooth:
			FlameSheets.dot(self, Vector2(x, y), size * 1.6, Color(SMOKE, alpha))
			continue
		draw_rect(Rect2(Vector2(x, y).round(), Vector2(size, size)), Color(SMOKE, alpha))


func _noise(index: int) -> float:
	return float(hash(_seed + index * 7919) % 1000) / 1000.0
