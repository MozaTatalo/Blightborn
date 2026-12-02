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
## Eventos de região: de tempos em tempos a região inteira recebe um
## evento com prazo e meta de abates, escolhido pelo estado da praga (Surto
## da Praga com ela muito baixa, Invasão dos Saqueadores no meio, Noite das
## Pragas com ela alta). Durante o evento os moradores voltam mais depressa
## e rendem mais cinzas. Bater a meta no prazo baixa a praga e paga um
## prêmio a quem ajudou; perder o prazo faz a praga subir.
##
## Guardado em disco e contado pelo relógio de verdade: com o servidor
## desligado a praga continua subindo.
## Desenho em docs/04_Sistemas/Mundo Vivo Online.md. Os números abaixo são
## provisórios, para o Italo ajustar.

enum Band { CONTAINED, DISPUTED, TAKEN }
enum Lock { NONE, DEFEATED, DOMINATED }
enum Event { NONE, SURGE, NIGHT, INVASION }

## O chefe global caiu. [param hitters]: identidade -> dano de quem o feriu.
signal global_boss_fell(hitters: Dictionary, by: String)
## O evento acabou. [param helpers]: identidade -> abates de quem ajudou.
signal event_ended(kind: Event, won: bool, helpers: Dictionary)

const SAVE_PATH := "user://server/region.json"
## Quanto a praga sobe sozinha por minuto (de 0 a 100 em pouco mais de 5 h).
const RISE_PER_MINUTE := 0.3
const PER_KILL := -0.5
const PER_BOSS := -10.0
const PER_HERO_DEATH := 1.5
## Briga de facções sem herói no meio: Saqueador que derruba criatura da
## praga baixa a praga um pouco; criatura que derruba Saqueador a levanta.
const PER_FEUD := 0.25
const PLAGUE := &"plague"
## Chefe global da região: raro e quase de fim de jogo. Desperta a cada
## [constant BOSS_GAP] (s), fica [constant BOSS_STAY] (s) e vai embora se
## ninguém o derrubar. A vida é uma só para todos e fica guardada aqui
## enquanto ele está desperto, mesmo com a sala vazia.
const BOSS_GAP := 28800.0
const BOSS_STAY := 2700.0
const BOSS_HEALTH := 4000
## Derrubá-lo muda a praga nisto e paga isto a cada um que o feriu.
const BOSS_PLAGUE := -20.0
const BOSS_ASHES := 80
## Espólio da região limpa: horas de região limpa para um pacote, e o que vem nele.
const SPOIL_HOURS := 4.0
const SPOIL_ASHES := 30
const SPOIL_BANDAGES := 2
const LOCK_SECONDS := 7200.0
## Abaixo disto a região está Contida; acima de [constant TAKEN_ABOVE], Tomada.
const CONTAINED_BELOW := 30.0
const TAKEN_ABOVE := 70.0
## Multiplicador do tempo de volta dos moradores, por faixa.
const RESPAWN_FACTOR: Array[float] = [2.0, 1.0, 0.5]

## Duração de um evento e folga entre o fim de um e o começo do próximo (s).
const EVENT_SECONDS := 600.0
const EVENT_GAP := 1800.0
## Praga igual ou abaixo disto chama o Surto; igual ou acima de
## [constant NIGHT_ABOVE], a Noite das Pragas; no meio, a Invasão.
const SURGE_BELOW := 15.0
const NIGHT_ABOVE := 45.0
## A Invasão está na roda (os Saqueadores existem no mundo).
const INVASION_READY := true
## Por evento (na ordem de [enum Event]): meta de abates, quanto a praga
## muda ao vencer e ao perder, cinzas de prêmio, e os multiplicadores do
## tempo de volta dos moradores, das cinzas por abate e da subida da praga.
const EVENT_GOAL: Array[int] = [0, 25, 40, 30]
const EVENT_WIN: Array[float] = [0.0, -5.0, -15.0, 0.0]
const EVENT_LOSE: Array[float] = [0.0, 25.0, 10.0, 0.0]
const EVENT_PRIZE: Array[int] = [0, 15, 25, 20]
const EVENT_RESPAWN: Array[float] = [1.0, 0.4, 0.35, 1.0]
const EVENT_ASHES: Array[float] = [1.0, 1.5, 2.0, 1.5]
const EVENT_RISE: Array[float] = [1.0, 4.0, 2.0, 1.0]
## Um chefe vale por tantos abates na meta do evento.
const EVENT_BOSS_WORTH := 5

