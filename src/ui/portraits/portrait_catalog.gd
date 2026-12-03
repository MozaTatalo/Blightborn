class_name PortraitCatalog
extends RefCounted
## Retratos dos personagens (heróis, NPCs e criaturas).
##
## Cada retrato é um PNG quadrado em [code]res://assets/portraits/<id>.png[/code],
## onde [code]<id>[/code] é o id do personagem (o mesmo de [SpeakerCatalog]).
## Trocar o arquivo troca o retrato em todo lugar: HUD e caixa de diálogo.
## Imagens maiores que [constant DETAIL] são reduzidas ao carregar, então um
## retrato gerado em alta resolução entra direto, sem preparo.

const DIRECTORY := "res://assets/portraits/"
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


static func _load(id: StringName) -> Texture2D:
	var path := "%s%s.png" % [DIRECTORY, id]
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
