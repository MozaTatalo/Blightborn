class_name PropCatalog
extends RefCounted
## Catálogo das peças de cenário geradas por tools/art (paredes, props,
## detalhes de chão e as faixas do palco). Lê os JSON que acompanham cada
## atlas e entrega sprites prontos, com a âncora na linha do chão (a peça fica em pé
## sobre ela).

const TILESETS := "res://assets/tilesets/"
const STAGE := "res://assets/stage/"

static var _shared: PropCatalog

var props_texture: Texture2D
var decals_texture: Texture2D
var _props: Dictionary = {}
var _decals: Dictionary = {}
var _stage: Dictionary = {}
var _floor_textures: Dictionary[StringName, Texture2D] = {}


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
	_stage = _read_json("stage.json", STAGE)


func has_prop(prop_name: StringName) -> bool:
	return _props.has(String(prop_name))


## Recorte da peça no atlas.
func prop_region(prop_name: StringName) -> Rect2:
	return _to_rect(_prop(prop_name).get("region", [0, 0, 1, 1]))


## Pixel do recorte que fica sobre o ponto de chão da peça.
func prop_anchor(prop_name: StringName) -> Vector2:
	return _to_vector(_prop(prop_name).get("anchor", [0, 0]))


## Altura da peça em pixels.
func prop_height(prop_name: StringName) -> float:
	return float(_prop(prop_name).get("height", 0))


## "wall" (muro do fundo), "tower" (pontas do palco) ou "prop".
func prop_kind(prop_name: StringName) -> StringName:
	return StringName(str(_prop(prop_name).get("kind", "prop")))


## Dados da luz da peça ({} se não emite luz): color, radius, energy, height.
func prop_light(prop_name: StringName) -> Dictionary:
	var light: Variant = _prop(prop_name).get("light")
	return light if light is Dictionary else {}


## Sprite da peça com a âncora na origem do nó.
func make_sprite(prop_name: StringName) -> Sprite2D:
	var sprite := Sprite2D.new()
	sprite.texture = props_texture
	sprite.region_enabled = true
	sprite.region_rect = prop_region(prop_name)
	sprite.centered = false
	sprite.offset = -prop_anchor(prop_name)
	return sprite


func decal_region(decal_name: StringName) -> Rect2:
	return _to_rect((_decals.get(String(decal_name), {}) as Dictionary).get("region", [0, 0, 1, 1]))


func has_decal(decal_name: StringName) -> bool:
	return _decals.has(String(decal_name))


## Faixa de chão do palco (repete na horizontal a cada [method floor_period] px).
func floor_texture(floor_name: StringName) -> Texture2D:
	if not _floor_textures.has(floor_name):
		var files: Dictionary = _stage.get("floors", {})
		_floor_textures[floor_name] = load(STAGE + str(files.get(String(floor_name), ""))) as Texture2D
	return _floor_textures[floor_name]


## Recheio próprio dos maciços de chão de [param floor_name] (a terra de
## fora da muralha), ou null: aí o recheio é a alvenaria de sempre.
func floor_fill(floor_name: StringName) -> Texture2D:
	return _stage_texture(&"fills", floor_name)


## Faixa que passa da linha do chão para cima (capim seco), ou null.
func floor_lip(floor_name: StringName) -> Texture2D:
	return _stage_texture(&"lips", floor_name)


func _stage_texture(group: StringName, floor_name: StringName) -> Texture2D:
	var key := StringName("%s/%s" % [group, floor_name])
	if not _floor_textures.has(key):
		var files: Dictionary = _stage.get(String(group), {})
		var file := str(files.get(String(floor_name), ""))
		_floor_textures[key] = load(STAGE + file) as Texture2D if not file.is_empty() else null
	return _floor_textures[key]


func floor_period() -> float:
	return float(_stage.get("period", 256))


func _prop(prop_name: StringName) -> Dictionary:
	return _props.get(String(prop_name), {})


func _read_json(file_name: String, folder: String = TILESETS) -> Dictionary:
	var json := load(folder + file_name) as JSON
	if json == null or not (json.data is Dictionary):
		push_error("PropCatalog: não consegui ler %s" % file_name)
		return {}
	return json.data


static func _to_rect(values: Array) -> Rect2:
	return Rect2(float(values[0]), float(values[1]), float(values[2]), float(values[3]))


static func _to_vector(values: Array) -> Vector2:
	return Vector2(float(values[0]), float(values[1]))
