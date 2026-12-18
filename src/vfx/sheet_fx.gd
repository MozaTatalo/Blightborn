class_name SheetFx
extends SkillFx
## Efeito feito no PixelLab VFX e tocado quadro a quadro.
##
## As folhas ficam em assets/vfx/px/<id>.png (uma tira) + <id>.json, gerados
## por tools/art/import_vfx.py. O ponto [code]anchor[/code] da folha fica em
## cima de [member origin] (relativo aos pés de quem soltou, olhando para a
## direita); o lado esquerdo é espelhado como em todo [SkillFx].
## Padrão de estética: docs/04_Sistemas/Padrao de Efeitos.md.

const FOLDER := "res://assets/vfx/px/"

static var _cache: Dictionary = {}

## Qual folha tocar (nome do arquivo sem extensão).
var sheet_id: StringName = &""
## Onde o ponto de ancoragem da folha fica, relativo ao nó.
var origin: Vector2 = Vector2.ZERO
## Segundos invisível antes de começar (ex.: estouro no fim de um risco).
var delay: float = 0.0
## Multiplica a velocidade da animação (2 = toca no dobro do ritmo).
var speed: float = 1.0
## Gira a folha (radianos), para projéteis e jorros que seguem uma direção.
var angle: float = 0.0
## Começa deste quadro (pula o começo da folha).
var first_frame: int = 0
## Repete enquanto o nó viver (o dono apaga quando quiser).
var loop: bool = false
## Com [member loop]: segundos até sumir sozinho (0 = só quando o dono apagar).
var life: float = 0.0
## Espelha na vertical (troca a inclinação de um risco, por exemplo).
var flip_v: bool = false

var _info: Dictionary = {}
var _texture: Texture2D
var _length: float = 0.0


## A folha [param id] existe no jogo?
static func has_sheet(id: StringName) -> bool:
	return ResourceLoader.exists(FOLDER + id + ".png")


func _init() -> void:
	light_energy = 0.0
	source = &"pixellab"


func _process(delta: float) -> void:
	super(delta)
	if _light and _time < delay:
		_light.energy = 0.0


func _ready() -> void:
	var entry: Array = _load(sheet_id)
	if entry.is_empty():
		queue_free()
		return
	_texture = entry[0]
	_info = entry[1]
	var durations: Array = _info.durations
	for index: int in range(first_frame, durations.size()):
		_length += durations[index] / 1000.0
	_length /= maxf(speed, 0.01)
	duration = (delay + life if life > 0.0 else 1e9) if loop else delay + _length
	super()
	opaque()


func _paint(_t: float) -> void:
	if _texture == null or _time < delay:
		return
	var frame := _frame_at(_time - delay)
	var size := Vector2(_info.frame[0], _info.frame[1])
	var anchor := Vector2(_info.anchor[0], _info.anchor[1])
	draw_set_transform(origin * Vector2(side, 1.0), angle, Vector2(side, -1.0 if flip_v else 1.0))
	draw_texture_rect_region(_texture, Rect2(-anchor, size), Rect2(frame * size.x, 0.0, size.x, size.y))


func _frame_at(elapsed: float) -> int:
	var durations: Array = _info.durations
	var at := elapsed * speed * 1000.0
	for index: int in first_frame:
		at += durations[index]
	if loop:
		var total := 0.0
		for ms: float in durations:
			total += ms
		at = fmod(at, total)
	for index: int in durations.size():
		at -= durations[index]
		if at < 0.0:
			return index
	return durations.size() - 1


static func _load(id: StringName) -> Array:
	if _cache.has(id):
		return _cache[id]
	var entry: Array = []
	if has_sheet(id) and ResourceLoader.exists(FOLDER + id + ".json"):
		var json := load(FOLDER + id + ".json") as JSON
		if json != null and json.data is Dictionary:
			entry = [load(FOLDER + id + ".png"), json.data]
	_cache[id] = entry
	return entry
