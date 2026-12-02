class_name HeroState
extends RefCounted
## Tudo que define um herói num instante. Precisa caber num pacote e ser
## copiável: é o que o servidor manda e o que o cliente rebobina.
##
## Tempos são contados em passos de física (inteiros), nunca em segundos:
## assim servidor e cliente chegam ao mesmo resultado.

enum { FREE, ATTACK, DODGE, HURT, DEAD }

var pos := Vector2(100.0, Level.FLOOR)
var vel := Vector2.ZERO
var facing: int = 1
var state: int = FREE
## Passos desde que entrou no estado atual.
var timer: int = 0
var on_floor: bool = true
var coyote: int = 0
var dodge_cd: int = 0
## Passos de invulnerabilidade depois de apanhar.
var mercy: int = 0
var hp: int = 100
var prev_buttons: int = 0


func copy() -> HeroState:
	var other := HeroState.new()
	other.pos = pos
	other.vel = vel
	other.facing = facing
	other.state = state
	other.timer = timer
	other.on_floor = on_floor
	other.coyote = coyote
	other.dodge_cd = dodge_cd
	other.mercy = mercy
	other.hp = hp
	other.prev_buttons = prev_buttons
	return other


func invulnerable() -> bool:
	return state == DODGE or state == DEAD or mercy > 0


func write(buffer: StreamPeerBuffer) -> void:
	buffer.put_float(pos.x)
	buffer.put_float(pos.y)
	buffer.put_float(vel.x)
	buffer.put_float(vel.y)
	buffer.put_8(facing)
	buffer.put_u8(state)
	buffer.put_u8(timer)
	buffer.put_u8(1 if on_floor else 0)
	buffer.put_u8(coyote)
	buffer.put_u8(dodge_cd)
	buffer.put_u8(mercy)
	buffer.put_u8(maxi(hp, 0))
	buffer.put_u8(prev_buttons)


static func read(buffer: StreamPeerBuffer) -> HeroState:
	var s := HeroState.new()
	s.pos.x = buffer.get_float()
	s.pos.y = buffer.get_float()
	s.vel.x = buffer.get_float()
	s.vel.y = buffer.get_float()
	s.facing = buffer.get_8()
	s.state = buffer.get_u8()
	s.timer = buffer.get_u8()
	s.on_floor = buffer.get_u8() == 1
	s.coyote = buffer.get_u8()
	s.dodge_cd = buffer.get_u8()
	s.mercy = buffer.get_u8()
	s.hp = buffer.get_u8()
	s.prev_buttons = buffer.get_u8()
	return s
