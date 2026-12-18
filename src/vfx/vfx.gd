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
const ROPE_FIBER := Color(0.55, 0.40, 0.27)


## Faíscas de impacto, na direção do golpe: o clarão do PixelLab (hit_spark)
## e umas poucas fagulhas soltas por cima.
func sparks(at: Vector2, direction: Vector2, count: int = 6) -> void:
	sheet(&"hit_spark", at, _facing(direction))
	var burst := _burst(at)
	if burst == null:
		return
	burst.unshaded = true
	burst.emit(maxi(count / 2, 1), SPARK, direction, 0.9, Vector2(60, 150), Vector2(20, 70), 260.0, Vector2(0.12, 0.25))


## Jorro de sangue; as gotas mancham o chão ao cair. Leva o respingo do
## PixelLab (blood_splash, ou blood_splash_rot no sangue verde da praga) e
## menos gotas soltas.
func blood(at: Vector2, direction: Vector2, count: int = 8, color: Color = BLOOD) -> void:
	if count >= 4 and color.a > 0.9:
		# Sangue que puxa para o verde é o podre da praga; o resto, vermelho.
		var rot := color.g > color.r
		sheet(&"blood_splash_rot" if rot else &"blood_splash", at, _facing(direction))
		count = maxi(count / 2, 2)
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


## Fios de corda arrebentando (o laço do Carrasco cortado). [param big]: a
## corda partiu de vez; senão é só um corte nos fios.
func rope_snap(at: Vector2, side: float = 1.0, big: bool = false) -> void:
	sheet(&"rope_fray", at, side)
	if big:
		# Partiu de vez: fios para os dois lados, um pouco abaixo.
		sheet(&"rope_fray", at + Vector2(0.0, 6.0), -side, Vector2.ZERO, 0.05)
	var burst := _burst(at)
	if burst == null:
		return
	burst.emit(6 if big else 3, ROPE_FIBER, Vector2.UP, PI, Vector2(30, 90), Vector2(10, 40), 260.0, Vector2(0.3, 0.6))


## Brasas subindo (fogo). [param element]: brasas de um herói levam a cor
## do elemento dele (ver [ElementPalette]); vazio = fogo do cenário.
func embers(at: Vector2, count: int = 1, element: StringName = &"") -> void:
	var burst := _burst(at)
	if burst == null:
		return
	burst.unshaded = true
	if element != &"" and ElementPalette.is_smooth():
		# Brasa lisa: ponto fofo em cinza que a rampa do elemento pinta.
		burst.soft(ElementPalette.material(element, false, &"smooth"))
		burst.emit(count, Color(0.95, 0.95, 0.95), Vector2.ZERO, PI, Vector2(2, 10), Vector2(18, 40), -8.0, Vector2(0.6, 1.3))
		return
	burst.emit(count, ElementPalette.spark(element, EMBER) if element != &"" else EMBER, Vector2.ZERO, PI, Vector2(2, 10), Vector2(18, 40), -8.0, Vector2(0.6, 1.3))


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
## [param element] pinta o efeito pela cor do elemento (ver [ElementPalette]);
## vazio = o natural do efeito (os de fogo pintam como [code]fire[/code]).
func skill(kind: StringName, at: Vector2, side: float, color: Color, radius: float, distance: float = 0.0,
		heavy: bool = false, time: float = 0.0, element: StringName = &"") -> void:
	_tone = element if element != &"" else (&"fire" if is_fire(kind) else &"")
	_skill(kind, at, side, color, radius, distance, heavy, time)
	_tone = &""


## Efeito [param kind] é de fogo (do elemento do Aurélio)?
static func is_fire(kind: StringName) -> bool:
	return String(kind).begins_with("fire_") or kind in FIRE_KINDS


## Efeitos de fogo que não começam com "fire_".
const FIRE_KINDS: Array[StringName] = [&"pyre", &"eruption", &"inferno", &"gold_pyre", &"gold_inferno"]

## Elemento do [method skill] em andamento: todo nó que ele cria leva essa
## pintura (ver [method _skill_fx]).
var _tone: StringName = &""