var plague: float = 50.0
## O chefe global está desperto, até quando, e a vida que lhe resta.
var boss_awake: bool = false
var boss_until: float = 0.0
var boss_health: int = BOSS_HEALTH
## identidade -> dano causado nele desde que despertou.
var boss_hitters: Dictionary = {}
## Antes desta hora ele não desperta de novo.
var next_boss_at: float = 0.0
## Tempo (s) que a região já passou limpa (praga Contida), somado desde
## sempre. É o relógio do espólio: só anda com a região limpa.
var clean_seconds: float = 0.0
## As obras que a região ergue junta (ver [ServerWorks]).
var works := ServerWorks.new()
var event: Event = Event.NONE
## Hora (relógio do sistema, s) em que o evento em curso acaba.
var event_until: float = 0.0
var event_progress: int = 0
## identidade -> abates no evento em curso.
var event_helpers: Dictionary = {}
## Antes desta hora nenhum evento novo começa.
var next_event_at: float = 0.0
## O último evento que acabou e como (para o aviso na tela de quem chega).
var last_event: Event = Event.NONE
var last_event_won: bool = false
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
	return RESPAWN_FACTOR[band()] * EVENT_RESPAWN[event]


## Cinzas de prêmio de um evento vencido (a Torre do Sino paga mais).
func event_prize(kind: Event) -> int:
	return roundi(EVENT_PRIZE[kind] * (WorkCatalog.BELL_PRIZE if works.is_active(WorkCatalog.BELL_TOWER) else 1.0))


## Ataduras que cada pessoa leva ao sair do Refúgio (a Fogueira Avançada dá mais).
func bandage_carry() -> int:
	return SupplyCatalog.BANDAGE_CARRY + (WorkCatalog.FIRE_BANDAGES if works.is_active(WorkCatalog.FORWARD_FIRE) else 0)


## Multiplicador das cinzas por abate (eventos pagam mais).
func ash_factor() -> float:
	return EVENT_ASHES[event]


func event_goal() -> int:
	return EVENT_GOAL[event]


## Segundos que faltam do evento em curso (0 = nenhum).
func event_left() -> float:
	return maxf(event_until - _now(), 0.0) if event != Event.NONE else 0.0


## Segundos que faltam de trava (0 = livre).
func lock_left() -> float:
	return maxf(locked_until - _now(), 0.0) if lock != Lock.NONE else 0.0


## Passa [param seconds] de relógio: a praga sobe sozinha.
func advance(seconds: float) -> void:
	var rise := RISE_PER_MINUTE * EVENT_RISE[event] * seconds / 60.0
	if works.is_active(WorkCatalog.BARRICADE):
		rise *= WorkCatalog.BARRICADE_RISE
	change(rise)
	works.advance(seconds, band())
	_tick_boss()
	if band() == Band.CONTAINED:
		clean_seconds += seconds
		dirty = true
	_tick_event()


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


## Um morador caiu. [param by]: identidade de quem deu o golpe final ("" = ninguém).
## [param faction]: de que lado ele era. Só criatura da praga baixa a
## praga; na Invasão só Saqueador conta para a meta, nos outros eventos só a praga.
func enemy_fell(is_boss: bool, by: String = "", faction: StringName = PLAGUE) -> void:
	if faction == PLAGUE:
		change(PER_BOSS if is_boss else PER_KILL)
	if event == Event.NONE or (event == Event.INVASION) != (faction != PLAGUE):
		return
	var worth := EVENT_BOSS_WORTH if is_boss else 1
	event_progress += worth
	if by != "":
		event_helpers[by] = int(event_helpers.get(by, 0)) + worth
	dirty = true
	if event_progress >= event_goal():
		_end_event(true)


func feud_kill(victim_faction: StringName) -> void:
	change(-PER_FEUD if victim_faction == PLAGUE else PER_FEUD)


func hero_fell() -> void:
	change(PER_HERO_DEATH)


func boss_fell(room_id: StringName, by: String) -> void:
	tombs[String(room_id)] = {"at": _now(), "by": by}
	dirty = true


# --- Chefe global -----------------------------------------------------------------------

## Segundos até ele ir embora (0 = dorme).
func boss_left() -> float:
	return maxf(boss_until - _now(), 0.0) if boss_awake else 0.0


func wake_boss() -> void:
	boss_awake = true
	boss_until = _now() + BOSS_STAY
	boss_health = BOSS_HEALTH
	boss_hitters = {}
	dirty = true


