class_name ServerWorks
extends RefCounted
## As obras da região no servidor: quanto cada uma já recebeu e se está de pé.
##
## Regra (decidida pelo Italo): a obra ativa ao chegar a 100% da meta de
## cinzas; fica ativa, sem prazo, enquanto estiver em 75% ou mais; abaixo
## disso é destruída e só pode ser reerguida depois de 2 horas.
##
## Obra de pé se desgasta com o tempo (mais depressa com a praga alta), e a
## região a mantém doando mais cinzas. Obra em construção não se desgasta,
## nem obra que alguém está usando agora ([member held]).

enum State { BUILDING, ACTIVE, DESTROYED }

## Abaixo desta fração da meta a obra ativa cai.
const KEEP_ABOVE := 0.75
const REBUILD_SECONDS := 7200.0
## Fração da meta que uma obra ativa perde por hora, por faixa da praga
## (Contida, Disputada, Tomada).
const DECAY_PER_HOUR: Array[float] = [0.025, 0.05, 0.10]

## obra -> { "given": cinzas (float), "state": State, "until": hora em que pode ser reerguida }
var _works: Dictionary = {}
## Algo mudou que os jogadores precisam ver / que precisa ir para o disco.
## Obras que não se desgastam agora (alguém as está usando).
var held: Array[StringName] = []
var changed: bool = true
var dirty: bool = false


func _init() -> void:
	for work: WorkData in WorkCatalog.all():
		_works[String(work.id)] = {"given": 0.0, "state": State.BUILDING, "until": 0.0}


func is_active(work_id: StringName) -> bool:
	return int(_entry(work_id).get("state", State.BUILDING)) == State.ACTIVE


func fraction(work_id: StringName) -> float:
	var work := WorkCatalog.find(work_id)
	return clampf(float(_entry(work_id).get("given", 0.0)) / float(work.goal), 0.0, 1.0) if work != null else 0.0


## Quantas cinzas a obra ainda aceita (0 = cheia, destruída ou não existe).
func room_for(work_id: StringName) -> int:
	var work := WorkCatalog.find(work_id)
	if work == null or int(_entry(work_id)["state"]) == State.DESTROYED:
		return 0
	return maxi(work.goal - floori(float(_entry(work_id)["given"])), 0)


## Recebe cinzas. Devolve quantas foram aceitas.
func give(work_id: StringName, amount: int) -> int:
	var accepted := clampi(amount, 0, room_for(work_id))
	if accepted <= 0:
		return 0
	var entry := _entry(work_id)
	entry["given"] = float(entry["given"]) + accepted
	if int(entry["state"]) == State.BUILDING and fraction(work_id) >= 1.0:
		entry["state"] = State.ACTIVE
	_touch()
	return accepted


## Passa [param seconds] de relógio com a praga na faixa [param band]: obra
## de pé se desgasta, obra caída volta a aceitar cinzas quando a espera acaba.
func advance(seconds: float, band: int) -> void:
	for work: WorkData in WorkCatalog.all():
		var entry := _entry(work.id)
		match int(entry["state"]):
			State.ACTIVE:
				if work.id in held:
					continue
				var before := floori(fraction(work.id) * 100.0)
				entry["given"] = maxf(float(entry["given"]) - work.goal * DECAY_PER_HOUR[band] * seconds / 3600.0, 0.0)
				dirty = true
				if fraction(work.id) < KEEP_ABOVE:
					entry["state"] = State.DESTROYED
					entry["given"] = 0.0
					entry["until"] = _now() + REBUILD_SECONDS
					_touch()
				elif floori(fraction(work.id) * 100.0) != before:
					changed = true
			State.DESTROYED:
				if _now() >= float(entry["until"]):
					entry["state"] = State.BUILDING
					_touch()
				elif int(ceil((float(entry["until"]) - _now()) / 60.0)) != int(entry.get("shown", -1)):
					# O relógio da espera anda de minuto em minuto na tela.
					entry["shown"] = int(ceil((float(entry["until"]) - _now()) / 60.0))
					changed = true


## As obras como viajam para os jogadores.
func summary() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for work: WorkData in WorkCatalog.all():
		var entry := _entry(work.id)
		out.append({
			"id": String(work.id), "percent": floori(fraction(work.id) * 100.0), "state": int(entry["state"]),
			"minutes": ceili(maxf(float(entry["until"]) - _now(), 0.0) / 60.0) if int(entry["state"]) == State.DESTROYED else 0,
		})
	return out


func to_dict() -> Dictionary:
	return _works


func load_dict(data: Dictionary) -> void:
	for work: WorkData in WorkCatalog.all():
		var saved: Variant = data.get(String(work.id))
		if saved is Dictionary:
			_works[String(work.id)] = {
				"given": maxf(float(saved.get("given", 0.0)), 0.0),
				"state": clampi(int(saved.get("state", 0)), 0, 2),
				"until": float(saved.get("until", 0.0)),
			}
	changed = true


func _entry(work_id: StringName) -> Dictionary:
	return _works.get(String(work_id), {"given": 0.0, "state": State.BUILDING, "until": 0.0})


func _touch() -> void:
	changed = true
	dirty = true


func _now() -> float:
	return Time.get_unix_time_from_system()
