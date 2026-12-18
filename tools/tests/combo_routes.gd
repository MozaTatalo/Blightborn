extends SceneTree
## Confere as rotas de combo do Aurélio no Pátio de Treino, com a Carcaça de
## treino (não morre, não ataca). Um robô aperta cada botão na hora certa
## (em geral assim que o golpe anterior acerta: é o cancelamento no acerto).
##
## Rotas (--route=NOME; sem isso roda todas, uma por vez, em processos
## separados é mais seguro: rode uma de cada vez):
## - thrust:    Forte sozinho = estocada, arremessa a Carcaça.
## - sweep:     correndo + Forte = arrastão.
## - stake:     lança, deixa cair, pula e ↓ + Forte: a estaca tira do chão quem está caído (uma vez).
## - riposte:   janela do revide aberta + Z = revide, já lança.
## - skilldive: lança, bate no ar e aperta F (a suprema, que é de chão): mergulha e ela sai no pouso.
## - show:      a rota longa (lança, corrente no ar, salto no ar, relança, corrente de novo, martelo, giro).
## - kit:       as habilidades como peças de combo: A puxa (Contrafogo), Z, lança, corrente no ar, martelo,
##              S reaparece e relança (Passo de Cinza), corrente de novo e D fecha (Sete Covas pela nota).
##
## Uso: godot --headless --fixed-fps 60 -s tools/tests/combo_routes.gd -- --route=stake
## Com --trace imprime cada passo. --shots-from=N começa a gravar no quadro N (padrão 130);
## --shots-step=N grava um quadro a cada N (padrão 2; 1 = todos, para conferir animação).
## Com --shots=PASTA (fora do headless:
## xvfb-run -a godot --rendering-driver opengl3 ...) grava um quadro a cada 2.

const FRAMES := 900
## Passos: "press" = ação apertada (com "with" = seta segurada junto);
## "wait" = o que esperar antes (near, far, hit, close, apex, landed, husk_down, frames).
const ROUTES: Dictionary = {
	"thrust": {
		"steps": [{"press": &"heavy", "wait": &"near"}],
		"expect": ["heavy_thrust"],
	},
	"sweep": {
		"steps": [{"press": &"heavy", "wait": &"sprint"}],
		"expect": ["run_sweep"],
	},
	"stake": {
		"steps": [
			{"press": &"attack", "wait": &"near"},
			{"press": &"heavy", "wait": &"hit"},
			{"press": &"jump", "wait": &"husk_down"},
			{"press": &"heavy", "with": &"move_down", "wait": &"apex"},
		],
		"expect": ["launcher", "air_stake"],
	},
	"rise": {
		"steps": [{"press": &"heavy", "with": &"move_up", "wait": &"near"}],
		"expect": ["rise_cut"],
	},
	"riposte": {
		"steps": [{"press": &"attack", "wait": &"riposte"}],
		"expect": ["riposte"],
	},
	"skilldive": {
		"steps": [
			{"press": &"attack", "wait": &"near"},
			{"press": &"heavy", "wait": &"hit"},
			{"press": &"jump", "wait": &"hit"},
			{"press": &"attack", "wait": &"close"},
			{"press": &"skill_4", "wait": &"hit"},
		],
		"expect": ["launcher", "air_1"],
	},
	"show": {
		"steps": [
			{"press": &"attack", "wait": &"near"},
			{"press": &"heavy", "wait": &"hit"},
			{"press": &"jump", "wait": &"hit"},
			{"press": &"attack", "wait": &"close"},
			{"press": &"attack", "wait": &"hit"},
			{"press": &"attack", "wait": &"hit"},
			{"press": &"jump", "wait": &"hit"},
			{"press": &"attack", "wait": &"close"},
			{"press": &"attack", "wait": &"hit"},
			{"press": &"heavy", "with": &"move_up", "wait": &"hit"},
			{"press": &"attack", "wait": &"hit"},
			{"press": &"attack", "wait": &"hit"},
			{"press": &"heavy", "wait": &"hit"},
			{"press": &"attack", "wait": &"landed"},
			{"press": &"attack", "wait": &"hit"},
			{"press": &"heavy", "wait": &"hit"},
		],
		"expect": ["launcher", "air_1", "air_2", "air_3", "air_1", "air_2", "air_rise", "air_1", "air_2", "air_hammer", "heavy_spin"],
	},
	"kit": {
		"steps": [
			{"press": &"skill_1", "wait": &"far"},
			{"press": &"attack", "wait": &"pulled"},
			{"press": &"heavy", "wait": &"hit"},
			{"press": &"jump", "wait": &"hit"},
			{"press": &"attack", "wait": &"close"},
			{"press": &"attack", "wait": &"hit"},
			{"press": &"attack", "wait": &"hit"},
			{"press": &"heavy", "wait": &"hit"},
			{"press": &"skill_2", "wait": &"hit"},
			{"press": &"attack", "wait": &"skillhit"},
			{"press": &"attack", "wait": &"hit"},
			{"press": &"skill_3", "wait": &"hit"},
		],
		"expect": ["launcher", "air_1", "air_2", "air_3", "air_hammer", "air_1", "air_2"],
		"skills": ["backdraft", "ash_step", "seven_graves"],
	},
}

