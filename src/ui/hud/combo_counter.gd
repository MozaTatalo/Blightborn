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
## Dá também uma NOTA ao combo (C, B, A, S): cada acerto vale 1 ponto e cada
## golpe DIFERENTE usado vale [constant VARIETY] pontos, então misturar fraco,
## forte, ar e habilidade sobe a nota mais rápido do que repetir o mesmo golpe.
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
## Pontos por golpe diferente usado no combo (a variedade pesa mais que a repetição).
const VARIETY := 2
## Notas: pontos mínimos, letra e cor, da maior para a menor. Números provisórios.
const GRADES: Array[Dictionary] = [
	{"points": 34, "letter": "S", "color": Color(1.0, 0.42, 0.16)},
	{"points": 24, "letter": "A", "color": Color(1.0, 0.80, 0.30)},
	{"points": 14, "letter": "B", "color": Color(0.62, 0.80, 0.96)},
	{"points": 6, "letter": "C", "color": Color(0.78, 0.76, 0.70)},
]

## O inimigo que está apanhando (o sparring do treino).
var target: Enemy
## O herói que bate: com ele, a nota mostrada é a do combo DELE
## ([member Hero.combo_meter]), que é a que o Fecho (Sete Covas) lê.
var hero: Hero

var _hits: int = 0
var _damage: int = 0
var _best: int = 0
## Golpes diferentes já usados neste combo (ids de [AttackData] e habilidades).
var _moves: Array[StringName] = []
var _best_grade: String = ""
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
		_moves.clear()
	_alive = true
	_since_hit = 0.0
	_hits += 1
	_damage += amount
	_best = maxi(_best, _hits)
	_pulse = 1.0
	var move := _move_of(source)
	if move != &"" and not move in _moves:
		_moves.append(move)
	var grade := _grade()
	if not grade.is_empty() and (_best_grade == "" or _rank(grade["letter"]) < _rank(_best_grade)):
		_best_grade = grade["letter"]


## Pontos do combo em curso: acertos + variedade.
func points() -> int:
	return _hits + VARIETY * _moves.size()


## A nota do combo em curso ([constant GRADES]), ou vazio se ainda não tem.
func _grade() -> Dictionary:
	var total := points()
	if hero != null and hero.combo_meter.connected():
		total = hero.combo_meter.points()
	for grade: Dictionary in GRADES:
		if total >= int(grade["points"]):
			return grade
	return {}


## Posição da letra em [constant GRADES] (0 = S).
func _rank(letter: String) -> int:
	for index: int in GRADES.size():
		if GRADES[index]["letter"] == letter:
			return index
	return GRADES.size()


## O golpe que causou o dano: o golpe (ou batida de habilidade) em curso de
## quem bateu. [param source] é o herói ou algo dele (acerto, projétil).
func _move_of(source: Node) -> StringName:
	var hero := source as Hero
	if hero == null and source != null:
		hero = source.owner as Hero
	if hero == null:
		hero = get_tree().get_first_node_in_group(&"hero") as Hero
	if hero == null or hero.current_attack == null:
		return &""
	return hero.current_attack.id


func _draw() -> void:
	var fade := 1.0 if _alive else clampf(_linger / 0.5, 0.0, 1.0)
	var origin := Vector2(size.x * 0.06, size.y * 0.34)
	if _best > 0:
		var best := "melhor combo: %d" % _best
		if _best_grade != "":
			best += "  (nota %s)" % _best_grade
		_text(origin + Vector2(0, -26), best, 8, Color(TEXT, 0.55))
	if fade <= 0.0 or _hits < 2:
		return
	var grow := 1.0 + 0.35 * _pulse
	var big := int(round(22 * grow))
	var color := HOT if _hits >= 10 else TEXT
	_text(origin, "%d" % _hits, big, Color(color, fade))
	_text(origin + Vector2(big * 0.65 * str(_hits).length() + 6, 0), "GOLPES", 10, Color(color, fade))
	_text(origin + Vector2(0, 14), "%d de dano  ·  %d golpes diferentes" % [_damage, _moves.size()], 9, Color(TEXT, 0.8 * fade))
	var grade := _grade()
	if not grade.is_empty():
		# A letra da nota, grande, à direita do contador; pulsa a cada acerto.
		var letter_size := int(round(34 * (1.0 + 0.25 * _pulse)))
		_text(origin + Vector2(132, 6), grade["letter"], letter_size, Color(grade["color"], fade))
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
