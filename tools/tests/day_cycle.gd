extends SceneTree
## Confere o relógio do mundo sem rede: a hora sai do relógio do servidor,
## dá a volta em 24 min e cada momento do dia tem o tom esperado.
##
## Uso: godot --headless -s tools/tests/day_cycle.gd

var _failed: int = 0


func _initialize() -> void:
	var cycle: float = DayCycle.CYCLE_SECONDS
	_check(is_equal_approx(DayCycle.hour_at(0.0), 0.0), "o dia começa à meia-noite")
	_check(is_equal_approx(DayCycle.hour_at(cycle * 0.5), 12.0), "meio ciclo é meio-dia")
	_check(is_equal_approx(DayCycle.hour_at(cycle * 3.25), 6.0), "a hora dá a volta")
	_check(is_equal_approx(DayCycle.hour_at(0.0, cycle * 0.75), 18.0), "o adianto dos testes soma")

	_check(is_equal_approx(DayCycle.hour(), DayCycle.NOON), "sem servidor é meio-dia")
	DayCycle.sync(21.0)
	_check(absf(DayCycle.hour() - 21.0) < 0.01, "o servidor acerta a hora")
	DayCycle.forget()

	var day: Color = DayCycle.look(12.0)["tint"]
	var dusk: Color = DayCycle.look(17.5)["tint"]
	var night: Color = DayCycle.look(23.0)["tint"]
	_check(dusk.r > dusk.b * 1.5, "a tarde é dourada")
	_check(night.b > night.r * 1.5 and night.r < day.r, "a noite é azul e mais escura")
	_check(DayCycle.look(0.0)["tint"] == DayCycle.look(24.0)["tint"], "meia-noite emenda sem salto")
	# Gradual: de um segundo de relógio para o outro o tom quase não muda.
	var step := 24.0 / cycle
	var hour := 0.0
	var worst := 0.0
	while hour < 24.0:
		var a: Color = DayCycle.look(hour)["tint"]
		var b: Color = DayCycle.look(hour + step)["tint"]
		worst = maxf(worst, maxf(absf(a.r - b.r), maxf(absf(a.g - b.g), absf(a.b - b.b))))
		hour += step
	_check(worst < 0.01, "o tom muda aos poucos (maior passo %.4f)" % worst)
	_check(DayCycle.moment_name(2.0) == "noite" and DayCycle.moment_name(12.0) == "dia" and DayCycle.moment_name(17.0) == "tarde", "nomes dos momentos")
	print("ciclo do dia: %s" % ("OK" if _failed == 0 else "%d FALHAS" % _failed))
	quit(_failed)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failed += 1
		print("FALHOU: " + what)
