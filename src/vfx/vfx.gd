extends Node
## Autoload [code]Vfx[/code]: fábrica de efeitos visuais de combate.
##
## Atores pedem efeitos por aqui e não sabem como eles são feitos. Os efeitos
## entram no nó do grupo "vfx_layer" (acima dos atores) e as manchas no nó do
## grupo "ground_decals" (no chão). Sem esses nós na cena, nada quebra.

const BLOOD := Color(0.42, 0.04, 0.05)
const ROT_BLOOD := Color(0.20, 0.24, 0.08)
const SPARK := Color(1.0, 0.86, 0.55)
const DUST := Color(0.42, 0.38, 0.34, 0.7)
const EMBER := Color(1.0, 0.55, 0.15)
const SPORE := Color(0.72, 0.85, 0.3)


## Faíscas de impacto, na direção do golpe.
func sparks(at: Vector2, direction: Vector2, count: int = 6) -> void:
	var burst := _burst(at)
	if burst == null:
		return
	burst.unshaded = true
	burst.emit(count, SPARK, direction, 0.9, Vector2(60, 150), Vector2(20, 70), 260.0, Vector2(0.12, 0.25))


## Jorro de sangue; as gotas mancham o chão ao cair.
func blood(at: Vector2, direction: Vector2, count: int = 8, color: Color = BLOOD) -> void:
	var burst := _burst(at)
	if burst == null:
		return
	burst.stain_color = color
	burst.emit(count, color, direction, 0.7, Vector2(30, 110), Vector2(30, 90), 320.0, Vector2(0.4, 0.8))


## Poeira baixa (passos, esquiva, surgimento de inimigo).
func dust(at: Vector2, count: int = 3) -> void:
	var burst := _burst(at, false)
	if burst == null:
		return
	burst.emit(count, DUST, Vector2.ZERO, PI, Vector2(6, 22), Vector2(4, 14), 20.0, Vector2(0.25, 0.5))


## Brasas subindo (fogo).
func embers(at: Vector2, count: int = 1) -> void:
	var burst := _burst(at)
	if burst == null:
		return
	burst.unshaded = true
	burst.emit(count, EMBER, Vector2.ZERO, PI, Vector2(2, 10), Vector2(18, 40), -8.0, Vector2(0.6, 1.3))


## Esporos da praga flutuando para cima (passagens e tumores).
func spores(at: Vector2, count: int = 1) -> void:
	var burst := _burst(at)
	if burst == null:
		return
	burst.unshaded = true
	burst.emit(count, SPORE, Vector2.ZERO, PI, Vector2(2, 8), Vector2(8, 22), -4.0, Vector2(0.9, 1.8))


## Anel que se expande no chão (esquiva perfeita, surgimento).
func ring(at: Vector2, color: Color, radius: float = 22.0) -> void:
	var layer := _layer(&"vfx_layer")
	if layer == null:
		return
	var node := GroundRing.new()
	node.color = color
	node.max_radius = radius
	layer.add_child(node)
	node.global_position = at


