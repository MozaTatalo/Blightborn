class_name WeaponTrail
extends Node2D
## Rastro da arma (ou da garra): uma fita luminosa que segue a lâmina de verdade.
##
## Quem usa chama [method add_sample] a cada quadro do golpe com a base e a
## ponta da arma (em coordenadas deste nó). As amostras envelhecem e a fita
## some da cauda para a frente. Desenho aditivo e sem luz: brilha no escuro.

const LIFE := 0.16
## Em chamas (estilo liso): a fita vira fogo preso à lâmina e dura mais; no
## golpe pesado fica uma fenda acesa no ar (Z em chamas).
const FIRE_LIFE := 0.3
const FIRE_HEAVY_LIFE := 0.5
const FIRE_TEXTURE: Texture2D = preload("res://assets/vfx/smooth/smooth_ribbon.png")
## Altura da ponta da lâmina na textura (o resto, para cima, são as línguas).
const FIRE_TIP := 0.75

var color: Color = Color(1.0, 0.93, 0.75)
## Golpe pesado deixa a fita mais larga e mais demorada.
var heavy: bool = false

## Fogo do elemento ([member element]) no lugar da fita de luz. Ligue por
## [method set_fire].
var fire: bool = false
var element: StringName = &"fire"
var hot: bool = false

var _samples: Array[Dictionary] = []
var _plain: Material  # { "base": Vector2, "tip": Vector2, "life": float (1 -> 0) }


func _ready() -> void:
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	mat.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	material = mat
	_plain = mat


## Liga/desliga a fita de fogo (só troca o material quando muda).
func set_fire(on: bool, tone: StringName = &"fire", awake: bool = false) -> void:
	if on == fire and tone == element and awake == hot:
		return
	fire = on
	element = tone
	hot = awake
	var painted := ElementPalette.material(element, hot, &"smooth") if fire else null
	material = painted if painted != null else _plain
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS if painted != null else CanvasItem.TEXTURE_FILTER_PARENT_NODE


func _process(delta: float) -> void:
	if _samples.is_empty():
		return
	var life := LIFE * (1.6 if heavy else 1.0)
	if fire:
		life = FIRE_HEAVY_LIFE if heavy else FIRE_LIFE
	for sample: Dictionary in _samples:
		sample["life"] = float(sample["life"]) - delta / life
	_samples = _samples.filter(func(sample: Dictionary) -> bool: return float(sample["life"]) > 0.0)
	queue_redraw()


## Registra onde a arma está agora (posições globais).
func add_sample(base_at: Vector2, tip_at: Vector2) -> void:
	_samples.append({"base": base_at, "tip": tip_at, "life": 1.0})


## Corta a fita: o próximo golpe não emenda no anterior.
func clear() -> void:
	_samples.clear()
	queue_redraw()


func _draw() -> void:
	if fire and material != _plain:
		_draw_fire()
		return
	for index: int in range(1, _samples.size()):
		var older := _samples[index - 1]
		var newer := _samples[index]
		var a0 := to_local(older["base"] as Vector2)
		var a1 := to_local(older["tip"] as Vector2)
		var b0 := to_local(newer["base"] as Vector2)
		var b1 := to_local(newer["tip"] as Vector2)
		if a1.distance_squared_to(b1) < 0.25:
			continue
		var fade_a := float(older["life"])
		var fade_b := float(newer["life"])
		# A fita ocupa quase toda a lâmina, mais forte na ponta, e afina na cauda.
		var a_in := a1.lerp(a0, 0.8 * fade_a)
		var b_in := b1.lerp(b0, 0.8 * fade_b)
		_quad(a_in, a1, b1, b_in, 0.0, 0.7 * fade_a, 0.7 * fade_b, 0.0)
		# Fio claro na ponta: o brilho do aço.
		var a_edge := a1.lerp(a0, 0.14 * fade_a)
		var b_edge := b1.lerp(b0, 0.14 * fade_b)
		_quad(a_edge, a1, b1, b_edge, 0.5 * fade_a, fade_a, fade_b, 0.5 * fade_b, Color.WHITE)


## A fita de fogo: cada par de amostras vira um quadrilátero texturizado da
## base (perto da ponta) até além da ponta (as línguas). A cor do vértice
## esfria a cauda (cinza menor = tom mais escuro da rampa).
func _draw_fire() -> void:
	for index: int in range(1, _samples.size()):
		var older := _samples[index - 1]
		var newer := _samples[index]
		var a_tip := to_local(older["tip"] as Vector2)
		var b_tip := to_local(newer["tip"] as Vector2)
		if a_tip.distance_squared_to(b_tip) < 0.25:
			continue
		var a_base := a_tip.lerp(to_local(older["base"] as Vector2), 0.85)
		var b_base := b_tip.lerp(to_local(newer["base"] as Vector2), 0.85)
		var a_top := a_base.lerp(a_tip, 1.0 / FIRE_TIP)
		var b_top := b_base.lerp(b_tip, 1.0 / FIRE_TIP)
		var fade_a := float(older["life"])
		var fade_b := float(newer["life"])
		var cool_a := Color(fade_a, fade_a, fade_a, fade_a)
		var cool_b := Color(fade_b, fade_b, fade_b, fade_b)
		draw_primitive(PackedVector2Array([a_base, a_top, b_top, b_base]),
			PackedColorArray([cool_a, cool_a, cool_b, cool_b]),
			PackedVector2Array([Vector2(1.0 - fade_a, 1.0), Vector2(1.0 - fade_a, 0.0),
				Vector2(1.0 - fade_b, 0.0), Vector2(1.0 - fade_b, 1.0)]), FIRE_TEXTURE)


func _quad(p0: Vector2, p1: Vector2, p2: Vector2, p3: Vector2, a0: float, a1: float, a2: float, a3: float,
		tint: Color = color) -> void:
	var points := PackedVector2Array([p0, p1, p2, p3])
	if Geometry2D.triangulate_polygon(points).is_empty():
		return  # quadrilátero degenerado (arma quase parada)
	var mixed := color.lerp(tint, 0.6)
	draw_polygon(points, PackedColorArray([Color(mixed, a0), Color(mixed, a1), Color(mixed, a2), Color(mixed, a3)]))
