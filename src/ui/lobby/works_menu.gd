class_name WorksMenu
extends ListMenu
## O canteiro do Refúgio: as obras da região e quanto falta para cada uma.
##
## Escolher uma obra doa cinzas guardadas (um punhado por vez). Quem decide
## quanto entra, quando ela fica de pé e quando cai é o servidor
## ([ServerWorks]); aqui só se mostra.

## Cinzas doadas a cada confirmação.
const HANDFUL := 10


func _ready() -> void:
	super()
	WorldState.works_changed.connect(_on_changed)
	Profile.changed.connect(_on_changed)


func _build() -> void:
	title = "OBRAS DA REGIÃO"
	subtitle = "de pé com 100%%, caem abaixo de 75%%   ·   cinzas guardadas: %d   ·   você já doou %d" % [
		Profile.ashes, Profile.state.works_given]
	for entry: Variant in WorldState.works:
		var work := WorkCatalog.find(StringName(str(entry.get("id", ""))))
		if work == null:
			continue
		var percent := int(entry.get("percent", 0))
		var state := int(entry.get("state", 0))
		var status := "em obras · %d%%" % percent
		var right := "doar %d" % HANDFUL
		var blocked := Profile.ashes <= 0 or not Net.is_online()
		match state:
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
		add_row(String(work.id), "%s   ·   %s" % [work.title, status],
			"%s   ·   meta de %d cinzas" % [work.effect, work.goal], right, blocked)
	if rows.is_empty():
		add_header("sem notícia das obras (o servidor não respondeu)")


func _choose(row: Dictionary) -> void:
	Net.request({"do": "work_give", "id": row["id"], "amount": HANDFUL})
	Sfx.play(&"ui_buy", -4.0)


func _on_changed() -> void:
	if visible:
		refresh()