func _skill(kind: StringName, at: Vector2, side: float, color: Color, radius: float, distance: float,
		heavy: bool, time: float) -> void:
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
			if ElementPalette.is_smooth():
				nodes.append(_smooth_cut(kind == &"fire_slash", radius, distance, false))
			else:
				var flame_cut := FlameSlashFx.new()
				flame_cut.downward = kind == &"fire_slash"
				nodes.append(flame_cut)
			# O caminho do corte fica ardendo um pouco depois que a lâmina passa.
			fire_lick(at, side, FlameSlashFx.burn_path(radius, distance, false), 0.8, 0.0, false, 0.12)
		&"fire_cleave":
			color = PyreFx.FLAME
			var scorch := QuakeFx.new()
			scorch.both_sides = false
			if ElementPalette.is_smooth():
				nodes.append(_smooth_cut(true, radius, distance, true))
			else:
				var flame_cleave := FlameSlashFx.new()
				flame_cleave.cleave = true
				nodes.append(flame_cleave)
			nodes.append(scorch)
			# Corte pesado: o arco fica ardendo e o chão onde bateu pega fogo.
			fire_lick(at, side, FlameSlashFx.burn_path(radius, distance, true), 0.9, 0.0, false, 0.14)
			fire_lick(at, side, FireLickFx.ground_line(distance - radius * 0.6, distance + radius * 0.9, 10.0),
				1.9, 0.5, true, 0.10)
		&"fire_scar":
			color = PyreFx.FLAME
			var ember_scar := ScarFx.new()
			ember_scar.fire = true
			nodes.append(ember_scar)
		&"moon":
			nodes.append(MoonFx.new())
		&"fire_moon":
			color = PyreFx.FLAME
			if ElementPalette.is_smooth():
				nodes.append(_smooth_spin(radius, 0.42))
			else:
				var blaze_ring := MoonFx.new()
				blaze_ring.fire = true
				nodes.append(blaze_ring)
		&"fire_trail":
			# Chamas baixas no chão: o rastro que um giro em fogo deixa.
			var low := PyreFx.new()
			low.tall = 0.5
			low.light_energy = 1.2
			nodes.append(low)
		# Fogos próprios de cada habilidade do Aurélio, feitos no PixelLab VFX
		# (artist pro). Ver docs/04_Sistemas/Padrao de Efeitos.md.
		&"fire_halfmoon":
			# II · Meia-Lua: a lua de fogo que fecha em anel e deixa chamas no
			# chão. A folha toca no ritmo do giro (0,48 s).
			if ElementPalette.is_smooth():
				nodes.append(_smooth_spin(radius + 10.0, 0.48))
			else:
				var ring := _fire_sheet(&"aurelio_half_moon", Vector2.ZERO, 1.35)
				ring.light_energy = 1.6
				nodes.append(ring)
			# O anel deixa o chão em volta queimando (e fuligem quando apaga).
			var reach := radius + 10.0
			fire_lick(at, side, FireLickFx.ground_line(-reach, reach, 10.0), 1.8, 0.35, true, 0.30)
		&"fire_x":
			# I · Corte de Passagem (nível 3): o X de fogo que fica no ar e
			# estoura. [param time] = quando estoura (o quadro 6 da folha).
			# Liso: smooth_x tem o mesmo ritmo (estoura no quadro 6).
			var cross := _fire_sheet(_px_or_smooth(&"aurelio_passing_x", &"smooth_x"), Vector2(distance + 10.0, SideView.CHEST.y),
				0.426 / time if time > 0.0 else 1.0)
			cross.light_energy = 1.2
			nodes.append(cross)
			time = 0.0
		&"fire_grave":
			# III · Sete Covas: um risco em brasa fino e curto (folha do
			# PixelLab) fica no ar até o último corte. Um sim, um não, o
			# estouro vira chama de vela de cova; os outros só apagam. Assim
			# herói e inimigo continuam legíveis no meio do fogo.
			var wait := time if time > 0.0 else 0.6
			var index := roundi((distance - 16.0) / 11.0)
			var lift := Vector2(distance, SideView.CHEST.y - 8.0 + (randf() - 0.5) * 12.0)
			var ember_line := _fire_sheet(_px_or_smooth(&"aurelio_ember_scar", &"smooth_ember_scar"), lift)
			ember_line.loop = true
			ember_line.life = wait
			ember_line.flip_v = index % 2 == 1
			ember_line.light_energy = 0.5
			nodes.append(ember_line)
			if index % 2 == 1:
				var candle := _fire_sheet(_px_or_smooth(&"aurelio_grave_burst", &"smooth_grave_burst"), lift)
				candle.first_frame = 3
				candle.delay = wait
				candle.light_energy = 0.9
				nodes.append(candle)
			# Cada risco, quando estoura, deixa o chão embaixo ardendo: a fileira
			# de covas fica queimando depois do sétimo corte.
			fire_lick(at, side, FireLickFx.ground_line(distance - 3.0, distance + 3.0, 6.0), 1.6, 0.5, true, wait)
			time = 0.0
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
			if ElementPalette.is_smooth():
				# Liso, o miolo da chama é opaco: atrás, herói e inimigo ficam legíveis.
				_behind_actors(column)
			nodes.append(QuakeFx.new())
		&"gold_pyre":
			# F despertado, 1º tique: chamas curtas em volta, branco-douradas.
			var short := PyreFx.new()
			short.gold = true
			short.light_color = PyreFx.GOLD_CORE
			_skill_fx(short, at, side, color, radius, 0.0, heavy, time)
			_behind_actors(short)
		&"gold_inferno":
			# 2º tique: o inferno do fim da Pira, no mesmo alcance, dourado.
			var blaze_gold := PyreFx.new()
			blaze_gold.tall = 2.3
			blaze_gold.gold = true
			blaze_gold.duration = 1.1
			blaze_gold.light_color = PyreFx.GOLD_CORE
			_skill_fx(blaze_gold, at, side, color, radius, 0.0, heavy, 1.1)
			_behind_actors(blaze_gold)
		&"fire_global":
			# 3º tique, o global: depois da pausa de impacto a tela inteira
			# estoura em fogo branco-dourado (a cruz: coluna gigante no meio,
			# parede de fogo de borda a borda e colunas altas nas pontas da
			# tela). Tudo ATRÁS dos atores: herói e inimigos em silhueta.
			var life := time if time > 0.0 else 1.8
			var screen_half := 360.0
			var wall := PyreFx.new()
			wall.tall = 1.5
			wall.spread = 0.35
			wall.gold = true
			wall.screen_flash = true
			wall.light_energy = 0.0
			_skill_fx(wall, at, side, color, screen_half, 0.0, heavy, life)
			_behind_actors(wall)
			var core := PyreFx.new()
			core.tall = 4.6
			core.gold = true
			core.light_color = PyreFx.GOLD_CORE
			_skill_fx(core, at, side, color, 22.0, 0.0, heavy, life)
			_behind_actors(core)
			for end: float in [-1.0, 1.0]:
				var post := PyreFx.new()
				post.tall = 3.4
				post.gold = true
				post.start_delay = 0.25
				post.light_energy = 1.2
				post.light_color = PyreFx.GOLD_CORE
				_skill_fx(post, at + Vector2(end * (screen_half - 30.0), 0.0), side, color, 18.0, 0.0, heavy, life)
				_behind_actors(post)
		&"inferno":
			var blaze := PyreFx.new()
			blaze.tall = 2.3
			blaze.screen_flash = true
			blaze.duration = 1.3
			nodes.append(blaze)
			nodes.append(QuakeFx.new())
	for node: SkillFx in nodes:
		_skill_fx(node, at, side, color, radius, distance, heavy, time)
		if node is PyreFx and ElementPalette.is_smooth() and node.is_inside_tree():
			# Parede de chamas lisa (miolo opaco) atrás dos atores, para não tapar
			# herói e inimigo (regra do fogo: ver Padrao de Efeitos.md).
			_behind_actors(node)


