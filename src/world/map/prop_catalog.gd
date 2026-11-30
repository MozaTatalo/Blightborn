class_name PropCatalog
extends RefCounted
## Catálogo das peças de cenário geradas por tools/art (paredes, props,
## detalhes de chão e terrenos). Lê os JSON que acompanham cada atlas e
## entrega sprites prontos, com a âncora no ponto de chão da peça.

const TILESETS := "res://assets/tilesets/"

static var _shared: PropCatalog

var props_texture: Texture2D
var decals_texture: Texture2D
var _props: Dictionary = {}
var _decals: Dictionary = {}
var _terrains: Dictionary = {}
var _terrain_textures: Dictionary[StringName, Texture2D] = {}


## Instância única: os atlas são carregados uma vez só.
static func shared() -> PropCatalog:
	if _shared == null:
		_shared = PropCatalog.new()
	return _shared


func _init() -> void:
	props_texture = load(TILESETS + "props.png") as Texture2D
	decals_texture = load(TILESETS + "decals.png") as Texture2D
	_props = _read_json("props.json").get("props", {})
	_decals = _read_json("decals.json").get("decals", {})
	_terrains = _read_json("ground.json").get("terrains", {})


func has_prop(prop_name: StringName) -> bool:
	return _props.has(String(prop_name))


## Recorte da peça no atlas.
func prop_region(prop_name: StringName) -> Rect2:
	return _to_rect(_prop(prop_name).get("region", [0, 0, 1, 1]))


## Pixel do recorte que fica sobre o ponto de chão da peça.
func prop_anchor(prop_name: StringName) -> Vector2:
	return _to_vector(_prop(prop_name).get("anchor", [0, 0]))


## Altura da peça em pixels (decide quem pode esconder o herói).
func prop_height(prop_name: StringName) -> float:
	return float(_prop(prop_name).get("height", 0))


## "wall", "prop", "small" ou "flat" (flat é desenhado junto do chão).
func prop_kind(prop_name: StringName) -> StringName:
	return StringName(str(_prop(prop_name).get("kind", "prop")))


## Pegada de colisão (u, v) em unidades de chão; zero se não colide.
func prop_footprint(prop_name: StringName) -> Vector2:
	var footprint: Variant = _prop(prop_name).get("footprint")
	return _to_vector(footprint) if footprint is Array else Vector2.ZERO


## Dados da luz da peça ({} se não emite luz): color, radius, energy, height.
func prop_light(prop_name: StringName) -> Dictionary:
	var light: Variant = _prop(prop_name).get("light")
	return light if light is Dictionary else {}


## Sprite da peça com a âncora na origem do nó (pronto para o Y-sort).
func make_sprite(prop_name: StringName) -> Sprite2D:
	var sprite := Sprite2D.new()
	sprite.texture = props_texture
	sprite.region_enabled = true
	sprite.region_rect = prop_region(prop_name)
	sprite.centered = false
	sprite.offset = -prop_anchor(prop_name)
	return sprite


## Pegada da peça como polígono em tela, relativo ao ponto de chão.
func footprint_polygon(prop_name: StringName) -> PackedVector2Array:
	return rect_polygon(Vector2.ZERO, prop_footprint(prop_name))


## Retângulo do chão (centro e tamanho em unidades) -> paralelogramo em tela.
static func rect_polygon(center: Vector2, size: Vector2) -> PackedVector2Array:
	var half := size * 0.5
	return PackedVector2Array([
		IsoMath.cart_to_iso(center + Vector2(-half.x, -half.y)),
		IsoMath.cart_to_iso(center + Vector2(half.x, -half.y)),
		IsoMath.cart_to_iso(center + Vector2(half.x, half.y)),
		IsoMath.cart_to_iso(center + Vector2(-half.x, half.y)),
	])


func decal_region(decal_name: StringName) -> Rect2:
	return _to_rect((_decals.get(String(decal_name), {}) as Dictionary).get("region", [0, 0, 1, 1]))


func decal_anchor(decal_name: StringName) -> Vector2:
	return _to_vector((_decals.get(String(decal_name), {}) as Dictionary).get("anchor", [0, 0]))


func has_decal(decal_name: StringName) -> bool:
	return _decals.has(String(decal_name))


func terrain_texture(terrain_name: StringName) -> Texture2D:
	if not _terrain_textures.has(terrain_name):
		var info: Dictionary = _terrains.get(String(terrain_name), {})
		_terrain_textures[terrain_name] = load(TILESETS + str(info.get("texture", ""))) as Texture2D
	return _terrain_textures[terrain_name]


## De quantos em quantos tiles a textura do terreno se repete.
func terrain_period(terrain_name: StringName) -> int:
	return int((_terrains.get(String(terrain_name), {}) as Dictionary).get("period", 1))


func _prop(prop_name: StringName) -> Dictionary:
	return _props.get(String(prop_name), {})


func _read_json(file_name: String) -> Dictionary:
	var json := load(TILESETS + file_name) as JSON
	if json == null or not (json.data is Dictionary):
		push_error("PropCatalog: não consegui ler %s" % file_name)
		return {}
	return json.data


static func _to_rect(values: Array) -> Rect2:
	return Rect2(float(values[0]), float(values[1]), float(values[2]), float(values[3]))


static func _to_vector(values: Array) -> Vector2:
	return Vector2(float(values[0]), float(values[1]))
