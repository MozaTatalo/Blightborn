extends ListMenu
## Troca com a Coletora: cinzas por provisões para a próxima incursão.


func _build() -> void:
	title = "A COLETORA"
	subtitle = "\"cinza por coisa. coisa por cinza.\"   ·   cinzas guardadas: %d" % Profile.ashes
	for supply: SupplyData in SupplyCatalog.all():
		var count := Profile.supply_count(supply.id)
		var full := count >= supply.max_count
		add_row(supply.id, "%s  %d/%d" % [supply.title, count, supply.max_count], supply.description,
			"alforje cheio" if full else "%d cinzas" % supply.cost,
			full or not Profile.can_afford(supply.cost))


func _choose(row: Dictionary) -> void:
	if Profile.buy_supply(SupplyCatalog.find(row["id"])):
		Sfx.play(&"step", -2.0)
		refresh()
