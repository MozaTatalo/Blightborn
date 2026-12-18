class_name ComboCounter
extends Control
## Contador de combo do Pátio de Treino, no estilo dos jogos de luta.
##
## Conta os acertos seguidos num alvo ([member target]) enquanto ele está
## "preso" no combo: tonto, derrubado no ar ou nas mãos de um golpe. Quando
## ele volta a ficar de pé (ou cai e levanta), o combo fecha: o número fica
## parado um instante e some. Mostra também o dano somado e o peso no ar
## (quanto falta para o limite de golpes no ar estourar).
##
## Ver docs/04_Sistemas/Combate Aereo.md.

## Estados do alvo em que o combo continua valendo.
const HELD_STATES: Array[StringName] = [&"Stagger", &"Knockdown", &"Held"]
## Tempo (s) que o número fica na tela depois que o combo fecha.
const LINGER := 1.6
## Folga (s) entre um acerto e o alvo entrar no estado do golpe.
const GRACE := 0.12
const TEXT := Color(0.96, 0.90, 0.74)
const HOT := Color(1.0, 0.62, 0.22)
const SHADOW := Color(0, 0, 0, 0.85)
const BAR_BACK := Color(0.08, 0.07, 0.07, 0.8)
const BAR_FILL := Color(0.86, 0.36, 0.22)

## O inimigo que está apanhando (o sparring do treino).
var target: Enemy

var _hits: int = 0
var _damage: int = 0
var _best: int = 0
var _alive: bool = false
var _since_hit: float = 0.0
var _linger: float = 0.0
var _pulse: float = 0.0
var _font: Font


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_font = ThemeDB.fallback_font


func watch(enemy: Enemy) -> void:
	target = enemy
	enemy.health.damaged.connect(_on_damaged)


func _process(delta: float) -> void:
	_pulse = maxf(_pulse - delta * 4.0, 0.0)
	if _alive:
		_since_hit += delta
		if _since_hit > GRACE and not _held():
			_alive = false
			_linger = LINGER
	elif _linger > 0.0:
		_linger -= delta
	queue_redraw()


func _held() -> bool:
	if not is_instance_valid(target) or target.state_machine == null:
		return false
	var state := target.state_machine.get_current_state_name()
	if state == &"Knockdown":
		# Caído no chão o combo acabou (não dá para levantar de novo).
		return target.state_machine.current_state.call(&"is_airborne")
	return state in HELD_STATES


func _on_damaged(amount: int, source: Node) -> void:
	if source is Affliction:
		return
	if not _alive:
		_hits = 0
		_damage = 0
	_alive = true
	_since_hit = 0.0
	_hits += 1
	_damage += amount
	_best = maxi(_best, _hits)
	_pulse = 1.0


func _draw() -> void:
	var fade := 1.0 if _alive else clampf(_linger / 0.5, 0.0, 1.0)
	var origin := Vector2(size.x * 0.06, size.y * 0.34)
	if _best > 0:
		_text(origin + Vector2(0, -26), "melhor combo: %d" % _best, 8, Color(TEXT, 0.55))
	if fade <= 0.0 or _hits < 2:
		return
	var grow := 1.0 + 0.35 * _pulse
	var big := int(round(22 * grow))
	var color := HOT if _hits >= 10 else TEXT
	_text(origin, "%d" % _hits, big, Color(color, fade))
	_text(origin + Vector2(big * 0.65 * str(_hits).length() + 6, 0), "GOLPES", 10, Color(color, fade))
	_text(origin + Vector2(0, 14), "%d de dano" % _damage, 9, Color(TEXT, 0.8 * fade))
	if is_instance_valid(target) and target.air_limit > 0.0:
		# Peso no ar: quanto do limite de golpes no ar já foi gasto.
		var share := clampf(target.air_load / target.air_limit, 0.0, 1.0)
		var bar := Rect2(origin + Vector2(0, 22), Vector2(70, 4))
		draw_rect(bar, Color(BAR_BACK, fade * BAR_BACK.a))
		draw_rect(Rect2(bar.position, Vector2(bar.size.x * share, bar.size.y)), Color(BAR_FILL, fade))
		_text(origin + Vector2(76, 26), "peso no ar", 7, Color(TEXT, 0.6 * fade))


func _text(at: Vector2, text: String, font_size: int, color: Color) -> void:
	draw_string(_font, at + Vector2.ONE, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color(SHADOW, SHADOW.a * color.a))
	draw_string(_font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)
