class_name DayCycle
extends RefCounted
## O relógio do mundo: dia, tarde e noite. A hora é do servidor e é a mesma
## para todos; aqui ficam a conta da hora e as cores de cada momento.
##
## Por ora o ciclo só muda o tom da tela e o céu ([DayTint]): não há
## escuridão de verdade nem regra de jogo que dependa da hora.

## Quanto dura (s) um dia inteiro do mundo. Provisório: 24 min, ou seja,
## um minuto de relógio para cada hora do mundo.
const CYCLE_SECONDS := 24.0 * 60.0
## Hora mostrada enquanto o servidor não disse a dele.
const NOON := 12.0

## Momentos do dia, em ordem de hora. Entre um e outro as cores se misturam
## aos poucos. [code]tint[/code] multiplica a cor da sala (1 = como a sala
## foi pintada); [code]top[/code] e [code]low[/code] são as cores do céu no
## alto e no horizonte, e [code]sky[/code] o quanto elas cobrem o céu
## noturno da arte (0 = só a arte, com a lua).
const MOMENTS: Array[Dictionary] = [
	{"hour": 0.0, "tint": Color(0.74, 0.84, 1.15), "top": Color(0.05, 0.07, 0.14), "low": Color(0.1, 0.16, 0.26), "sky": 0.3},
	{"hour": 4.5, "tint": Color(0.74, 0.84, 1.15), "top": Color(0.05, 0.07, 0.14), "low": Color(0.1, 0.16, 0.26), "sky": 0.3},
	{"hour": 6.0, "tint": Color(1.05, 0.9, 0.92), "top": Color(0.24, 0.24, 0.34), "low": Color(0.78, 0.5, 0.46), "sky": 0.8},
	{"hour": 8.0, "tint": Color(1.3, 1.27, 1.15), "top": Color(0.4, 0.46, 0.46), "low": Color(0.68, 0.7, 0.6), "sky": 0.88},
	{"hour": 15.0, "tint": Color(1.3, 1.27, 1.15), "top": Color(0.4, 0.46, 0.46), "low": Color(0.68, 0.7, 0.6), "sky": 0.88},
	{"hour": 17.5, "tint": Color(1.32, 1.02, 0.7), "top": Color(0.36, 0.24, 0.26), "low": Color(0.96, 0.58, 0.2), "sky": 0.88},
	{"hour": 19.0, "tint": Color(0.95, 0.78, 0.86), "top": Color(0.16, 0.12, 0.24), "low": Color(0.62, 0.3, 0.3), "sky": 0.7},
	{"hour": 20.5, "tint": Color(0.74, 0.84, 1.15), "top": Color(0.05, 0.07, 0.14), "low": Color(0.1, 0.16, 0.26), "sky": 0.3},
	{"hour": 24.0, "tint": Color(0.74, 0.84, 1.15), "top": Color(0.05, 0.07, 0.14), "low": Color(0.1, 0.16, 0.26), "sky": 0.3},
]

## Chuva: as horas do mundo em que chove (começo, fim), todo dia iguais e
## para todos, porque saem da hora do servidor. [constant RAIN_RAMP] é
## quanto (h) ela leva para engrossar e para passar. Provisório.
const RAIN_HOURS: Array[Vector2] = [Vector2(1.0, 4.0), Vector2(9.5, 12.0)]
const RAIN_RAMP := 0.4

## A hora que o servidor disse por último (-1 = ainda não disse) e quando.
static var _synced_hour: float = -1.0
static var _synced_at: int = 0


## A hora do mundo (0 a 24) num instante do relógio do servidor (s).
## [param offset] adianta o relógio (s); só os testes usam.
static func hour_at(unix_time: float, offset: float = 0.0) -> float:
	return fposmod(unix_time + offset, CYCLE_SECONDS) / CYCLE_SECONDS * 24.0


## Cliente: o servidor disse a hora. Daqui em diante ela anda sozinha.
static func sync(hour: float) -> void:
	_synced_hour = fposmod(hour, 24.0)
	_synced_at = Time.get_ticks_msec()


## Cliente: sem servidor, o relógio volta ao meio-dia.
static func forget() -> void:
	_synced_hour = -1.0


## Cliente: o servidor já disse a hora?
static func synced() -> bool:
	return _synced_hour >= 0.0


## Cliente: a hora do mundo agora.
static func hour() -> float:
	if _synced_hour < 0.0:
		return NOON
	var passed := float(Time.get_ticks_msec() - _synced_at) / 1000.0
	return fposmod(_synced_hour + passed / CYCLE_SECONDS * 24.0, 24.0)


## As cores de uma hora: um [code]Dictionary[/code] com as mesmas chaves de
## [constant MOMENTS], já misturadas entre o momento de antes e o de depois.
static func look(at_hour: float) -> Dictionary:
	var wrapped := fposmod(at_hour, 24.0)
	for index: int in range(1, MOMENTS.size()):
		var after := MOMENTS[index]
		if wrapped > float(after["hour"]):
			continue
		var before := MOMENTS[index - 1]
		var span := float(after["hour"]) - float(before["hour"])
		var weight := smoothstep(0.0, 1.0, (wrapped - float(before["hour"])) / span) if span > 0.0 else 1.0
		return {
			"tint": (before["tint"] as Color).lerp(after["tint"], weight),
			"top": (before["top"] as Color).lerp(after["top"], weight),
			"low": (before["low"] as Color).lerp(after["low"], weight),
			"sky": lerpf(before["sky"], after["sky"], weight),
		}
	return MOMENTS[0]


## Quanto chove (0 a 1) numa hora do mundo.
static func rain(at_hour: float) -> float:
	var wrapped := fposmod(at_hour, 24.0)
	for spell: Vector2 in RAIN_HOURS:
		if wrapped >= spell.x and wrapped <= spell.y:
			return clampf(minf(wrapped - spell.x, spell.y - wrapped) / RAIN_RAMP, 0.0, 1.0)
	return 0.0


## Nome do momento do dia, para avisos e testes.
static func moment_name(at_hour: float) -> String:
	var wrapped := fposmod(at_hour, 24.0)
	if wrapped < 5.0 or wrapped >= 20.0:
		return "noite"
	if wrapped < 8.0:
		return "amanhecer"
	if wrapped < 16.0:
		return "dia"
	return "tarde"