## Fogo que fica queimando nos [param points] (relativos a [param at],
## olhando para a direita) por [param time] segundos, atrás dos atores.
## Ver [FireLickFx].
func fire_lick(at: Vector2, side: float, points: PackedVector2Array, time: float = 1.6, big: float = 0.0,
		scorch: bool = false, delay: float = 0.0) -> FireLickFx:
	if points.is_empty() or _layer(&"vfx_layer") == null:
		return null
	var node := FireLickFx.new()
	node.element = _tone if _tone != &"" else &"fire"
	node.points = points
	node.big = big
	node.scorch = scorch
	node.delay = delay
	_skill_fx(node, at, side, PyreFx.FLAME, 20.0, 0.0, false, time)
	_behind_actors(node)
	return node


## Toca a folha [param id] do PixelLab VFX (ver [SheetFx]) com o ponto de
## ancoragem em [param at]. [param side] espelha. Devolve o nó (ou null).
func sheet(id: StringName, at: Vector2, side: float = 1.0, origin: Vector2 = Vector2.ZERO,
		delay: float = 0.0, speed: float = 1.0) -> SheetFx:
	var layer := _layer(&"vfx_layer")
	if layer == null or not SheetFx.has_sheet(id):
		return null
	var node := SheetFx.new()
	node.sheet_id = id
	node.side = side
	node.origin = origin
	node.delay = delay
	node.speed = speed
	layer.add_child(node)
	node.global_position = at
	return node


func _facing(direction: Vector2) -> float:
	return -1.0 if direction.x < 0.0 else 1.0


func _fire_sheet(id: StringName, origin: Vector2, speed: float = 1.0) -> SheetFx:
	var node := SheetFx.new()
	node.sheet_id = id
	node.origin = origin
	node.speed = speed
	node.light_color = PyreFx.FLAME
	return node


