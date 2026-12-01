class_name ActorSheet
extends RefCounted
## Folha de sprites de um ator, gerada por tools/art: linhas = 8 direções
## (0 = leste, sentido horário, como [method IsoMath.direction_8]), colunas =
## quadros de todas as animações em sequência. O JSON ao lado do PNG diz o
## tamanho do quadro, o pivô (pixel dos pés) e onde cada animação começa.

var texture: Texture2D
var frame_size: Vector2 = Vector2(64, 64)
var pivot: Vector2 = Vector2(32, 46)

var _animations: Dictionary = {}
## Pontos nomeados por quadro (ponta da arma, lanterna...): nome ->
## [direção][coluna] -> [x, y] em pixels do quadro. Vêm de tools/art.
var _markers: Dictionary = {}

static var _cache: Dictionary[String, ActorSheet] = {}


## Carrega (uma vez só) a folha em [param base_path], sem extensão.
static func load_sheet(base_path: String) -> ActorSheet:
	if not _cache.has(base_path):
		_cache[base_path] = ActorSheet.new(base_path)
	return _cache[base_path]


func _init(base_path: String) -> void:
	texture = load(base_path + ".png") as Texture2D
	var json := load(base_path + ".json") as JSON
	if texture == null or json == null or not (json.data is Dictionary):
		push_error("ActorSheet: folha inválida em %s" % base_path)
		return
	var data: Dictionary = json.data
	var size: Array = data.get("frame", [64, 64])
	var pivot_data: Array = data.get("pivot", [32, 46])
	frame_size = Vector2(float(size[0]), float(size[1]))
	pivot = Vector2(float(pivot_data[0]), float(pivot_data[1]))
	_animations = data.get("animations", {})
	_markers = data.get("markers", {})


func has_animation(animation: StringName) -> bool:
	return _animations.has(String(animation))


func frame_count(animation: StringName) -> int:
	return int(_info(animation).get("count", 1))


func fps(animation: StringName) -> float:
	return float(_info(animation).get("fps", 8.0))


func loops(animation: StringName) -> bool:
	return bool(_info(animation).get("loop", false))


## Quadros por fase de um golpe: [antecipação, ativo, recuperação].
func phases(animation: StringName) -> Array:
	return _info(animation).get("phases", [])


## Quadro para [param time] segundos de animação, pelo fps dela. Animações
## sem laço param no último quadro.
func frame_at(animation: StringName, time: float) -> int:
	var count := frame_count(animation)
	var index := int(time * fps(animation))
	return index % count if loops(animation) else mini(index, count - 1)


## Quadro para um progresso de 0 a 1 (animações guiadas pela jogabilidade).
func frame_at_progress(animation: StringName, progress: float) -> int:
	var count := frame_count(animation)
	return clampi(int(progress * count), 0, count - 1)


## Recorte do quadro na textura.
func region(animation: StringName, frame: int, direction: int) -> Rect2:
	var column := int(_info(animation).get("start", 0)) + clampi(frame, 0, frame_count(animation) - 1)
	return Rect2(Vector2(column, posmod(direction, 8)) * frame_size, frame_size)


func has_marker(marker_name: StringName) -> bool:
	return _markers.has(String(marker_name))


## Posição de um marcador num quadro, relativa aos pés do ator.
func marker(marker_name: StringName, animation: StringName, frame: int, direction: int) -> Vector2:
	var grid: Array = _markers.get(String(marker_name), [])
	if grid.is_empty():
		return Vector2.ZERO
	var column := int(_info(animation).get("start", 0)) + clampi(frame, 0, frame_count(animation) - 1)
	var point: Array = grid[posmod(direction, 8)][column]
	return Vector2(float(point[0]), float(point[1])) - pivot


## Falso quando o corpo esconde o ponto de luz naquele quadro (a lanterna do
## lado de lá). Marcadores sem essa informação contam como visíveis.
func marker_lit(marker_name: StringName, animation: StringName, frame: int, direction: int) -> bool:
	var grid: Array = _markers.get(String(marker_name), [])
	if grid.is_empty():
		return false
	var column := int(_info(animation).get("start", 0)) + clampi(frame, 0, frame_count(animation) - 1)
	var point: Array = grid[posmod(direction, 8)][column]
	return point.size() < 3 or int(point[2]) != 0


func _info(animation: StringName) -> Dictionary:
	return _animations.get(String(animation), {})