## Efeito de habilidade em visão lateral (ver [SkillFx]). [param kind]:
## [code]slash[/code], [code]rising[/code], [code]cleave[/code], [code]moon[/code],
## [code]quake[/code], [code]pyre[/code], [code]scar[/code], [code]fire_moon[/code],
## [code]eruption[/code], [code]inferno[/code], as versões em chamas
## [code]fire_slash[/code], [code]fire_rising[/code], [code]fire_cleave[/code],
## [code]fire_scar[/code] e [code]fire_trail[/code], ou [code]none[/code].
## [param side] é +1 (direita) ou -1. [param time] > 0 troca a duração.
func skill(kind: StringName, at: Vector2, side: float, color: Color, radius: float, distance: float = 0.0,
		heavy: bool = false, time: float = 0.0) -> void:
	var nodes: Array[SkillFx] = []
	match kind:
		&"slash", &"rising":
			var slash := SlashFx.new()
			slash.downward = kind == &"slash"
			nodes.append(slash)
		&"cleave":
			var cut := SlashFx.new()
			cut.cleave = true
			var crack := QuakeFx.new()
			crack.both_sides = false
			nodes.append(cut)
			nodes.append(crack)
		&"fire_slash", &"fire_rising":
			color = PyreFx.FLAME
			var flame_cut := FlameSlashFx.new()
			flame_cut.downward = kind == &"fire_slash"
			nodes.append(flame_cut)
		&"fire_cleave":
			color = PyreFx.FLAME
			var flame_cleave := FlameSlashFx.new()
			flame_cleave.cleave = true
			var scorch := QuakeFx.new()
			scorch.both_sides = false
			nodes.append(flame_cleave)
			nodes.append(scorch)
		&"fire_scar":
			color = PyreFx.FLAME
			var ember_scar := ScarFx.new()
			ember_scar.fire = true
			nodes.append(ember_scar)
		&"moon":
			nodes.append(MoonFx.new())
		&"fire_moon":
			color = PyreFx.FLAME
			var blaze_ring := MoonFx.new()
			blaze_ring.fire = true
			nodes.append(blaze_ring)
		&"fire_trail":
			# Chamas baixas no chão: o rastro que um giro em fogo deixa.
			var low := PyreFx.new()
			low.tall = 0.5
			low.light_energy = 1.2
			nodes.append(low)
		&"quake":
			nodes.append(QuakeFx.new())
		&"pyre":
			nodes.append(PyreFx.new())
		&"scar":
			nodes.append(ScarFx.new())
		&"eruption":
			# Coluna estreita e alta no ponto do impacto, com o chão rachando.
			var column := PyreFx.new()
			column.tall = 3.2
			_skill_fx(column, at, side, color, radius * 0.4, distance, heavy, time)
			nodes.append(QuakeFx.new())
		&"inferno":
			var blaze := PyreFx.new()
			blaze.tall = 2.3
			blaze.screen_flash = true
			blaze.duration = 1.3
			nodes.append(blaze)
			nodes.append(QuakeFx.new())
	for node: SkillFx in nodes:
		_skill_fx(node, at, side, color, radius, distance, heavy, time)


## Fagulhas puxadas para o herói durante [param time] segundos de carga.
func charge(at: Vector2, color: Color, time: float, radius: float = 46.0) -> void:
	_skill_fx(ChargeFx.new(), at, 1.0, color, radius, 0.0, false, time)


## Escurece o cenário atrás de [param actor] por [param hold] segundos.
func dim(actor: Node2D, strength: float, hold: float) -> void:
	var actors := actor.get_parent()
	if actors == null or actors.get_parent() == null:
		return
	var node := StageDim.new()
	node.strength = strength
	node.hold = hold
	actors.get_parent().add_child(node)
	actors.get_parent().move_child(node, actors.get_index())


## Concentração no começo de uma habilidade de degrau [param tier].
func cast(at: Vector2, color: Color, tier: int) -> void:
	var node := CastFx.new()
	node.tier = tier
	_skill_fx(node, at, 1.0, color, 12.0 + 3.0 * tier, 0.0, tier >= 3)


func _skill_fx(node: SkillFx, at: Vector2, side: float, color: Color, radius: float, distance: float,
		heavy: bool, time: float = 0.0) -> void:
	var layer := _layer(&"vfx_layer")
	if layer == null:
		node.free()
		return
	node.color = color
	node.radius = radius
	node.distance = distance
	node.heavy = heavy
	node.side = side
	if time > 0.0:
		node.duration = time
	layer.add_child(node)
	node.global_position = at


## Estilhaços de luz na cor [param color] (habilidades).
func shards(at: Vector2, color: Color, count: int = 8) -> void:
	var burst := _burst(at)
	if burst == null:
		return
	burst.unshaded = true
	burst.emit(count, color, Vector2.ZERO, PI, Vector2(40, 130), Vector2(30, 90), 240.0, Vector2(0.2, 0.45))


## Número de dano flutuante.
func damage_number(at: Vector2, amount: int, color: Color, big: bool = false) -> void:
	var layer := _layer(&"vfx_layer")
	if layer == null:
		return
	var number := DamageNumber.new()
	number.amount = amount
	number.color = color
	number.big = big
	layer.add_child(number)
	number.global_position = at + Vector2(randf_range(-4.0, 4.0), 0.0)


## Mancha permanente no chão.
func stain(at: Vector2, radius: float, color: Color = BLOOD) -> void:
	var decals := _layer(&"ground_decals") as GroundDecals
	if decals:
		decals.add_stain(at, radius, color)


func _burst(at: Vector2, above_actors: bool = true) -> ParticleBurst:
	var layer := _layer(&"vfx_layer" if above_actors else &"ground_decals")
	if layer == null:
		return null
	var burst := ParticleBurst.new()
	layer.add_child(burst)
	burst.global_position = at
	return burst


func _layer(group: StringName) -> Node:
	return get_tree().get_first_node_in_group(group)
