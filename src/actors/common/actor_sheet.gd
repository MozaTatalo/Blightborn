class_name ActorSheet
extends RefCounted
## Folha de sprites de um ator: colunas = quadros de todas as animações em
## sequência, com o personagem olhando para a DIREITA. O lado esquerdo é
## espelhado pelo jogo ([SheetVisual]). O JSON ao lado do PNG diz o tamanho
## do quadro, o pivô (pixel dos pés) e onde cada animação começa.
##
## Só a primeira linha da folha é usada. Folhas antigas, de 8 direções, têm
## "olhando para a direita" justamente na primeira linha e continuam valendo.

var texture: Texture2D
var frame_size: Vector2 = Vector2(64, 64)
var pivot: Vector2 = Vector2(32, 46)
## Ampliação do desenho na tela ("scale" no JSON). Sprites pequenos, como os
## de 64 px do PixelLab, usam 2 para ficar do tamanho do resto do jogo.
var scale: float = 1.0
## Quadros por linha da textura ("wrap" no JSON); 0 = tudo numa linha só.
var wrap: int = 0

var _animations: Dictionary = {}
## Pontos nomeados por quadro (ponta da arma, lanterna...): nome ->
## [linha][coluna] -> [x, y] em pixels do quadro. Só a linha 0 é lida.
var _markers: Dictionary = {}
## Área de acerto por animação de golpe: nome -> [x, y, largura, altura] em
## pixels do quadro, relativo aos pés (tools/art/strike_boxes.py).
var _strikes: Dictionary = {}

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
	scale = float(data.get("scale", 1.0))
	wrap = int(data.get("wrap", 0))
	_animations = data.get("animations", {})
	_markers = data.get("markers", {})
	_strikes = data.get("strikes", {})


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


## Habilidade cujos quadros seguem as fases da batida ("beat" no JSON), como
## os golpes comuns: cada fase estica ou encolhe os quadros dela. Sem isto a
## animação roda no fps da folha, e uma batida curta mostra só o começo.
func follows_beat(animation: StringName) -> bool:
	return bool(_info(animation).get("beat", false))


## Quadros em que um pé toca o chão ("steps" no JSON): é neles que sai o
## som do passo. Vazio = a animação não marca os passos.
func steps(animation: StringName) -> Array:
	return _info(animation).get("steps", [])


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
func region(animation: StringName, frame: int) -> Rect2:
	var column := _column(animation, frame)
	var cell := Vector2(column % wrap, column / wrap) if wrap > 0 else Vector2(column, 0)
	return Rect2(cell * frame_size, frame_size)


func has_marker(marker_name: StringName) -> bool:
	return _markers.has(String(marker_name))


## Posição de um marcador num quadro, relativa aos pés do ator (olhando
## para a direita), já na escala da tela.
func marker(marker_name: StringName, animation: StringName, frame: int) -> Vector2:
	var grid: Array = _markers.get(String(marker_name), [])
	if grid.is_empty():
		return Vector2.ZERO
	var point: Array = grid[0][_column(animation, frame)]
	return (Vector2(float(point[0]), float(point[1])) - pivot) * scale


## Área que o golpe [param animation] alcança, medida no desenho da fase
## ativa: relativa aos pés, olhando para a direita, já na escala da tela.
## Sem medida, devolve um retângulo vazio.
func strike_box(animation: StringName) -> Rect2:
	var box: Array = _strikes.get(String(animation), [])
	if box.size() < 4:
		return Rect2()
	return Rect2(float(box[0]) * scale, float(box[1]) * scale, float(box[2]) * scale, float(box[3]) * scale)


## Falso quando o corpo esconde o ponto de luz naquele quadro (a lanterna do
## lado de lá). Marcadores sem essa informação contam como visíveis.
func marker_lit(marker_name: StringName, animation: StringName, frame: int) -> bool:
	var grid: Array = _markers.get(String(marker_name), [])
	if grid.is_empty():
		return false
	var point: Array = grid[0][_column(animation, frame)]
	return point.size() < 3 or int(point[2]) != 0


func _column(animation: StringName, frame: int) -> int:
	return int(_info(animation).get("start", 0)) + clampi(frame, 0, frame_count(animation) - 1)


func _info(animation: StringName) -> Dictionary:
	return _animations.get(String(animation), {})
