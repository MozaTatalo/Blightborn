extends SceneTree
## Confere as regras das obras da região sem rede: ativa com 100%, segue de
## pé enquanto está em 75% ou mais, cai abaixo disso e espera 2 h.
##
## Uso: godot --headless -s tools/tests/region_works.gd

var _failed: int = 0


func _initialize() -> void:
	var works := ServerWorks.new()
	var fire := WorkCatalog.FORWARD_FIRE
	var goal := WorkCatalog.find(fire).goal
	_check(works.give(fire, goal - 10) == goal - 10 and not works.is_active(fire), "abaixo de 100% não ativa")
	_check(works.give(fire, 500) == 10 and works.is_active(fire), "100% ativa, e o que sobra não é aceito")
	# Desgaste: 10% por hora com a praga Tomada. Duas horas = 80%, ainda de pé.
	works.advance(7200.0, 2)
	_check(works.is_active(fire) and works.summary()[0]["percent"] == 80, "desgasta e segue de pé em 80%")
	_check(works.give(fire, 15) == 15, "obra de pé aceita cinzas para se manter")
	# Mais uma hora e meia sem ajuda passa de 75% para baixo: cai.
	works.advance(3600.0 * 1.6, 2)
	_check(not works.is_active(fire) and works.summary()[0]["state"] == ServerWorks.State.DESTROYED, "abaixo de 75% é destruída")
	_check(works.give(fire, 50) == 0, "destruída não aceita cinzas")
	_check(works.summary()[0]["minutes"] == 120, "espera 2 h para reerguer")
	# Guardar e carregar mantém o estado.
	var copy := ServerWorks.new()
	copy.load_dict(JSON.parse_string(JSON.stringify(works.to_dict())))
	_check(copy.summary()[0]["state"] == ServerWorks.State.DESTROYED, "o estado sobrevive ao disco")
	# Efeitos na região.
	var region := ServerRegion.new()
	_check(region.bandage_carry() == SupplyCatalog.BANDAGE_CARRY, "sem fogueira, ataduras de sempre")
	region.works.give(fire, goal)
	_check(region.bandage_carry() == SupplyCatalog.BANDAGE_CARRY, "a fogueira não muda mais a carga de ataduras")
	# Fogueira com gente em volta não se desgasta; sem ninguém, cai.
	region.works.held.append(fire)
	region.works.advance(3600.0 * 20.0, 2)
	_check(region.works.is_active(fire), "fogueira em uso não apaga")
	region.works.held.clear()
	region.works.advance(3600.0 * 20.0, 2)
	_check(not region.works.is_active(fire), "fogueira sem ninguém apaga com o tempo")
	region.works.give(WorkCatalog.BELL_TOWER, 9999)
	_check(region.event_prize(ServerRegion.Event.NIGHT) == 38, "torre do sino aumenta o prêmio")
	print("obras da região: %s" % ("OK" if _failed == 0 else "%d FALHAS" % _failed))
	quit(_failed)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failed += 1
		print("FALHOU: " + what)
