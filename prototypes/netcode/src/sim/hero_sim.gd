class_name HeroSim
extends RefCounted
## Regras de movimento do herói: função pura (estado + botões -> estado).
##
## O MESMO código roda no servidor (que manda) e no cliente (que prevê e,
## quando o servidor discorda, refaz os passos). Nada aqui lê teclado,
## relógio ou nó da cena. Os números são os do herói do jogo.

const LEFT := 1
const RIGHT := 2
const JUMP := 4
const ATTACK := 8
const DODGE := 16

const DT := 1.0 / 60.0
const MOVE_SPEED := 105.0
const ACCELERATION := 900.0
const FRICTION := 1100.0
const AIR_CONTROL := 0.8
const JUMP_SPEED := 372.0
const GRAVITY := 980.0
const MAX_FALL := 540.0
const JUMP_CUT := 0.45
const COYOTE_TICKS := 6
const DODGE_SPEED := 190.0
const DODGE_TICKS := 13
const DODGE_COOLDOWN_TICKS := 40
const HURT_TICKS := 15
const MERCY_TICKS := 42
## Golpe: antecipação, janela em que acerta e duração total.
const ATTACK_ACTIVE_FROM := 5
const ATTACK_ACTIVE_TO := 11
const ATTACK_TICKS := 20
const ATTACK_REACH := 40.0
const ATTACK_DAMAGE := 20


static func step(s: HeroState, buttons: int) -> void:
	var pressed := buttons & ~s.prev_buttons
	var released := s.prev_buttons & ~buttons
	s.prev_buttons = buttons
	s.dodge_cd = maxi(s.dodge_cd - 1, 0)
	s.mercy = maxi(s.mercy - 1, 0)
	var dir := int(buttons & RIGHT != 0) - int(buttons & LEFT != 0)
	var grip := 1.0 if s.on_floor else AIR_CONTROL

	match s.state:
		HeroState.DEAD:
			s.timer = mini(s.timer + 1, 250)
			s.vel.x = 0.0
		HeroState.HURT:
			s.timer += 1
			if s.on_floor:
				s.vel.x = move_toward(s.vel.x, 0.0, FRICTION * DT)
			if s.timer >= HURT_TICKS:
				_enter(s, HeroState.FREE)
		HeroState.DODGE:
			s.timer += 1
			s.vel.x = s.facing * DODGE_SPEED
			if s.timer >= DODGE_TICKS:
				s.vel.x = s.facing * MOVE_SPEED * 0.5
				_enter(s, HeroState.FREE)
		HeroState.ATTACK:
			s.timer += 1
			if s.on_floor:
				s.vel.x = move_toward(s.vel.x, 0.0, FRICTION * DT)
			if s.timer >= ATTACK_TICKS:
				_enter(s, HeroState.FREE)
		_:
			if dir != 0:
				s.facing = dir
			var rate := (ACCELERATION if dir != 0 else FRICTION) * grip
			s.vel.x = move_toward(s.vel.x, dir * MOVE_SPEED, rate * DT)
			if pressed & JUMP and (s.on_floor or s.coyote > 0):
				s.vel.y = -JUMP_SPEED
				s.on_floor = false
				s.coyote = 0
			elif released & JUMP and s.vel.y < 0.0:
				s.vel.y *= JUMP_CUT
			if pressed & DODGE and s.dodge_cd == 0:
				s.dodge_cd = DODGE_COOLDOWN_TICKS
				_enter(s, HeroState.DODGE)
			elif pressed & ATTACK:
				_enter(s, HeroState.ATTACK)

	if not s.on_floor:
		s.vel.y = minf(s.vel.y + GRAVITY * DT, MAX_FALL)
	var from_y := s.pos.y
	s.pos += s.vel * DT
	if s.pos.x < Level.WALL or s.pos.x > Level.WIDTH - Level.WALL:
		s.pos.x = clampf(s.pos.x, Level.WALL, Level.WIDTH - Level.WALL)
		s.vel.x = 0.0
	s.on_floor = false
	if s.vel.y >= 0.0:
		var top := Level.landing(s.pos.x, from_y, s.pos.y)
		if top != INF:
			s.pos.y = top
			s.vel.y = 0.0
			s.on_floor = true
	if s.on_floor:
		s.coyote = COYOTE_TICKS
	else:
		s.coyote = maxi(s.coyote - 1, 0)


## O golpe está na janela em que acerta.
static func attack_active(s: HeroState) -> bool:
	return s.state == HeroState.ATTACK and s.timer >= ATTACK_ACTIVE_FROM and s.timer < ATTACK_ACTIVE_TO


## Só o servidor chama: aplica um golpe recebido.
static func hurt(s: HeroState, damage: int, dir: int) -> void:
	s.hp -= damage
	if s.hp <= 0:
		s.hp = 0
		s.vel = Vector2.ZERO
		_enter(s, HeroState.DEAD)
		return
	s.vel = Vector2(dir * 110.0, -120.0)
	s.on_floor = false
	s.mercy = MERCY_TICKS
	_enter(s, HeroState.HURT)


static func _enter(s: HeroState, state: int) -> void:
	s.state = state
	s.timer = 0