var _route: String = "show"
var _steps: Array = []
var _frame: int = -1
var _step: int = 0
var _release: Array[StringName] = []
var _hits: int = 0
var _trace: bool = false
var _step_frame: int = 0
var _attack_seen: Array[String] = []
var _pressed_on: Resource
var _shots: String = ""
var _shots_from: int = 130
var _shots_step: int = 2
var _start_x: float = 0.0
var _max_push: float = 0.0
var _otg_lifted: bool = false
var _skill_cast: bool = false
var _skill_cast_grounded: bool = false
var _dived: bool = false
var _husk_was_down: bool = false
var _skills_seen: Array[String] = []
var _total_on_press: int = 0
var _last_grade: String = ""


func _initialize() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg == "--trace":
			_trace = true
		elif arg.begins_with("--shots="):
			_shots = arg.trim_prefix("--shots=")
			DirAccess.make_dir_recursive_absolute(_shots)
		elif arg.begins_with("--shots-from="):
			_shots_from = int(arg.trim_prefix("--shots-from="))
		elif arg.begins_with("--shots-step="):
			_shots_step = maxi(int(arg.trim_prefix("--shots-step=")), 1)
		elif arg.begins_with("--route="):
			_route = arg.trim_prefix("--route=")
	if not ROUTES.has(_route):
		print("FALHA rota desconhecida: %s" % _route)
		quit(1)
		return
	_steps = ROUTES[_route]["steps"]
	change_scene_to_file("res://src/world/training/training.tscn")
	physics_frame.connect(_on_physics_frame)


func _on_physics_frame() -> void:
	_frame += 1
	for action: StringName in _release:
		Input.action_release(action)
	_release.clear()
	var hero := get_first_node_in_group(&"hero") as CharacterBody2D
	var husk := current_scene.get_node_or_null(^"Entities/Sparring") as CharacterBody2D if current_scene else null
	if hero == null or husk == null:
		return
	if _start_x == 0.0:
		# Hitstop em ms reais atrapalha o passo fixo do teste.
		root.get_node(^"GameFeel").set("muted", true)
		husk.get("health").damaged.connect(func(_a: int, _s: Node) -> void: _hits += 1)
		_start_x = husk.global_position.x
	var hero_state: StringName = hero.get("state_machine").get_current_state_name()
	var husk_state: StringName = husk.get("state_machine").get_current_state_name()
	var attack: Resource = hero.get("current_attack")
	var attack_id := String(attack.get("id")) if attack != null and hero_state == &"Attack" else "-"
	if attack_id != "-" and (_attack_seen.is_empty() or _attack_seen.back() != attack_id):
		_attack_seen.append(attack_id)
	_max_push = maxf(_max_push, husk.global_position.x - _start_x)
	var husk_down := husk_state == &"Knockdown" and husk.is_on_floor() and not bool(husk.get("state_machine").current_state.call(&"is_airborne"))
	_husk_was_down = _husk_was_down or husk_down
	if husk.get("otg_spent") and not husk.is_on_floor():
		_otg_lifted = true
	if int(hero.get("skill_dive")) >= 0:
		_dived = true
	var skill_now: Variant = hero.get("current_skill")
	if skill_now != null and (_skills_seen.is_empty() or _skills_seen.back() != String(skill_now.get("id"))):
		_skills_seen.append(String(skill_now.get("id")))
	var meter: RefCounted = hero.get("combo_meter")
	if String(meter.call(&"letter")) != "":
		_last_grade = String(meter.call(&"letter"))
	if hero_state == &"Skill" and not _skill_cast:
		_skill_cast = true
		_skill_cast_grounded = hero.get("grounded")
	if _trace:
		print("%3d hero %-8s %-12s x=%6.1f y=%6.1f vy=%6.1f | husk %-9s x=%6.1f y=%6.1f load=%4.1f | hits=%d step=%d" % [
			_frame, hero_state, attack_id, hero.global_position.x, hero.global_position.y, hero.velocity.y,
			husk_state, husk.global_position.x, husk.global_position.y, husk.get("air_load"), _hits, _step])
	if _shots != "" and _frame >= _shots_from and _frame % _shots_step == 0:
		root.get_viewport().get_texture().get_image().save_png("%s/%04d.png" % [_shots, _frame])
	if _frame < 100:
		return
	if _step < _steps.size():
		_drive(hero, husk, hero_state, husk_down)
	else:
		Input.action_release(&"move_right")
	if _frame >= FRAMES or (_step >= _steps.size() and _frame - _step_frame > 150):
		_report()


