class_name MissionMenu
extends ListMenu
## O mural do Refúgio: o que a região faz junta (decisão do Italo,
## 2026-12-09). Em cima, apoiar a região para receber o espólio dela limpa;
## embaixo, as obras (a fogueira do Acampamento, a Barricada, a Torre do
## Sino), que antes ficavam no caixote do canteiro. As raids saíram daqui:
## o mapa (M) já mostra onde fica cada fogueira e o que foi cumprido.

## Cinzas doadas a uma obra a cada confirmação.
const HANDFUL := 10


func _ready() -> void:
	super()
	Profile.changed.connect(_on_board_changed)
	WorldState.works_changed.connect(_on_board_changed)


func open() -> void:
	super()
	# Pede a conta de novo: o relógio do espólio só anda no servidor.
	Net.request({"do": "refresh"})


func _build() -> void:
	title = "MURAL"
	subtitle = "o que a região faz junta   ·   cinzas guardadas: %d   ·   você já doou %d" % [
		Profile.ashes, Profile.state.works_given]
	_add_spoil_row()
	_add_work_rows()


## As obras da região: o que todos erguem juntos, com cinzas guardadas (um
## punhado por vez). Quem decide quanto entra, quando ficam de pé e quando
## caem é o servidor ([ServerWorks]); aqui só se mostra.
func _add_work_rows() -> void:
	add_header("OBRAS DA REGIÃO   ·   de pé com 100%, caem abaixo de 75%")
	var shown := 0
	for entry: Variant in WorldState.works:
		var work := WorkCatalog.find(StringName(str(entry.get("id", ""))))
		if work == null:
			continue
		shown += 1
		var percent := int(entry.get("percent", 0))
		var status := "em obras · %d%%" % percent
		var right := "doar %d" % HANDFUL
		var blocked := Profile.ashes <= 0 or not Net.is_online()
		match int(entry.get("state", 0)):
			ServerWorks.State.ACTIVE:
				status = "DE PÉ · %d%%" % percent
				if percent >= 100:
					right = "inteira"
					blocked = true
				else:
					right = "manter %d" % HANDFUL
			ServerWorks.State.DESTROYED:
				var minutes := int(entry.get("minutes", 0))
				@warning_ignore("integer_division")
				status = "DESTRUÍDA · reergue em %d h %02d" % [minutes / 60, minutes % 60]
				right = ""
				blocked = true
		add_row({"work": String(work.id)}, "%s   ·   %s" % [work.title, status],
			"%s   ·   meta de %d cinzas" % [work.effect, work.goal], right, blocked)
	if shown == 0:
		add_row({"none": true}, "Sem notícia das obras", "o servidor não respondeu", "", true)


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
	if id.has("work"):
		Net.request({"do": "work_give", "id": id["work"], "amount": HANDFUL})
		Sfx.play(&"ui_buy", -4.0)


func _on_board_changed() -> void:
	if visible:
		refresh()
