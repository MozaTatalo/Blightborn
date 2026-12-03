class_name PortraitCatalog
extends RefCounted
## Retratos dos personagens (heróis, NPCs e criaturas).
##
## Cada retrato é um PNG quadrado em [code]res://assets/portraits/<nome>.png[/code],
## onde [code]<nome>[/code] é o nome do personagem ([constant FILES]; quem não
## está lá usa o próprio id, o mesmo de [SpeakerCatalog]). A figura de corpo
## inteiro, usada no inventário, é [code]<nome>_corpo.png[/code].
## Trocar o arquivo troca o retrato em todo lugar: HUD e caixa de diálogo.
## Imagens maiores que [constant DETAIL] são reduzidas ao carregar, então um
## retrato gerado em alta resolução entra direto, sem preparo.

const DIRECTORY := "res://assets/portraits/"
## id do personagem -> nome do arquivo (o nome dele, como o Italo salva a arte).
const FILES := {&"wanderer": "aurelio", &"collector": "abigail"}
## Lado (px) com que a caixa de diálogo mostra o retrato; a HUD mostra na
## metade.
const SIZE := 64
## Lado máximo (px) guardado: a tela é mais fina que a pixel art do cenário,
## então um retrato pintado aproveita o triplo de [constant SIZE] (1:1 em 1080p).
const DETAIL := 192

static var _cache: Dictionary[StringName, Texture2D] = {}


## Retrato de [param id], ou null se o arquivo não existir.
static func texture(id: StringName) -> Texture2D:
	if not _cache.has(id):
		_cache[id] = _load(id)
	return _cache[id]


## Nome de arquivo do personagem [param id] (sem pasta nem extensão).
static func file_name(id: StringName) -> String:
	return FILES.get(id, String(id))


## Figura de corpo inteiro de [param id], já aparada, ou null se o arquivo não existir.
static func body(id: StringName) -> Texture2D:
	var key := StringName("%s/corpo" % id)
	if not _cache.has(key):
		var path := "%s%s_corpo.png" % [DIRECTORY, file_name(id)]
		_cache[key] = _trimmed(load(path) as Texture2D) if ResourceLoader.exists(path) else null
	return _cache[key]


## A textura sem a sobra transparente em volta: o recorte pode vir com folga
## na tela do desenho, e quem mostra quer a figura rente às bordas.
static func _trimmed(source: Texture2D) -> Texture2D:
	if source == null:
		return null
	var image := source.get_image()
	if image == null:
		return source
	if image.is_compressed():
		image.decompress()
	var used := image.get_used_rect()
	if used.size.x <= 0 or used.size == image.get_size():
		return source
	var atlas := AtlasTexture.new()
	atlas.atlas = source
	atlas.region = used
	return atlas


static func _load(id: StringName) -> Texture2D:
	var path := "%s%s.png" % [DIRECTORY, file_name(id)]
	if not ResourceLoader.exists(path):
		return null
	var source := load(path) as Texture2D
	if source == null or (source.get_width() <= DETAIL and source.get_height() <= DETAIL):
		return source
	var image := source.get_image()
	if image.is_compressed():
		image.decompress()
	image.resize(DETAIL, DETAIL, Image.INTERPOLATE_LANCZOS)
	return ImageTexture.create_from_image(image)
