class_name MissionWard
extends CharacterBody2D
## O que o grupo defende no final de uma missão de defesa (hoje, a pira
## dos mortos). Não anda e não revida: só apanha.
##
## Para os inimigos é um alvo como um herói ([method Enemy._nearest_target]):
## quem chega mais perto dela do que de alguém do grupo vai nela. Só a
## praga a fere; golpe de herói passa direto.
##
## No servidor é ela que vale (a vida está em [member health]). No jogo de
## cada um é só a imagem ([member cosmetic]): fogo, luz e a barra de vida,
## que o servidor diz quanto tem ([method show_health]).

signal fell

const GROUP := &"ward"
const HERO_HURTBOX_LAYER := 8
const MAX_HEALTH := 320
const CAMPFIRE := preload("res://src/world/props/campfire.tscn")
const BAR := Vector2(44.0, 4.0)
const FRAME := Color(0.04, 0.03, 0.03, 0.9)
const EMBER := Color(0.95, 0.6, 0.25)
const BLOOD := Color(0.70, 0.12, 0.10)

## Só a imagem: sem vida própria nem área de acerto (cliente).
var cosmetic: bool = false
var health: HealthComponent
## Os inimigos perguntam isto ao alvo para saber se ele está no chão.
var grounded: bool = true

## Fração de vida mostrada na barra e o clarão de quando apanha.
var _shown: float = 1.0
var _flash: float = 0.0
var _fire: Node2D


func _ready() -> void:
	collision_layer = 0
	collision_mask = 0
	health = HealthComponent.new()
	health.max_health = MAX_HEALTH
	add_child(health)
	if cosmetic:
		_fire = CAMPFIRE.instantiate() as Node2D
		_fire.scale = Vector2(1.5, 1.5)
		add_child(_fire)
		return
	Scope.join(self, GROUP)
	var hurtbox := Hurtbox.new()
	hurtbox.collision_layer = HERO_HURTBOX_LAYER
	hurtbox.collision_mask = 0
	hurtbox.health = health
	var shape := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = Vector2(34.0, 40.0)
	shape.shape = box
	shape.position = Vector2(0.0, -20.0)
	hurtbox.add_child(shape)
	add_child(hurtbox)
	health.died.connect(func() -> void: fell.emit())


## Quanto de vida resta, de 0 a 1.
func ratio() -> float:
	return float(health.current_health) / float(health.max_health)


## Cliente: o servidor disse quanta vida a pira tem (0 a 1).
func show_health(value: float) -> void:
	if value < _shown - 0.001:
		_flash = 1.0
		Sfx.play(&"hit", -10.0)
	_shown = clampf(value, 0.0, 1.0)
	if _fire != null:
		# A chama encolhe junto com a vida, e apaga de vez no zero.
		_fire.scale = Vector2.ONE * lerpf(0.6, 1.5, _shown)
		_fire.visible = _shown > 0.0


func _process(delta: float) -> void:
	if not cosmetic:
		return
	_flash = maxf(_flash - delta * 3.0, 0.0)
	queue_redraw()


func _draw() -> void:
	if not cosmetic:
		return
	var origin := Vector2(-BAR.x * 0.5, -78.0)
	draw_rect(Rect2(origin - Vector2.ONE, BAR + Vector2(2.0, 2.0)), FRAME)
	draw_rect(Rect2(origin, Vector2(BAR.x * _shown, BAR.y)), EMBER.lerp(BLOOD, _flash))
