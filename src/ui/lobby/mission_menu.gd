class_name MissionMenu
extends ListMenu
## O mural do Refúgio: a jornada do capítulo. As raids já não começam aqui
## (decisão do Italo, 2026-12-05): cada uma tem uma fogueira no mapa, e o
## mural diz onde fica, o que se enfrenta e o que já foi cumprido. Embaixo,
## o espólio da região limpa. O Sinal de Socorro saiu do jogo (2026-12-06).

## Caixa de diálogo do Refúgio (a Abigail conta o boato da raid).
var dialogue: DialogueBox


func _ready() -> void:
	super()
	Profile.changed.connect(_on_board_changed)


func open() -> void:
	super()
	# Pede a conta de novo: o relógio do espólio só anda no servidor.
	Net.request({"do": "refresh"})


func _build() -> void:
	title = "MURAL"
	subtitle = "as raids se fazem nas fogueiras do mapa   ·   grupo de até %d" % ServerMission.GROUP_MAX
	add_header("RAIDS DO CAPÍTULO 1   ·   uma abre a outra")
	for mission: MissionData in MissionCatalog.raids():
		var times := Profile.state.mission_count(mission.id)
		var open := mission.unlocked(Profile.state)
		var where := WorldAtlas.title_of(mission.fire_room)
		add_row({"mission": String(mission.id)}, mission.title,
			"%s   ·   fogueira: %s   ·   %s%s" % [mission.objective, where, mission.goal_text(),
				"   ·   cumprida %dx" % times if times > 0 else ""],
			"" if open else "trancada", not open)
	_add_spoil_row()


## A linha do espólio da região limpa: apoiar, esperar ou recolher.
func _add_spoil_row() -> void:
	var spoil := WorldState.spoil
	add_header("ESPÓLIO DA REGIÃO LIMPA   ·   %s" % MissionCatalog.REGION_TITLE)
	var pack := "%d cinzas e %d ataduras a cada %d h de região limpa" % [
		ServerRegion.SPOIL_ASHES, ServerRegion.SPOIL_BANDAGES, int(ServerRegion.SPOIL_HOURS)]
	if not bool(spoil.get("eligible", false)):
		add_row({"spoil": "none"}, "Ainda não é sua", "cumpra cada missão da região ao menos uma vez   ·   " + pack, "", true)
	elif not bool(spoil.get("supporting", false)):
		add_row({"spoil": "support"}, "Apoiar esta região", "você só apoia uma região por vez   ·   " + pack, "apoiar")
	elif int(spoil.get("minutes", 1)) <= 0:
		add_row({"spoil": "collect"}, "Espólio pronto", "o próximo só começa a contar depois de recolher   ·   " + pack, "recolher")
	else:
		var minutes := int(spoil.get("minutes", 0))
		var clean := bool(spoil.get("clean", false))
		@warning_ignore("integer_division")
		add_row({"spoil": "wait"}, "Espólio em %d h %02d de região limpa" % [minutes / 60, minutes % 60],
			("a região está limpa: o relógio anda" if clean else "a praga está acima de 30: o relógio está parado") + "   ·   " + pack,
			"", true)


func _choose(row: Dictionary) -> void:
	var id: Dictionary = row["id"]
	if id.has("spoil"):
		Net.request({"do": "region_support", "id": String(MissionCatalog.REGION)} if id["spoil"] == "support"
			else {"do": "spoil_collect"})
		Sfx.play(&"ui_confirm", -6.0)
		return
	# Uma raid: a Abigail conta o que se diz dela no Refúgio.
	var mission := MissionCatalog.find(StringName(str(id.get("mission", ""))))
	if mission == null or dialogue == null or mission.briefing.is_empty():
		return
	close()
	var lines: Array[Dictionary] = []
	for text: String in mission.briefing:
		lines.append(DialogueBox.line(&"collector", text))
	dialogue.play(lines)


func _on_board_changed() -> void:
	if visible:
		refresh()
