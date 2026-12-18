extends SceneTree
## Confere as habilidades como peças de combo (protótipo de 2026-12-18; ver
## docs/04_Sistemas/Habilidades no Combo.md), no Pátio de Treino com a
## Carcaça de treino. Um caso por processo:
##
## - open:     A (Contrafogo) de longe puxa a Carcaça para a frente dele, tonta, e o Z conecta.
## - openair:  A no ar: sai a forma de ar, ele paira e a Carcaça vem para o alto.
## - extend:   lança, e S (Passo de Cinza) faz ele reaparecer nela no ar, relançar e ter os Fortes de volta.
## - finish:   D (Sete Covas) muda de tamanho com a nota do combo, crava a Carcaça e devolve Brasa.
## - finishair: D no ar: corta no alto, desce cravando e fecha no chão.
## - once:     a mesma habilidade não sai duas vezes no mesmo combo; fechado o combo, sai.
## - airspam:  sem acertar ninguém, só uma habilidade por pulo.
## - ultimate: o F é ultimate à parte: não corta a Sete Covas e sai inteiro, com a carga.
##
## Uso: godot --headless --fixed-fps 60 -s tools/tests/combo_skills.gd -- --case=open

const CASES: Array[String] = ["open", "openair", "extend", "finish", "finishair", "once", "airspam", "ultimate"]

var _case: String = "open"
var _failed: bool = false
var _hero: CharacterBody2D
var _husk: CharacterBody2D
var _hits: int = 0
var _trace: bool = false


func _initialize() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--case="):
			_case = arg.trim_prefix("--case=")
		elif arg == "--trace":
			_trace = true
	if _case not in CASES:
		print("FALHA caso desconhecido: %s" % _case)
		quit(1)
		return
	change_scene_to_file("res://src/world/training/training.tscn")
	_run()


func _check(ok: bool, what: String) -> void:
	print(("ok    " if ok else "FALHA ") + what)
	_failed = _failed or not ok


func _frames(count: int) -> void:
	for index: int in count:
		await physics_frame
		if _trace and _hero != null:
			var skill: Variant = _hero.get("current_skill")
			print("hero %-6s %-12s x=%6.1f y=%6.1f g=%s | husk %-9s x=%6.1f y=%6.1f | hits=%d" % [
				_state(), skill.get("id") if skill != null else "-", _hero.global_position.x, _hero.global_position.y,
				_hero.get("grounded"), _husk_state(), _husk.global_position.x, _husk.global_position.y, _hits])


## Espera até [param test] valer, no máximo [param limit] passos.
func _until(test: Callable, limit: int = 240) -> bool:
	for index: int in limit:
		if test.call():
			return true
		await _frames(1)
	return test.call()


func _state() -> String:
	return String(_hero.get("state_machine").get_current_state_name())


func _husk_state() -> String:
	return String(_husk.get("state_machine").get_current_state_name())


func _press(action: StringName) -> void:
	_hero.get("input_buffer").press(action)


func _meter() -> RefCounted:
	return _hero.get("combo_meter")


func _skill_id() -> String:
	var skill: Variant = _hero.get("current_skill")
	return String(skill.get("id")) if skill != null else ""


## Põe o herói a [param gap] px à esquerda da Carcaça, virado para ela.
func _place(gap: float) -> void:
	_hero.global_position.x = _husk.global_position.x - gap
	_hero.velocity = Vector2.ZERO
	_hero.call(&"set_facing", Vector2.RIGHT)


## Dá ao combo em curso pontos para a nota [param grade] (0 a 4), sem bater.
func _grade(grade: int) -> void:
	_meter().call(&"clear")
	var moves: int = [0, 2, 5, 8, 12][grade]
	for index: int in moves:
		_meter().call(&"hit", StringName("teste_%d" % index), _husk)
	_check(int(_meter().call(&"grade")) == grade, "nota %d montada (%d pontos)" % [grade, _meter().call(&"points")])


func _run() -> void:
	await _frames(70)
	_hero = get_first_node_in_group(&"hero") as CharacterBody2D
	_husk = current_scene.get_node_or_null(^"Entities/Sparring") as CharacterBody2D
	if _hero == null or _husk == null:
		print("FALHA sem herói ou sem Carcaça de treino")
		quit(1)
		return
	root.get_node(^"GameFeel").set("muted", true)
	_hero.get("feedback").set("muted", true)
	_husk.get("health").damaged.connect(func(_a: int, _s: Node) -> void: _hits += 1)
	await call("_case_" + _case)
	print("caso %s: %s" % [_case, "FALHOU" if _failed else "tudo certo"])
	quit(1 if _failed else 0)