## A folha lisa [param smooth] no estilo liso (ver [ElementPalette]), senão
## a de pixel art [param pixel]. As duas têm o mesmo ritmo de quadros.
func _px_or_smooth(pixel: StringName, smooth: StringName) -> StringName:
	return smooth if ElementPalette.is_smooth() else pixel


## Estilo liso (ver ElementPalette.style): a lua de corte em alta
## resolução no lugar do [FlameSlashFx], com o mesmo centro e alcance.
func _smooth_cut(downward: bool, radius: float, distance: float, cleave: bool) -> SheetFx:
	var reach := radius + (20.0 if cleave else 12.0)
	var center := Vector2(maxf(distance - 10.0, 0.0), SideView.CHEST.y - (4.0 if cleave else 0.0))
	var cut := _fire_sheet(&"smooth_crescent" if downward else &"smooth_rising", center)
	cut.magnify = reach / SMOOTH_CUT_RADIUS
	cut.light_energy = 1.0
	return cut


## Estilo liso: o giro achatado em volta do peito (Meia-Lua, Pira).
## [param time] = duração do giro (s).
func _smooth_spin(reach: float, time: float) -> SheetFx:
	var turn := _fire_sheet(&"smooth_spin", SideView.CHEST + Vector2(0.0, 4.0), 0.48 / time)
	turn.magnify = reach / SMOOTH_SPIN_RADIUS
	turn.light_energy = 1.0
	return turn


## Estilo liso: estouro no ponto onde um golpe de [param element] acertou.
func smooth_burst(at: Vector2, side: float, element: StringName, big: bool = false) -> void:
	if not ElementPalette.is_smooth() or _layer(&"vfx_layer") == null:
		return
	var flash := _fire_sheet(&"smooth_burst", Vector2.ZERO)
	flash.element = element
	flash.magnify = 1.25 if big else 0.85
	flash.light_energy = 0.0
	_skill_fx(flash, at, side, PyreFx.FLAME, 10.0, 0.0, big)


## Raio (px do jogo) da lua e do giro nas folhas lisas (gen_smooth_fx.py).
const SMOOTH_CUT_RADIUS := 46.0
const SMOOTH_SPIN_RADIUS := 50.0


## Fagulhas puxadas para o herói durante [param time] segundos de carga.
func charge(at: Vector2, color: Color, time: float, radius: float = 46.0, element: StringName = &"",
		hot: bool = false) -> void:
	var node := ChargeFx.new()
	node.element = element
	node.hot = hot
	_skill_fx(node, at, 1.0, color, radius, 0.0, false, time)


## As três brasas giram em volta do herói e voam para a lâmina erguida
## durante [param time] segundos (carga do F despertado).
func ember_orbit(at: Vector2, side: float, time: float, element: StringName = &"fire") -> void:
	var node := EmberOrbitFx.new()
	node.element = element
	_skill_fx(node, at, side, PyreFx.FLAME, 30.0, 0.0, false, time)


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
func cast(at: Vector2, color: Color, tier: int, element: StringName = &"") -> void:
	var node := CastFx.new()
	node.tier = tier
	node.element = element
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
	if node.element == &"" and not node is QuakeFx:
		# O chão rachando é pedra e poeira, não o elemento.
		node.element = _tone
	if node is PyreFx and (node as PyreFx).gold:
		node.hot = true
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


## Cor do número de cada nível de crítico (1º, 2º, 3º).
const CRIT_COLORS: Array[Color] = [Color(1.0, 0.86, 0.25), Color(1.0, 0.52, 0.12), Color(1.0, 0.22, 0.3)]


## Número de um golpe crítico: maior, com a cor do nível ([param tier] 1 a 3).
func crit_number(at: Vector2, amount: int, tier: int) -> void:
	var layer := _layer(&"vfx_layer")
	if layer == null:
		return
	var number := DamageNumber.new()
	number.amount = amount
	number.color = CRIT_COLORS[clampi(tier, 1, 3) - 1]
	number.big = true
	number.crit = clampi(tier, 1, 3)
	layer.add_child(number)
	number.global_position = at + Vector2(randf_range(-4.0, 4.0), -4.0 * tier)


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


## Passa [param node] (já na camada de efeitos) para logo antes dos atores
## (nó "Entities" da cena): desenha atrás deles e na frente do cenário.
func _behind_actors(node: Node2D) -> void:
	var layer := node.get_parent()
	if layer == null or layer.get_parent() == null:
		return
	var scene := layer.get_parent()
	var actors := scene.get_node_or_null(^"Entities")
	if actors == null:
		return
	node.reparent(scene)
	scene.move_child(node, actors.get_index())


func _layer(group: StringName) -> Node:
	return get_tree().get_first_node_in_group(group)
