class_name Affliction
extends Node
## Mal que corrói a vida aos poucos: sangramento ou queimadura.
##
## Vive como filho do alvo. Reaplicar renova o tempo e soma uma pilha (até o
## limite do tipo); cada pilha soma o dano do pulso. Sangramento é fraco e
## acumula (premia quem bate rápido); queimadura é forte e não acumula
## (premia quem espalha). O dano chega ao
## [HealthComponent] com este nó como fonte, e quem apanha sabe por isso que
## não deve cambalear.

const TICK := 0.5
## tipo -> { dano por pulso e pilha, pulsos, pilhas no máximo, cor do número }
const KINDS := {
	&"bleed": {"damage": 1, "ticks": 6, "stacks": 3, "color": Color(0.85, 0.12, 0.14)},
	&"burn": {"damage": 2, "ticks": 6, "stacks": 1, "color": Color(1.0, 0.55, 0.15)},
}

var kind: StringName
var stacks: int = 1

var _health: HealthComponent
var _ticks_left: int = 0
var _wait: float = TICK


## Põe (ou renova) o mal [param affliction_kind] em [param victim].
static func apply(victim: Node, health: HealthComponent, affliction_kind: StringName) -> void:
	if not KINDS.has(affliction_kind) or health == null or health.is_dead:
		return
	var node_name := "Affliction_%s" % affliction_kind
	var existing := victim.get_node_or_null(node_name) as Affliction
	if existing == null:
		existing = Affliction.new()
		existing.name = node_name
		existing.kind = affliction_kind
		existing.stacks = 0
		existing._health = health
		victim.add_child(existing)
	existing.stacks = mini(existing.stacks + 1, int(KINDS[affliction_kind]["stacks"]))
	existing._ticks_left = int(KINDS[affliction_kind]["ticks"])
	if affliction_kind == &"burn" and victim is Node2D:
		# Queimando de verdade: o corpo pega fogo enquanto durar.
		BurningFx.kindle(victim as Node2D, TICK * existing._ticks_left)


func color() -> Color:
	return KINDS[kind]["color"]


func _physics_process(delta: float) -> void:
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = TICK
	_ticks_left -= 1
	if not _health.is_dead:
		_health.take_damage(int(KINDS[kind]["damage"]) * stacks, self)
		var at := (get_parent() as Node2D).global_position + Vector2(0, -14)
		if kind == &"burn":
			Vfx.embers(at, 2)
		else:
			Vfx.blood(at, Vector2.DOWN, 2)
	if _ticks_left <= 0 or _health.is_dead:
		queue_free()
