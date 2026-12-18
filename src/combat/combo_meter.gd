class_name ComboMeter
extends RefCounted
## O combo em curso de um herói: quantos acertos, quantos golpes diferentes,
## que nota isso dá (C, B, A, S) e quem foi o último a apanhar.
##
## Vale para o herói inteiro, não para um alvo: o combo segue vivo enquanto
## ele acertar alguém (ou soltar uma habilidade) a cada [constant HOLD]
## segundos. É o que as habilidades de combo leem: o Fecho rende pela nota,
## o Emendar vai até o último alvo e cada habilidade sai uma vez por combo.
##
## Mesma conta da nota do contador do treino ([ComboCounter]): 1 ponto por
## acerto e [constant VARIETY] por golpe diferente. Números provisórios.
## Ver docs/04_Sistemas/Habilidades no Combo.md.

## Segundos sem acertar nada até o combo fechar.
const HOLD := 1.6
## Pontos por golpe diferente usado no combo.
const VARIETY := 2
## Pontos mínimos de cada nota: C, B, A, S.
const GRADE_POINTS: Array[int] = [6, 14, 24, 34]
const GRADE_LETTERS: Array[String] = ["", "C", "B", "A", "S"]

## Acertos do combo em curso.
var hits: int = 0
## Golpes diferentes usados (ids de golpe e de habilidade).
var moves: Array[StringName] = []
## Habilidades já usadas neste combo, uma entrada por uso.
var skills: Array[StringName] = []
## Segundos desde o último acerto (ou habilidade solta).
var since: float = 0.0
## Acertos desde sempre: quem quer saber "acertou desde tal momento?" compara.
var total: int = 0
## O último inimigo acertado (o Emendar vai até ele).
var last_target: Node2D


## O combo está valendo agora.
func alive() -> bool:
	return (hits > 0 or not skills.is_empty()) and since < HOLD


## Já acertou alguém neste combo (soltar habilidade no vazio não conta).
func connected() -> bool:
	return hits > 0 and since < HOLD


func tick(delta: float) -> void:
	if hits == 0 and skills.is_empty():
		return
	since += delta
	if since >= HOLD:
		clear()


## Um golpe ([param move]) acertou [param target].
func hit(move: StringName, target: Node2D) -> void:
	hits += 1
	total += 1
	since = 0.0
	if move != &"" and move not in moves:
		moves.append(move)
	if target != null:
		last_target = target


## A habilidade [param id] foi solta: gasta a vez dela neste combo e segura
## o combo vivo (mesmo sem ter acertado ninguém ainda).
func spend_skill(id: StringName) -> void:
	since = 0.0
	skills.append(id)


## A habilidade [param id] já saiu [param limit] vezes neste combo.
func has_spent(id: StringName, limit: int = 1) -> bool:
	return alive() and skills.count(id) >= limit


func points() -> int:
	return hits + VARIETY * moves.size()


## Nota do combo: 0 = sem nota, 1 = C, 2 = B, 3 = A, 4 = S.
func grade() -> int:
	if not alive():
		return 0
	var total_points := points()
	var found := 0
	for index: int in GRADE_POINTS.size():
		if total_points >= GRADE_POINTS[index]:
			found = index + 1
	return found


func letter() -> String:
	return GRADE_LETTERS[grade()]


## O último alvo, se ainda existe e está vivo.
func target() -> Node2D:
	if not alive() or not is_instance_valid(last_target) or not last_target.is_inside_tree():
		return null
	var health: Variant = last_target.get(&"health")
	if health is HealthComponent and (health as HealthComponent).is_dead:
		return null
	return last_target


func clear() -> void:
	hits = 0
	moves.clear()
	skills.clear()
	since = 0.0
	last_target = null


func save_state() -> Dictionary:
	return {
		"hits": hits, "moves": moves.duplicate(), "skills": skills.duplicate(),
		"since": since, "total": total, "last_target": last_target,
	}


func load_state(state: Dictionary) -> void:
	hits = state.get("hits", 0)
	moves.assign(state.get("moves", []))
	skills.assign(state.get("skills", []))
	since = state.get("since", 0.0)
	total = state.get("total", 0)
	var saved: Variant = state.get("last_target")
	last_target = saved as Node2D if is_instance_valid(saved) else null