## Alguém o feriu: a vida que sobra e quem bateu ficam com a região.
func boss_hit(identity: String, amount: int, health_now: int) -> void:
	if not boss_awake:
		return
	boss_health = maxi(health_now, 0)
	if identity != "":
		boss_hitters[identity] = int(boss_hitters.get(identity, 0)) + amount
	dirty = true


func boss_killed(by: String) -> void:
	if not boss_awake:
		return
	var hitters := boss_hitters
	_sleep_boss()
	change(BOSS_PLAGUE)
	global_boss_fell.emit(hitters, by)


func _sleep_boss() -> void:
	boss_awake = false
	boss_hitters = {}
	next_boss_at = _now() + BOSS_GAP
	dirty = true


func _tick_boss() -> void:
	if boss_awake:
		if _now() >= boss_until:
			_sleep_boss()
	elif next_boss_at <= 0.0:
		# Servidor novo: o primeiro despertar também espera.
		next_boss_at = _now() + BOSS_GAP
		dirty = true
	elif _now() >= next_boss_at:
		wake_boss()


# --- Espólio da região limpa -----------------------------------------------------------

## Segundos de região limpa que ainda faltam para o pacote de quem começou
## a contar em [param mark] (0 = pronto para recolher).
func spoil_left(mark: float) -> float:
	return maxf(SPOIL_HOURS * 3600.0 - (clean_seconds - mark), 0.0)


# --- Eventos -------------------------------------------------------------------------

## O evento que cabe ao estado atual da praga ([constant Event.NONE] = nenhum).
func fitting_event() -> Event:
	if lock_left() > 0.0:
		return Event.NONE
	if plague <= SURGE_BELOW:
		return Event.SURGE
	if plague >= NIGHT_ABOVE:
		return Event.NIGHT
	return Event.INVASION if INVASION_READY else Event.NONE


func start_event(kind: Event) -> void:
	if kind == Event.NONE:
		return
	event = kind
	event_until = _now() + EVENT_SECONDS
	event_progress = 0
	event_helpers = {}
	dirty = true


## Fecha o evento vencido no prazo ou começa o próximo, quando é hora.
func _tick_event() -> void:
	if event != Event.NONE:
		if _now() >= event_until:
			_end_event(false)
	elif _now() >= next_event_at:
		if next_event_at <= 0.0:
			# Servidor novo: o primeiro evento também espera a folga.
			next_event_at = _now() + EVENT_GAP
			dirty = true
		else:
			start_event(fitting_event())


func _end_event(won: bool) -> void:
	var kind := event
	var helpers := event_helpers
	event = Event.NONE
	event_helpers = {}
	event_progress = 0
	last_event = kind
	last_event_won = won
	next_event_at = _now() + EVENT_GAP
	change(EVENT_WIN[kind] if won else EVENT_LOSE[kind])
	dirty = true
	event_ended.emit(kind, won, helpers)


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
		"event": int(event), "event_until": event_until, "event_progress": event_progress,
		"event_helpers": event_helpers, "next_event_at": next_event_at, "works": works.to_dict(),
		"clean_seconds": clean_seconds,
		"boss_awake": boss_awake, "boss_until": boss_until, "boss_health": boss_health,
		"boss_hitters": boss_hitters, "next_boss_at": next_boss_at,
	}))
	dirty = false
	works.dirty = false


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
	event = clampi(int(data.get("event", 0)), 0, Event.size() - 1) as Event
	event_until = float(data.get("event_until", 0.0))
	event_progress = int(data.get("event_progress", 0))
	event_helpers = data.get("event_helpers", {}) if data.get("event_helpers") is Dictionary else {}
	next_event_at = float(data.get("next_event_at", 0.0))
	boss_awake = bool(data.get("boss_awake", false))
	boss_until = float(data.get("boss_until", 0.0))
	boss_health = int(data.get("boss_health", BOSS_HEALTH))
	boss_hitters = data.get("boss_hitters", {}) if data.get("boss_hitters") is Dictionary else {}
	next_boss_at = float(data.get("next_boss_at", 0.0))
	clean_seconds = float(data.get("clean_seconds", 0.0))
	if data.get("works") is Dictionary:
		works.load_dict(data["works"])
	# O mundo não parou enquanto o servidor esteve desligado.
	advance(clampf(_now() - float(data.get("saved_at", _now())), 0.0, 86400.0 * 7.0))
