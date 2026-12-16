class_name NooseRope
extends Node2D
## A corda do Enforcar (fase 2 do Carrasco): do punho erguido dele até o
## pescoço de quem está pendurado ([HangedState]). Nasce com as animações
## "hoist", "hoist_hold" e "yank" ([method Enemy.play_animation]), no jogo
## local e no boneco do cliente, e some quando elas acabam.
##
## No lado que manda (servidor ou jogo sem rede) a corda também APANHA: um
## [Hurtbox] ao longo dela recebe os golpes dos companheiros, e cada golpe
## conta [constant HangedState.HELP_CUTS] cortes. A conta é do enforcado.
##
## Quando o enforcado sai da corda sem o tranco, ela arrebentou: os fios
## voam e sobra um toco pendurado do punho até a animação acabar.

## Onde o enforcado fica, à frente dos pés dele (px).
const HANG_X := 81.0
## Punho erguido, relativo aos pés, olhando para a direita: quadro a quadro
## da subida (hoist) e o da espera (hoist_hold).
const FIST_RISE: Array[Vector2] = [Vector2(82, -100), Vector2(82, -114)]
const FIST_HOLD := Vector2(81, -112)
## Quadro (s) da animação "hoist".
const RISE_FRAME := 0.125
const ROPE := Color(0.45, 0.32, 0.22)
const ROPE_DARK := Color(0.27, 0.18, 0.13)
const OUTLINE := Color(0.09, 0.07, 0.07)
## Largura (px) da área da corda que apanha.
const HIT_WIDTH := 22.0
## Toco que sobra no punho depois de arrebentar.
const STUB := 16.0

var _enemy: Enemy
var _victim: Hero
var _age: float = 0.0
var _snapped: bool = false
var _hurtbox: Hurtbox
var _shape: CollisionShape2D


static func attach(to: Enemy) -> NooseRope:
	var rope := NooseRope.new()
	rope.name = "NooseRope"
	rope._enemy = to
	rope.z_index = 2
	to.add_child(rope)
	if not to.puppet:
		rope._make_hurtbox()
	return rope


func _make_hurtbox() -> void:
	_hurtbox = Hurtbox.new()
	_hurtbox.name = "RopeHurtbox"
	_hurtbox.collision_layer = Enemy.ENEMY_HURTBOX_LAYER
	_hurtbox.collision_mask = 0
	_shape = CollisionShape2D.new()
	_shape.shape = RectangleShape2D.new()
	_hurtbox.add_child(_shape)
	add_child(_hurtbox)
	_hurtbox.owner = _enemy
	_hurtbox.hit_received.connect(_on_rope_hit)


func _physics_process(delta: float) -> void:
	if not is_instance_valid(_enemy) or not _enemy.is_hoisting() or _enemy.health.is_dead:
		queue_free()
		return
	_age += delta
	if _victim == null and not _snapped:
		_victim = _find_victim()
	elif _victim != null and (not is_instance_valid(_victim) or not _victim.is_hanged()):
		# Saiu da corda. Sem o tranco, foi a corda que arrebentou.
		var yanked := _enemy.animation_now == &"yank"
		if not yanked and is_instance_valid(_victim):
			Vfx.rope_snap(_cut_point(), _side(), true)
		_victim = null
		_snapped = not yanked
	_place_hurtbox()
	queue_redraw()


func _find_victim() -> Hero:
	var best: Hero = null
	var best_gap := 120.0
	for node: Node in Scope.nodes(_enemy, &"hero"):
		var hero := node as Hero
		if hero == null or not hero.is_hanged():
			continue
		var gap := absf(hero.global_position.x - _enemy.global_position.x)
		if gap < best_gap:
			best = hero
			best_gap = gap
	return best


func _side() -> float:
	return -1.0 if _enemy.facing.x < 0.0 else 1.0


## Punho dele agora (local).
func _fist() -> Vector2:
	var fist := FIST_HOLD
	if _enemy.animation_now == &"hoist":
		var index := clampi(int(_age / RISE_FRAME), 0, FIST_RISE.size() - 1)
		fist = FIST_RISE[index]
	return Vector2(fist.x * _side(), fist.y)


## Pescoço do enforcado (local).
func _neck() -> Vector2:
	return to_local(_victim.drawn_position() + Vector2(0.0, -HangedState.NECK_HEIGHT - HangedState.ROPE_STUB))


func _cut_point() -> Vector2:
	if _victim == null or not is_instance_valid(_victim):
		return to_global(_fist())
	return to_global(_fist().lerp(_neck(), 0.5))


func _place_hurtbox() -> void:
	if _hurtbox == null:
		return
	var holding := _victim != null and is_instance_valid(_victim)
	_hurtbox.monitorable = holding
	if not holding:
		return
	var from := _fist()
	var to := _neck()
	var rect := _shape.shape as RectangleShape2D
	rect.size = Vector2(HIT_WIDTH, maxf(from.distance_to(to), 8.0))
	_shape.position = (from + to) * 0.5
	_shape.rotation = (to - from).angle() - PI * 0.5


func _on_rope_hit(hitbox: Hitbox) -> void:
	var victim := _enemy.noose_victim
	if victim == null or hitbox.get_attacker() == victim:
		return
	if victim.state_machine.get_current_state_name() != &"Hanged":
		return
	Vfx.rope_snap(hitbox.global_position, _side())
	(victim.state_machine.current_state as HangedState).help()


func _draw() -> void:
	var from := _fist()
	var to: Vector2
	if _victim != null and is_instance_valid(_victim):
		to = _neck()
	elif _snapped:
		to = from + Vector2(2.0 * _side(), STUB)
	else:
		return
	var along := to - from
	var total := along.length()
	if total < 2.0:
		return
	var step := along / total
	# Igual à corda do laço: contorno escuro e fios claros e escuros alternados.
	draw_line(from.round(), to.round(), OUTLINE, 4.0)
	var walked := 0.0
	var light := true
	while walked < total:
		var piece := minf(4.0, total - walked)
		draw_line((from + step * walked).round(), (from + step * (walked + piece)).round(), ROPE if light else ROPE_DARK, 2.0)
		walked += piece
		light = not light