func _case_open() -> void:
	_place(150.0)
	await _frames(2)
	_press(&"skill_1")
	_check(await _until(func() -> bool: return _state() == "Skill", 6), "A saiu no chão")
	_check(_skill_id() == "backdraft", "é o Contrafogo")
	var held := await _until(func() -> bool: return _husk_state() == "Held", 60)
	_check(held, "a meia-lua pegou a Carcaça e ela está sendo puxada")
	var stunned := await _until(func() -> bool: return _husk_state() == "Stagger", 90)
	var gap := absf(_husk.global_position.x - _hero.global_position.x)
	_check(stunned and gap < 45.0, "a Carcaça chegou na frente dele, tonta (a %.0f px)" % gap)
	var before := _hits
	_press(&"attack")
	await _frames(20)
	_press(&"attack")
	await _frames(30)
	_check(_hits - before >= 2, "o Z conectou na Carcaça puxada (%d acertos)" % (_hits - before))


func _case_openair() -> void:
	_place(120.0)
	await _frames(2)
	var floor_y := _hero.global_position.y
	Input.action_press(&"jump")
	await _until(func() -> bool: return floor_y - _hero.global_position.y > 16.0, 30)
	Input.action_release(&"jump")
	_press(&"skill_1")
	_check(await _until(func() -> bool: return _state() == "Skill", 6), "A saiu no ar")
	_check(not _hero.get("grounded"), "ele não está no chão")
	var skill: Variant = _hero.get("current_skill")
	_check(skill != null and skill.get("ground_form") != null, "saiu a forma de ar")
	var top := _hero.global_position.y
	var low := top
	var husk_up := 0.0
	for index: int in 40:
		await _frames(1)
		if _state() == "Skill":
			low = maxf(low, _hero.global_position.y)
			top = minf(top, _hero.global_position.y)
		husk_up = maxf(husk_up, floor_y - _husk.global_position.y)
	_check(low - top < 26.0, "ele pairou enquanto a habilidade durou (variou %.0f px)" % (low - top))
	_check(husk_up > 8.0, "a Carcaça foi trazida para o alto (%.0f px do chão)" % husk_up)


func _case_extend() -> void:
	_place(30.0)
	await _frames(2)
	_press(&"attack")
	await _until(func() -> bool: return bool(_hero.get("swing_connected")), 40)
	_press(&"heavy")
	var up := await _until(func() -> bool: return not _husk.is_on_floor() and _husk.velocity.y > -120.0, 90)
	_check(up, "o lançador pôs a Carcaça no ar")
	_check((_hero.get("combo_spent") as Array).size() > 0, "o lançador está gasto neste combo")
	var height := _hero.global_position.y - _husk.global_position.y
	_press(&"skill_2")
	_check(await _until(func() -> bool: return _state() == "Skill", 6), "S saiu")
	_check(_skill_id() == "ash_step", "é o Passo de Cinza")
	var dx := absf(_husk.global_position.x - _hero.global_position.x)
	var dy := absf(_husk.global_position.y - _hero.global_position.y)
	_check(dx < 30.0 and dy < 14.0, "ele reapareceu colado nela, %.0f px acima do chão (dx %.0f, dy %.0f)" % [height, dx, dy])
	_check(not _hero.get("grounded"), "ele está no ar com ela")
	_check((_hero.get("combo_spent") as Array).is_empty(), "os Fortes voltaram")
	var before := _hits
	var relaunched := await _until(func() -> bool: return _hits > before and _husk.velocity.y < -150.0, 30)
	_check(relaunched, "o corte relançou a Carcaça")
	_press(&"attack")
	var chained := await _until(func() -> bool: return _state() == "Attack", 40)
	var attack: Variant = _hero.get("current_attack")
	_check(chained and attack != null and String(attack.get("id")) == "air_1", "o Z abriu a corrente aérea de novo")


func _case_finish() -> void:
	var charge_before := 0.0
	for grade: int in [0, 2, 4]:
		_husk.global_position.x = float(_husk.get("home").x)
		await _until(func() -> bool: return _state() in ["Idle", "Move"] and _husk.is_on_floor() and _husk_state() in ["Idle", "Chase", "Roam", "Stagger"], 400)
		_place(34.0)
		await _frames(2)
		_grade(grade)
		charge_before = float(_hero.get("signature").get("charge"))
		_press(&"skill_3")
		_check(await _until(func() -> bool: return _state() == "Skill", 6), "D saiu com nota %d" % grade)
		var skill: Variant = _hero.get("current_skill")
		var cuts: int = [2, 3, 4, 5, 6][grade]
		var expected := 1 + cuts + 1 + (1 if grade >= 4 else 0)
		_check(skill != null and (skill.get("beats") as Array).size() == expected,
			"nota %d: %d cortes (%d batidas)" % [grade, cuts, (skill.get("beats") as Array).size() if skill != null else -1])
		var before := _hits
		await _until(func() -> bool: return _state() != "Skill", 400)
		_check(_hits - before >= cuts + 1, "nota %d: os cortes e o fecho acertaram (%d acertos)" % [grade, _hits - before])
		var down := await _until(func() -> bool: return _husk_state() == "Knockdown" and _husk.is_on_floor(), 60)
		_check(down, "nota %d: a Carcaça terminou cravada no chão" % grade)
		var gained := float(_hero.get("signature").get("charge")) - charge_before
		var burned_now := int(_hero.get("signature").get("burned"))
		if grade >= 2:
			_check(gained > 0.2 or burned_now > 0, "nota %d: o fecho devolveu Brasa (+%.2f)" % [grade, gained])
		_meter().call(&"clear")
		await _frames(120)


