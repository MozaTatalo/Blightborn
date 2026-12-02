extends SceneTree
## Confere as regras dos eventos de região sem rede: qual evento cabe a
## cada praga, vitória pela meta, derrota pelo prazo e a folga entre eventos.
##
## Uso: godot --headless -s tools/tests/region_events.gd

var _failed: int = 0
var _ended: Array = []


func _initialize() -> void:
	var region := ServerRegion.new()
	region.event_ended.connect(func(kind: int, won: bool, helpers: Dictionary) -> void: _ended.append([kind, won, helpers]))
	region.plague = 10.0
	_check(region.fitting_event() == ServerRegion.Event.SURGE, "praga baixa chama o Surto")
	region.plague = 80.0
	_check(region.fitting_event() == ServerRegion.Event.NIGHT, "praga alta chama a Noite")

	# Vitória: bater a meta baixa a praga e guarda quem ajudou.
	region.start_event(ServerRegion.Event.NIGHT)
	_check(is_equal_approx(region.respawn_factor(), 0.5 * 0.35), "evento acelera a volta dos moradores")
	for kill: int in region.event_goal():
		region.enemy_fell(false, "ana")
	_check(region.event == ServerRegion.Event.NONE, "meta batida fecha o evento")
	_check(_ended.size() == 1 and _ended[0][1] == true and int(_ended[0][2]["ana"]) == 40, "vitória avisa com quem ajudou")
	_check(region.plague < 80.0 - 15.0, "vitória baixa a praga")
	_check(region.next_event_at > Time.get_unix_time_from_system() + 1000.0, "há folga até o próximo evento")

	# Derrota: o prazo vence e a praga sobe.
	var before := region.plague
	region.start_event(ServerRegion.Event.NIGHT)
	region.event_until = Time.get_unix_time_from_system() - 1.0
	region.advance(1.0)
	_check(_ended.size() == 2 and _ended[1][1] == false, "prazo vencido é derrota")
	_check(region.plague > before + 9.0, "derrota sobe a praga")

	# Trava: região dominada não recebe evento.
	region.change(100.0)
	_check(region.lock == ServerRegion.Lock.DOMINATED and region.fitting_event() == ServerRegion.Event.NONE, "região travada não recebe evento")
	# Espólio: o relógio só anda com a região limpa.
	var clean := ServerRegion.new()
	clean.plague = 50.0
	clean.advance(3600.0)
	_check(clean.clean_seconds == 0.0, "região disputada não conta tempo limpo")
	clean.plague = 5.0
	clean.next_event_at = Time.get_unix_time_from_system() + 1.0e6
	clean.advance(3600.0)
	_check(clean.clean_seconds == 3600.0 and clean.spoil_left(0.0) == 3.0 * 3600.0, "região limpa conta, e faltam 3 h de 4")
	_check(clean.spoil_left(-4.0 * 3600.0) == 0.0, "quatro horas limpas deixam o espólio pronto")
	print("eventos de região: %s" % ("OK" if _failed == 0 else "%d FALHAS" % _failed))
	quit(_failed)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failed += 1
		print("FALHOU: " + what)
