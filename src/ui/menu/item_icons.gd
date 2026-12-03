class_name ItemIcons
extends RefCounted
## Ícones de item dos menus (loja, inventário).
##
## São opcionais: [code]res://assets/ui/items/<id>.png[/code] (PNG quadrado,
## fundo transparente). O id é o da provisão ou da peça de equipamento, e
## [code]ash[/code] para as cinzas. Sem o arquivo, o engaste fica vazio.

const DIR := "res://assets/ui/items/"

static var _icons: Dictionary = {}


static func icon(id: StringName) -> Texture2D:
	if not _icons.has(id):
		var path := "%s%s.png" % [DIR, id]
		_icons[id] = load(path) if ResourceLoader.exists(path) else null
	return _icons[id]