func _case_finishair() -> void:
	_place(30.0)
	await _frames(2)
	var floor_y := _hero.global_position.y
	_press(&"attack")
	await _until(func() -> bool: return bool(_hero.get("swing_connected")), 40)
	_press(&"heavy")
	await _until(func() -> bool: return bool(_hero.get("swing_connected")) and not _husk.is_on_floor(), 60)
	_press(&"jump")
	await _until(func() -> bool: return not _hero.get("grounded") and absf(_hero.global_position.y - _husk.global_position.y) < 18.0, 60)
	_press(&"attack")
	await _until(func() -> bool: return _state() == "Attack" and bool(_hero.get("swing_connected")), 40)
	_press(&"skill_3")
	_check(await _until(func() -> bool: return _state() == "Skill", 10), "D saiu no ar")
	_check(not _hero.get("grounded"), "ele está no ar (%.0f px do chão)" % (floor_y - _hero.global_position.y))
	var skill: Variant = _hero.get("current_skill")
	_check(skill != null and skill.get("ground_form") != null, "saiu a forma de ar da Sete Covas")
	var before := _hits
	await _until(func() -> bool: return _state() != "Skill", 400)
	_check(_hero.get("grounded"), "ele terminou no chão")
	_check(_hits - before >= 3, "os cortes e o fecho acertaram (%d acertos)" % (_hits - before))
	var down := await _until(func() -> bool: return _husk_state() == "Knockdown" and _husk.is_on_floor(), 60)
	_check(down, "a Carcaça terminou cravada no chão")


func _case_once() -> void:
	_place(120.0)
	await _frames(2)
	_press(&"skill_1")
	_check(await _until(func() -> bool: return _state() == "Skill", 6), "A saiu a primeira vez")
	await _until(func() -> bool: return _state() != "Skill", 120)
	_check(bool(_hero.call(&"skill_spent", 0)), "a casa do A está gasta neste combo")
	_press(&"skill_1")
	await _frames(4)
	_check(_state() != "Skill", "A não saiu de novo no mesmo combo")
	_check(float(_hero.call(&"skill_denied_left", 0)) > 0.0, "a casa avisou que foi negada")
	await _frames(110)
	_check(not bool(_hero.call(&"skill_spent", 0)), "fechado o combo, a casa voltou")
	_press(&"skill_1")
	_check(await _until(func() -> bool: return _state() == "Skill", 6), "A saiu de novo depois do combo fechar")


func _case_airspam() -> void:
	_place(260.0)
	await _frames(2)
	var floor_y := _hero.global_position.y
	Input.action_press(&"jump")
	await _until(func() -> bool: return floor_y - _hero.global_position.y > 40.0, 30)
	Input.action_release(&"jump")
	_press(&"skill_1")
	_check(await _until(func() -> bool: return _state() == "Skill", 6), "A saiu no ar, no vazio")
	await _until(func() -> bool: return _state() != "Skill", 120)
	_check(not _hero.get("grounded"), "ele ainda está no ar")
	_press(&"skill_2")
	await _frames(4)
	_check(_state() != "Skill", "S não saiu: sem acertar ninguém, só uma habilidade por pulo")
	await _until(func() -> bool: return bool(_hero.get("grounded")), 120)
	await _frames(4)
	_press(&"skill_2")
	_check(await _until(func() -> bool: return _state() == "Skill", 6), "no chão o S sai")


func _case_ultimate() -> void:
	_place(34.0)
	await _frames(2)
	var total := int(_meter().get("total"))
	_press(&"skill_3")
	_check(await _until(func() -> bool: return _state() == "Skill", 6), "D saiu")
	await _until(func() -> bool: return int(_meter().get("total")) > total, 60)
	# Apertar F no meio da Sete Covas não corta: ela termina primeiro.
	var cut := false
	for index: int in 20:
		_press(&"skill_4")
		await _frames(1)
		if _skill_id().begins_with("village_pyre"):
			cut = true
			break
	_check(not cut, "o F não cortou a Sete Covas no meio")
	await _until(func() -> bool: return _state() != "Skill", 240)
	var started := false
	for index: int in 30:
		_press(&"skill_4")
		await _frames(1)
		if _skill_id().begins_with("village_pyre"):
			started = true
			break
	_check(started, "depois da Sete Covas o F sai")
	var data: Dictionary = _hero.get("state_machine").current_state.call(&"save_state")
	_check(int(data.get("beat_index", -1)) == 0, "o F sai inteiro, com a carga (batida %d)" % int(data.get("beat_index", -1)))