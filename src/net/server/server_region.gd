class_name ServerRegion
extends RefCounted
## O estado vivo da região, que é de todos: a praga.
##
## A praga vai de 0 a 100. Sobe sozinha com o tempo e quando um herói
## morre; desce a cada criatura da praga abatida e, bastante, quando o chefe
## cai. O número define a faixa da região (Contida, Disputada, Tomada), e a
## faixa muda o mundo: hoje, em quanto tempo os moradores voltam.
##
## Trava de duas horas: praga que chega a 100 dominou a região e não baixa
## por 2 h; praga que chega a 0 foi vencida e não volta por 2 h.
##
## Guardado em disco e contado pelo relógio de verdade: com o servidor
## desligado a praga continua subindo.
## Desenho em docs/04_Sistemas/Mundo Vivo Online.md. Os números abaixo são
## provisórios, para o Italo ajustar.

enum Band { CONTAINED, DISPUTED, TAKEN }
enum Lock { NONE, DEFEATED, DOMINATED }

const SAVE_PATH := "user://server/region.json"
## Quanto a praga sobe sozinha por minuto (de 0 a 100 em pouco mais de 5 h).
const RISE_PER_MINUTE := 0.3
const PER_KILL := -0.5
const PER_BOSS := -10.0
const PER_HERO_DEATH := 1.5
const LOCK_SECONDS := 7200.0
## Abaixo disto a região está Contida; acima de [constant TAKEN_ABOVE], Tomada.
const CONTAINED_BELOW := 30.0
const TAKEN_ABOVE := 70.0
## Multiplicador do tempo de volta dos moradores, por faixa.
const RESPAWN_FACTOR: Array[float] = [2.0, 1.0, 0.5]

var plague: float = 50.0
var lock: Lock = Lock.NONE
## Hora (relógio do sistema, s) em que a trava acaba.
var locked_until: float = 0.0
## sala -> { "at": hora em que o chefe caiu, "by": apelido de quem deu o golpe final }
var tombs: Dictionary = {}
var dirty: bool = false


func band() -> Band:
	if plague < CONTAINED_BELOW:
		return Band.CONTAINED
	return Band.TAKEN if plague > TAKEN_ABOVE else Band.DISPUTED


func respawn_factor() -> float:
	return RESPAWN_FACTOR[band()]


## Segundos que faltam de trava (0 = livre).
func lock_left() -> float:
	return maxf(locked_until - _now(), 0.0) if lock != Lock.NONE else 0.0


## Passa [param seconds] de relógio: a praga sobe sozinha.
func advance(seconds: float) -> void:
	change(RISE_PER_MINUTE * seconds / 60.0)


## Soma [param amount] à praga, respeitando a trava. Chegar a uma ponta
## trava a região naquele estado por [constant LOCK_SECONDS].
func change(amount: float) -> void:
	if lock != Lock.NONE and _now() >= locked_until:
		lock = Lock.NONE
	if (lock == Lock.DOMINATED and amount < 0.0) or (lock == Lock.DEFEATED and amount > 0.0):
		return
	var before := plague
	plague = clampf(plague + amount, 0.0, 100.0)
	if plague >= 100.0 and before < 100.0:
		_lock(Lock.DOMINATED)
	elif plague <= 0.0 and before > 0.0:
		_lock(Lock.DEFEATED)
	if plague != before:
		dirty = true


func enemy_fell(is_boss: bool) -> void:
	change(PER_BOSS if is_boss else PER_KILL)


func hero_fell() -> void:
	change(PER_HERO_DEATH)


func boss_fell(room_id: StringName, by: String) -> void:
	tombs[String(room_id)] = {"at": _now(), "by": by}
	dirty = true


func _lock(kind: Lock) -> void:
	lock = kind
	locked_until = _now() + LOCK_SECONDS


func _now() -> float:
	return Time.get_unix_time_from_system()


# --- Disco ---------------------------------------------------------------------------

func save() -> void:
	DirAccess.make_dir_recursive_absolute(SAVE_PATH.get_base_dir())
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file == null:
		return
	file.store_string(JSON.stringify({
		"plague": plague, "lock": int(lock), "locked_until": locked_until, "tombs": tombs, "saved_at": _now(),
	}))
	dirty = false


func load_saved() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(SAVE_PATH))
	if not parsed is Dictionary:
		return
	var data: Dictionary = parsed
	plague = clampf(float(data.get("plague", 50.0)), 0.0, 100.0)
	lock = clampi(int(data.get("lock", 0)), 0, 2) as Lock
	locked_until = float(data.get("locked_until", 0.0))
	tombs = data.get("tombs", {}) if data.get("tombs") is Dictionary else {}
	# O mundo não parou enquanto o servidor esteve desligado.
	advance(clampf(_now() - float(data.get("saved_at", _now())), 0.0, 86400.0 * 7.0))