func _drive(hero: CharacterBody2D, husk: CharacterBody2D, hero_state: StringName, husk_down: bool) -> void:
	var step: Dictionary = _steps[_step]
	var ready := false
	var dx := husk.global_position.x - hero.global_position.x
	match step["wait"]:
		&"far":
			# De longe (o Contrafogo alcança uns 200 px).
			if dx > 170.0:
				Input.action_press(&"move_right")
			else:
				Input.action_release(&"move_right")
				ready = true
		&"pulled":
			ready = husk.get("state_machine").get_current_state_name() == &"Stagger" and absf(dx) < 45.0 \
				and hero_state in [&"Idle", &"Move", &"Skill"]
		&"skillhit":
			ready = hero_state == &"Skill" and int(hero.get("combo_meter").get("total")) > _total_on_press
		&"near":
			if dx > 30.0:
				Input.action_press(&"move_right")
			else:
				Input.action_release(&"move_right")
				ready = true
		&"sprint":
			# Corrida = dois toques na seta; aqui liga direto (o DoubleTap usa relógio real).
			Input.action_press(&"move_right")
			hero.set("_sprint_side", 1)
			ready = dx < 70.0
			if ready:
				_release.append(&"move_right")
		&"riposte":
			if dx > 30.0:
				Input.action_press(&"move_right")
			else:
				Input.action_release(&"move_right")
				hero.set("riposte_left", 0.6)
				hero.set("riposte_side", 1.0)
				ready = true
		&"hit":
			ready = hero.get("swing_connected") and hero_state == &"Attack" and hero.get("current_attack") != _pressed_on
		&"close":
			# No ar, bate quando a Carcaça está na altura da lâmina.
			var dy := hero.global_position.y - husk.global_position.y
			ready = not hero.get("grounded") and (absf(dy) < 18.0 or hero.velocity.y > 0.0)
		&"apex":
			ready = not hero.get("grounded") and hero.velocity.y > -40.0 and hero_state == &"Air"
		&"landed":
			ready = hero.get("grounded") and hero_state != &"Attack"
		&"husk_down":
			ready = husk_down and hero.get("grounded") and hero_state in [&"Idle", &"Move"]
	if not ready:
		if _frame - maxi(_step_frame, 100) > 240:
			print("FALHA travou no passo %d (%s)" % [_step, step])
			_report()
		return
	_pressed_on = hero.get("current_attack") if hero_state == &"Attack" else null
	_total_on_press = int(hero.get("combo_meter").get("total"))
	if step.has("with"):
		Input.action_press(step["with"])
		_release.append(step["with"])
	Input.action_press(step["press"])
	_release.append(step["press"])
	_step += 1
	_step_frame = _frame


func _report() -> void:
	var failures := 0
	print("rota %s. golpes que saíram: %s" % [_route, ", ".join(_attack_seen)])
	print("acertos: %d, empurrão máximo: %.0f px" % [_hits, _max_push])
	if _step < _steps.size():
		failures += 1
		print("FALHA a rota parou no passo %d" % _step)
	# Os golpes esperados têm de sair, nesta ordem (outros podem vir no meio).
	var at := 0
	for seen: String in _attack_seen:
		if at < ROUTES[_route]["expect"].size() and seen == ROUTES[_route]["expect"][at]:
			at += 1
	if at < ROUTES[_route]["expect"].size():
		failures += 1
		print("FALHA faltou o golpe %s" % ROUTES[_route]["expect"][at])
	if ROUTES[_route].has("skills"):
		print("habilidades que saíram: %s. nota do combo: %s" % [", ".join(_skills_seen), _last_grade])
		for wanted: String in ROUTES[_route]["skills"]:
			if wanted not in _skills_seen:
				failures += 1
				print("FALHA faltou a habilidade %s" % wanted)
	match _route:
		"thrust", "sweep":
			if _hits < 1 or _max_push < 40.0:
				failures += 1
				print("FALHA o golpe não arremessou a Carcaça (%.0f px)" % _max_push)
		"stake":
			if not _husk_was_down or not _otg_lifted:
				failures += 1
				print("FALHA a estaca não tirou do chão a Carcaça caída")
		"riposte":
			if _hits < 1:
				failures += 1
				print("FALHA o revide não acertou")
		"skilldive":
			if not _dived or not _skill_cast or not _skill_cast_grounded:
				failures += 1
				print("FALHA a habilidade não saiu no pouso (mergulhou: %s, saiu: %s, no chão: %s)" % [_dived, _skill_cast, _skill_cast_grounded])
		"show":
			if _hits < 12:
				failures += 1
				print("FALHA só %d acertos na rota longa (esperava 12 ou mais)" % _hits)
	print("rota %s: %s" % [_route, "tudo certo" if failures == 0 else "%d falhas" % failures])
	quit(1 if failures > 0 else 0)
