extends Node
## Autoload [code]Vfx[/code]: fábrica de efeitos visuais de combate.
##
## Atores pedem efeitos por aqui e não sabem como eles são feitos. Os efeitos
## entram no nó do grupo "vfx_layer" (acima dos atores) e as manchas no nó do
## grupo "ground_decals" (no chão). Sem esses nós na cena, nada quebra.

const BLOOD := Color(0.42, 0.04, 0.05)
## Duração (s) da folha smooth_super_spark na velocidade 1 (gen_smooth_fx.super_spark).
const SUPER_SPARK_TIME := 0.41
const ROT_BLOOD := Color(0.20, 0.24, 0.08)
const SPARK := Color(1.0, 0.86, 0.55)
const DUST := Color(0.42, 0.38, 0.34, 0.7)
const EMBER := Color(1.0, 0.55, 0.15)
const SPORE := Color(0.72, 0.85, 0.3)
const ROPE_FIBER := Color(0.55, 0.40, 0.27)


## Faíscas de impacto, na direção do golpe: o clarão do PixelLab (hit_spark)
## e umas poucas fagulhas soltas por cima. No estilo liso (ver
## [ElementPalette]) é a estrela de acerto pela força ([param count]: até 5
## leve, até 11 forte, mais = crítico), pintada pelo [param element] (vazio =
## aço) e girada ao acaso.
func sparks(at: Vector2, direction: Vector2, count: int = 6, element: StringName = &"") -> void:
	if ElementPalette.is_smooth():
		_hit_star(at, direction, count, element if element != &"" else &"steel")
		return
	sheet(&"hit_spark", at, _facing(direction))
	var burst := _burst(at)
	if burst == null:
		return
	burst.unshaded = true
	burst.emit(maxi(count / 2, 1), SPARK, direction, 0.9, Vector2(60, 150), Vector2(20, 70), 260.0, Vector2(0.12, 0.25))


func _hit_star(at: Vector2, direction: Vector2, count: int, element: StringName) -> void:
	var layer := _layer(&"vfx_layer")
	if layer == null:
		return
	var size := &"s" if count <= 5 else (&"m" if count <= 11 else &"l")
	var flash := _fire_sheet(StringName("smooth_star_" + size), Vector2.ZERO)
	flash.element = element
	flash.angle = randf() * TAU
	flash.light_energy = 0.0 if size == &"s" else 0.6
	flash.light_color = ElementPalette.light(element, Color(1.0, 0.9, 0.75)) if element != &"steel" else Color(0.85, 0.9, 1.0)
	_skill_fx(flash, at, _facing(direction), PyreFx.FLAME, 8.0, 0.0, size != &"s")
	# Fagulhas soltas na direção do golpe, lisas, da mesma cor.
	var burst := _burst(at)
	if burst == null:
		return
	burst.unshaded = true
	burst.soft(ElementPalette.material(element, false, &"smooth"))
	burst.emit(maxi(count / 2, 2), Color(1, 1, 1), direction, 0.9, Vector2(70, 170), Vector2(20, 70), 260.0, Vector2(0.12, 0.28))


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
		heavy: bool = false, time: float = 0.0, element: StringName = &"", owner: Node2D = null) -> void:
	_tone = element if element != &"" else (&"fire" if is_fire(kind) else &"")
	_owner = owner
	_skill(kind, at, side, color, radius, distance, heavy, time)
	_tone = &""
	_owner = null


## Efeito [param kind] é de fogo (do elemento do Aurélio)?
static func is_fire(kind: StringName) -> bool:
	return String(kind).begins_with("fire_") or kind in FIRE_KINDS


## Efeitos de fogo que não começam com "fire_".
const FIRE_KINDS: Array[StringName] = [&"pyre", &"eruption", &"inferno", &"gold_pyre", &"gold_inferno"]

## Elemento do [method skill] em andamento: todo nó que ele cria leva essa
## pintura (ver [method _skill_fx]).
var _tone: StringName = &""
## Quem soltou o efeito que está sendo montado (ver [method skill]).
var _owner: Node2D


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
		&"fire_comet":
			# I · Corte de Passagem, liso: a faixa de fogo presa ao herói no
			# avanço ([param time] = duração do avanço). No pixel, o corte de antes.
			if ElementPalette.is_smooth():
				var comet := CometFx.new()
				comet.owner_node = _owner
				comet.follow = time if time > 0.0 else 0.16
				comet.reach = maxf(distance + radius, 30.0)
				nodes.append(comet)
				time = 0.0
			else:
				_skill(&"fire_slash", at, side, color, radius, distance, heavy, 0.0)
		&"fire_slit":
			# I · 2º corte: a fenda abre em leque no corpo de quem está na
			# frente; ninguém lá = um risco fino subindo.
			if ElementPalette.is_smooth():
				var hit := enemies_in(Rect2(at.x + (distance - radius) * side - radius, at.y + SideView.CHEST.y - 28.0,
					radius * 4.0, 56.0), _layer(&"vfx_layer"))
				for chest: Vector2 in hit:
					slit_fan(chest, side, _tone, 0.02, -1.0)
				if hit.is_empty():
					var flick := _smooth_cut(false, radius * 0.7, distance, false)
					nodes.append(flick)
			else:
				_skill(&"fire_rising", at, side, color, radius, distance, heavy, time)
		&"fire_nick_down", &"fire_nick_up":
			# III · cada corte das Sete Covas (nível 2+). Liso: o desenho é o
			# risco da constelação (fire_grave), sem lua por cima. Pixel: a lua.
			if not ElementPalette.is_smooth():
				_skill(&"fire_slash" if kind == &"fire_nick_down" else &"fire_rising", at, side, color, radius,
					distance, heavy, time)
		&"fire_iaido":
			# III · o 7º corte (nível 2+). Liso: um risco longo e reto que
			# atravessa a constelação; quem estoura são os riscos. Pixel: o
			# corte pesado de antes.
			if ElementPalette.is_smooth():
				# Nasce na frente do peito do herói (não atravessa ele) e vai até o
				# fim do alcance.
				var grow := clampf(radius * 1.3 / 140.0, 0.4, 1.4)
				var line := _fire_sheet(&"smooth_iaido", Vector2(10.0 + 70.0 * grow, SideView.CHEST.y - 2.0))
				line.magnify = grow
				line.angle = -0.06 * side
				line.light_energy = 1.0
				nodes.append(line)
			else:
				_skill(&"fire_cleave", at, side, color, radius, distance, heavy, time)
		&"fire_ash_fang":
			# S · Passo de Cinza: a presa de fogo que sobe do chão na frente
			# dele, junto do corte. Pixel: o corte que sobe.
			if ElementPalette.is_smooth():
				var fang := _fire_sheet(&"smooth_ash_fang", Vector2(distance - 8.0, 0.0))
				fang.light_energy = 1.2
				nodes.append(fang)
				ash(at + Vector2(side * distance, -70.0), 10, Vector2(16.0, 40.0), 0.25, false,
					_tone if _tone != &"" else &"fire")
			else:
				_skill(&"fire_rising", at, side, color, radius, distance, heavy, time)
		&"fire_graves":
			# D · Sete Covas, o fecho: as covas abrem em fila, de dentro para
			# fora (uma no meio e até três de cada lado, pelo alcance). Liso:
			# labaredas finas atrás dos atores. Pixel: o corte pesado em chamas.
			if ElementPalette.is_smooth():
				_graves(at, side, radius, distance)
			else:
				_skill(&"fire_cleave", at, side, color, radius, distance, heavy, time)
		&"fire_stake":
			# Estaca (↓ + Forte no ar): a lâmina crava e o chão estoura em
			# volta. Liso: rachadura de luz e uma coluna curta, atrás dos
			# atores. Pixel: o corte pesado em chamas.
			if ElementPalette.is_smooth():
				_eruption(at, side, 0.42, false)
				smooth_burst(at + Vector2(0.0, -6.0), side, _tone if _tone != &"" else &"fire", true)
			else:
				_skill(&"fire_cleave", at, side, color, radius, distance, heavy, time)
		&"fire_slash", &"fire_rising":
			color = PyreFx.FLAME
			if ElementPalette.is_smooth() and _blade_draws_fire():
				pass  # a fita de fogo presa à lâmina já é o corte (WeaponTrail.fire)
			elif ElementPalette.is_smooth():
				nodes.append(_smooth_cut(kind == &"fire_slash", radius, distance, false))
			else:
				var flame_cut := FlameSlashFx.new()
				flame_cut.downward = kind == &"fire_slash"
				nodes.append(flame_cut)
			# O caminho do corte fica ardendo um pouco depois que a lâmina passa
			# (no ar não: a chama ficaria parada flutuando onde ele já não está).
			if _owner_grounded():
				fire_lick(at, side, FlameSlashFx.burn_path(radius, distance, false), 0.8, 0.0, false, 0.12)
		&"fire_cleave":
			color = PyreFx.FLAME
			var scorch := QuakeFx.new()
			scorch.both_sides = false
			if ElementPalette.is_smooth() and _blade_draws_fire():
				pass
			elif ElementPalette.is_smooth():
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
				# Giros da dança da Pira: a mesma roda da Meia-Lua.
				nodes.append(_fire_wheel(at, side, radius, 0.42))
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
				# Liso: roda de fogo com frente e costas (a metade de trás passa
				# atrás do herói), fagulhas para fora e a meia-lua queimada no chão.
				nodes.append(_fire_wheel(at, side, radius + 10.0, 0.48))
			else:
				var ring := _fire_sheet(&"aurelio_half_moon", Vector2.ZERO, 1.35)
				ring.light_energy = 1.6
				nodes.append(ring)
			# O anel deixa o chão em volta queimando (e fuligem quando apaga).
			var reach := radius + 10.0
			fire_lick(at, side, FireLickFx.ground_line(-reach, reach, 10.0), 1.8, 0.35, true, 0.30)
		&"fire_x" when ElementPalette.is_smooth() and _x_on_enemies(at, side, distance, time):
			# Liso: o X fecha EM CIMA de quem o avanço cortou (ver _x_on_enemies).
			time = 0.0
		&"fire_x":
			# I · Corte de Passagem (nível 3): o X de fogo que fica no ar e
			# estoura. [param time] = quando estoura (o quadro 6 da folha).
			# Liso: smooth_x tem o mesmo ritmo (estoura no quadro 6).
			var cross := _fire_sheet(_px_or_smooth(&"aurelio_passing_x", &"smooth_x"), Vector2(distance + 10.0, SideView.CHEST.y),
				0.426 / time if time > 0.0 else 1.0)
			cross.light_energy = 1.2
			nodes.append(cross)
			time = 0.0
		&"fire_grave" when ElementPalette.is_smooth():
			# Liso: cada corte deixa um risco reto no ar EM VOLTA do inimigo
			# (constelação, preso ao corpo dele) e todos estouram juntos no
			# clic da bainha. Ver _grave_constellation.
			_grave_constellation(at, side, distance, time if time > 0.0 else 0.6)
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
		&"eruption" when ElementPalette.is_smooth():
			# IV · cravar, liso: a rachadura de luz corre pelo chão e, um
			# instante depois, a coluna sobe e a cabeça abre em rolo de fogo.
			_eruption(at, side, 1.1, false)
			nodes.append(QuakeFx.new())
		&"eruption":
			# Coluna estreita e alta no ponto do impacto, com o chão rachando.
			var column := PyreFx.new()
			column.tall = 3.2
			_skill_fx(column, at, side, color, radius * 0.4, distance, heavy, time)
			if ElementPalette.is_smooth():
				# Liso, o miolo da chama é opaco: atrás, herói e inimigo ficam legíveis.
				_behind_actors(column)
			nodes.append(QuakeFx.new())
		&"gold_pyre" when ElementPalette.is_smooth():
			# F despertado, 1º tique, liso: a rachadura dourada e chamas curtas.
			var short_gold := PyreFx.new()
			short_gold.gold = true
			short_gold.light_color = PyreFx.GOLD_CORE
			_skill_fx(short_gold, at, side, color, radius, 0.0, heavy, time)
			_behind_actors(short_gold)
			_crack(at, side, true)
		&"gold_pyre":
			# F despertado, 1º tique: chamas curtas em volta, branco-douradas.
			var short := PyreFx.new()
			short.gold = true
			short.light_color = PyreFx.GOLD_CORE
			_skill_fx(short, at, side, color, radius, 0.0, heavy, time)
			_behind_actors(short)
		&"gold_inferno" when ElementPalette.is_smooth():
			# 2º tique, liso: a coluna dourada com a cabeça em rolo, mais larga.
			_eruption(at, side, 1.45, true)
			var low_gold := PyreFx.new()
			low_gold.gold = true
			low_gold.tall = 0.8
			low_gold.duration = 1.1
			low_gold.light_energy = 1.0
			_skill_fx(low_gold, at, side, color, radius, 0.0, heavy, 1.1)
			_behind_actors(low_gold)
		&"gold_inferno":
			# 2º tique: o inferno do fim da Pira, no mesmo alcance, dourado.
			var blaze_gold := PyreFx.new()
			blaze_gold.tall = 2.3
			blaze_gold.gold = true
			blaze_gold.duration = 1.1
			blaze_gold.light_color = PyreFx.GOLD_CORE
			_skill_fx(blaze_gold, at, side, color, radius, 0.0, heavy, 1.1)
			_behind_actors(blaze_gold)
		&"fire_global" when ElementPalette.is_smooth():
			# 3º tique, liso: superflash e a parede de fogo dourada varre a
			# tela de trás para a frente e VOLTA; a coluna gigante no meio.
			var life_gold := time if time > 0.0 else 1.8
			superflash(at, side, true)
			var sweep_gold := FireSweepFx.new()
			sweep_gold.gold = true
			sweep_gold.bounce = true
			sweep_gold.crest = 140.0
			sweep_gold.travel = 0.5
			sweep_gold.linger = maxf(life_gold - 1.0, 0.8)
			_skill_fx(sweep_gold, at, side, color, 360.0, 0.0, heavy)
			_behind_actors(sweep_gold)
			_eruption(at, side, 1.8, true)
			haze(at, Vector2(720.0, 200.0), life_gold + 0.6, 2.5)
			ash(at + Vector2(0.0, -80.0), 46, Vector2(340.0, 70.0), 0.9, false, _tone if _tone != &"" else &"fire")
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
		&"inferno" when ElementPalette.is_smooth():
			# IV nível 3, liso: superflash na espada erguida e a parede de fogo
			# varre a tela de trás para a frente, deixando tudo em brasa.
			superflash(at, side, false)
			var sweep := FireSweepFx.new()
			sweep.linger = 1.1
			_skill_fx(sweep, at, side, color, 340.0, 0.0, heavy)
			_behind_actors(sweep)
			haze(at, Vector2(680.0, 170.0), 2.0, 2.0)
			ash(at + Vector2(0.0, -70.0), 40, Vector2(320.0, 60.0), 0.9, false, _tone if _tone != &"" else &"fire")
			nodes.append(QuakeFx.new())
		&"inferno":
			var blaze := PyreFx.new()
			blaze.tall = 2.3
			blaze.screen_flash = true
			blaze.duration = 1.3
			nodes.append(blaze)
			nodes.append(QuakeFx.new())
	var last := 0.0
	for node: SkillFx in nodes:
		_skill_fx(node, at, side, color, radius, distance, heavy, time)
		if not is_instance_valid(node):
			# Sem camada de efeitos (sala saindo de cena): o nó já foi solto.
			continue
		last = maxf(last, node.duration if not node is SheetFx else 0.6)
		if (node is PyreFx or node is CometFx) and ElementPalette.is_smooth() and node.is_inside_tree():
			# Parede de chamas lisa (miolo opaco) atrás dos atores, para não tapar
			# herói e inimigo (regra do fogo: ver Padrao de Efeitos.md).
			_behind_actors(node)
	if _tone != &"" and is_fire(kind) and ElementPalette.is_smooth() and last > 0.0:
		# A marca do fogo do Aurélio: cinza caindo quando o fogo apaga.
		var wide := clampf(radius, 14.0, 160.0)
		ash(at + Vector2(distance * side, SideView.CHEST.y - 6.0), int(wide / 8.0) + 3,
			Vector2(wide, 30.0), last * 0.55, false, _tone)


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


## Peitos (posição global da área de acerto) dos inimigos dentro de
## [param area] (coordenadas do mundo). [param from] dá o mundo da busca.
func enemies_in(area: Rect2, from: Node) -> Array[Vector2]:
	var out: Array[Vector2] = []
	for box: Node2D in enemy_boxes_in(area, from):
		out.append(box.global_position)
	return out


## I · a fenda acesa no corpo que abre em leque de fogo, em [param at].
## [param tilt]: +1 desce para a frente, -1 sobe (2º corte).
func slit_fan(at: Vector2, side: float, element: StringName, delay: float = 0.0, tilt: float = 1.0) -> void:
	if _layer(&"vfx_layer") == null:
		return
	var fan := _fire_sheet(&"smooth_slit_fan", Vector2.ZERO)
	fan.element = element if element != &"" else &"fire"
	fan.delay = delay
	fan.flip_v = tilt < 0.0
	fan.light_energy = 0.8
	_skill_fx(fan, at, side, PyreFx.FLAME, 12.0, 0.0, false)


## I nível 3, liso: o X que estoura nasce em cima de cada inimigo na frente
## (até 3). Devolve false se não há ninguém (aí o X fica no ar, como antes).
func _x_on_enemies(at: Vector2, side: float, distance: float, time: float) -> bool:
	var area := Rect2(at.x + (side * (distance + 10.0)) - 40.0, at.y + SideView.CHEST.y - 30.0, 80.0, 60.0)
	var hit := enemies_in(area, _layer(&"vfx_layer"))
	if hit.is_empty():
		return false
	for index: int in mini(hit.size(), 3):
		var cross := _fire_sheet(&"smooth_x", Vector2.ZERO, 0.426 / time if time > 0.0 else 1.0)
		cross.light_energy = 1.2
		cross.magnify = 0.8
		_skill_fx(cross, hit[index], side, PyreFx.FLAME, 24.0, 0.0, true)
	return true


## III · Sete Covas, liso: onde cada um dos 6 riscos fica em volta do peito
## do inimigo (olhando para a direita) e o giro dele. Os de fora (1, 3, 4)
## viram vela de cova no estouro; os do meio só rasgam e apagam, para o
## inimigo continuar legível.
const GRAVE_STARS: Array[Vector3] = [
	Vector3(-13.0, -13.0, -0.55), Vector3(14.0, -17.0, 0.7), Vector3(-1.0, 3.0, -1.25),
	Vector3(17.0, 5.0, 0.15), Vector3(-17.0, 7.0, 1.0), Vector3(3.0, -25.0, -0.15),
]
const GRAVE_CANDLES: Array[int] = [1, 3, 4]


func _grave_constellation(at: Vector2, side: float, distance: float, wait: float) -> void:
	var index := posmod(roundi((distance - 16.0) / 11.0), GRAVE_STARS.size())
	var star := GRAVE_STARS[index]
	var target: Node2D = null
	var chest := at + Vector2(side * 30.0, SideView.CHEST.y)
	var boxes := enemy_boxes_in(Rect2(at.x + (side * 36.0) - 40.0, at.y + SideView.CHEST.y - 30.0, 80.0, 60.0),
		_layer(&"vfx_layer"))
	var best := INF
	for box: Node2D in boxes:
		var gap := absf(box.global_position.x - at.x)
		if gap < best:
			best = gap
			target = box
	if target != null:
		chest = target.global_position
	var spot := chest + Vector2(star.x * side, star.y)
	var tone := _tone if _tone != &"" else &"fire"
	var pieces: Array[SheetFx] = []
	# Risca (rápido), fica aceso e, no estouro, incha e rasga.
	var draw_in := _fire_sheet(&"smooth_cut_draw", Vector2.ZERO)
	draw_in.angle = star.z * side
	draw_in.light_energy = 0.4
	pieces.append(draw_in)
	var hold := _fire_sheet(&"smooth_cut_hold", Vector2.ZERO)
	hold.angle = star.z * side
	hold.delay = 0.085
	hold.loop = true
	hold.life = maxf(wait - 0.085, 0.05)
	hold.light_energy = 0.35
	pieces.append(hold)
	var flare := _fire_sheet(&"smooth_cut_flare", Vector2.ZERO)
	flare.angle = star.z * side
	flare.delay = wait
	flare.light_energy = 0.9
	pieces.append(flare)
	if index == GRAVE_STARS.size() - 1:
		# O clic da bainha: um clarão no meio da constelação, junto com tudo.
		var click := _fire_sheet(&"smooth_star_l", Vector2.ZERO)
		click.delay = wait
		click.angle = randf() * TAU
		click.light_energy = 1.2
		pieces.append(click)
	var candle_at := index in GRAVE_CANDLES
	if candle_at:
		var candle := _fire_sheet(&"smooth_grave_burst", Vector2.ZERO)
		candle.first_frame = 4
		candle.delay = wait + 0.03
		candle.magnify = 0.8
		candle.light_energy = 0.8
		pieces.append(candle)
	for piece: SheetFx in pieces:
		piece.element = tone
		piece.pin = target
		var place := chest if piece.sheet_id == &"smooth_star_l" else spot
		piece.pin_offset = place - chest
		_skill_fx(piece, place, side, PyreFx.FLAME, 12.0, 0.0, false)
		if piece.sheet_id == &"smooth_grave_burst" and piece.is_inside_tree():
			# A vela é fogo alto: atrás dos atores, para não tapar o inimigo.
			_behind_actors(piece)
	# Cinza do risco que apagou.
	ash(spot, 2 if candle_at else 1, Vector2(6.0, 4.0), wait + 0.35, false, tone)


## As caixas de acerto (o nó com a forma) dos inimigos dentro de
## [param area] (coordenadas do mundo). Ver [method enemies_in].
func enemy_boxes_in(area: Rect2, from: Node) -> Array[Node2D]:
	var out: Array[Node2D] = []
	var canvas := from as CanvasItem
	if canvas == null or not canvas.is_inside_tree():
		return out
	var shape := RectangleShape2D.new()
	shape.size = area.size
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = shape
	query.transform = Transform2D(0.0, area.get_center())
	query.collision_mask = StrikeArea.ENEMY_HURTBOX_MASK
	query.collide_with_areas = true
	query.collide_with_bodies = false
	for hit: Dictionary in canvas.get_world_2d().direct_space_state.intersect_shape(query, 16):
		var box := hit.get("collider") as Node2D
		if box == null:
			continue
		var part_at: Node2D = box
		for part: Node in box.get_children():
			if part is CollisionShape2D:
				part_at = part as Node2D
				break
		out.append(part_at)
	return out


## Quem soltou o golpe está num corte da lâmina (attack_1..3...): no liso a
## fita de fogo presa à lâmina desenha o corte, sem a lua solta por cima.
## Quem soltou o efeito está com os pés no chão (ou não dá para saber).
func _owner_grounded() -> bool:
	if not is_instance_valid(_owner) or not (&"grounded" in _owner):
		return true
	return bool(_owner.get(&"grounded"))


func _blade_draws_fire() -> bool:
	if not is_instance_valid(_owner):
		return false
	var animation := String(_owner.get(&"animation_now")) if &"animation_now" in _owner else ""
	return animation.begins_with("attack") and animation != "attack_run"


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


## IV · a rachadura de luz que corre pelo chão a partir de [param at].
func _crack(at: Vector2, side: float, gold: bool) -> void:
	var line := _fire_sheet(&"smooth_crack", Vector2.ZERO)
	line.hot = gold
	line.light_energy = 1.2
	_skill_fx(line, at, side, PyreFx.FLAME, 90.0, 0.0, true)
	if line.is_inside_tree():
		_behind_actors(line)


## D · Sete Covas: a fila de covas do fecho. [param reach] é o alcance do
## estouro; cada lado ganha uma cova a cada ~32 px (no máximo três), então a
## nota S abre sete.
func _graves(at: Vector2, side: float, reach: float, distance: float) -> void:
	var per_side := clampi(roundi(reach / 32.0), 1, 3)
	var gap := maxf(reach / per_side, 16.0)
	var tone := _tone if _tone != &"" else &"fire"
	for step: int in range(-per_side, per_side + 1):
		var far := absi(step)
		# As de trás espelham (a ponta da presa dobra para fora) e todas
		# deitam um pouco para o seu lado: um leque, não uma fila de velas.
		var out := -1.0 if step < 0 else 1.0
		var fang := _fire_sheet(&"smooth_grave_fang", Vector2(out * (distance + step * gap), 0.0))
		fang.element = tone
		fang.delay = 0.055 * far
		fang.magnify = [1.15, 0.92, 1.0, 0.8][far]
		fang.angle = side * step * 0.12
		fang.light_energy = 1.6 if far == 0 else 0.8
		_skill_fx(fang, at, side * out, PyreFx.FLAME, 20.0, distance + step * gap, far == 0)
		if fang.is_inside_tree():
			_behind_actors(fang)
	var middle := at + Vector2(side * distance, 0.0)
	smooth_burst(middle + Vector2(0.0, -8.0), side, tone, true)
	haze(middle, Vector2(reach * 2.0, 110.0), 0.7, 1.8)
	ash(middle + Vector2(0.0, -90.0), 8 + 4 * per_side, Vector2(reach, 30.0), 0.6, false, tone)


## A · Contrafogo: o puxão. A meia-lua volta trazendo [param pulled] e o ar
## corre para a lâmina de [param puller] por até [param time] s. Ver [BackdraftFx].
func backdraft(puller: Node2D, pulled: Node2D, time: float, element: StringName = &"fire") -> void:
	if _layer(&"vfx_layer") == null or not ElementPalette.is_smooth() or puller == null or pulled == null:
		return
	var node := BackdraftFx.new()
	node.puller = puller
	node.pulled = pulled
	node.hold = time
	node.element = element
	_skill_fx(node, puller.global_position, 1.0, PyreFx.FLAME, 30.0, 0.0, false)
	if node.is_inside_tree():
		_behind_actors(node)


## S · Passo de Cinza: o vulto do herói se desfazendo em cinza em [param at]
## ([param frame] vem de [method HeroSpriteVisual.ghost_frame]) e o sopro de
## cinza em volta. Ver [AshGhostFx].
func ash_ghost(at: Vector2, frame: Dictionary, element: StringName = &"fire") -> void:
	var layer := _layer(&"vfx_layer")
	if layer == null or frame.is_empty():
		return
	var node := AshGhostFx.new()
	node.texture = frame["texture"]
	node.region = frame["region"]
	node.left = frame["left"]
	node.pivot = frame["pivot"]
	node.size = frame["size"]
	node.ember = ElementPalette.spark(element, AshFx.EMBER)
	layer.add_child(node)
	node.global_position = at


## Sopro de cinza (folha lisa em cinza, sem elemento) em [param at].
func ash_puff(at: Vector2, grow: float = 1.0) -> void:
	var puff := sheet(&"smooth_ash_puff", at)
	if puff != null:
		puff.magnify = grow


## IV · liso: rachadura, e um instante depois a coluna com a cabeça em rolo
## (atrás dos atores), o ar tremendo em volta e cinza depois.
func _eruption(at: Vector2, side: float, grow: float, gold: bool) -> void:
	_crack(at, side, gold)
	var column := _fire_sheet(&"smooth_column", Vector2.ZERO)
	column.hot = gold
	column.magnify = grow
	column.delay = 0.05
	column.light_energy = 2.2
	column.light_color = PyreFx.GOLD_CORE if gold else PyreFx.FLAME
	_skill_fx(column, at, side, PyreFx.FLAME, 30.0 * grow, 0.0, true)
	if column.is_inside_tree():
		_behind_actors(column)
	haze(at, Vector2(70.0, 190.0) * grow, 1.2, 2.2)
	ash(at + Vector2(0.0, -150.0 * grow), 14, Vector2(34.0 * grow, 20.0), 0.8, false, _tone if _tone != &"" else &"fire")


## Parada da suprema, a parte que se vê (o "super flash" dos jogos de luta):
## com [param blackout] o cenário apaga de uma vez por [param seconds], e um
## clarão em cruz abre e fecha em [param at] (a arma de quem solta), com um
## anel fechando sobre ele. O congelamento é do [method GameFeel.superpause].
func superpause(caster: Node2D, at: Vector2, seconds: float, element: StringName, blackout: bool) -> void:
	if blackout:
		dim(caster, 0.9, seconds, 0.04, 0.2)
	var spark := _fire_sheet(&"smooth_super_spark", Vector2.ZERO, SUPER_SPARK_TIME / maxf(seconds, 0.05))
	spark.element = element if element != &"" else &"fire"
	spark.hot = true
	spark.magnify = 1.7
	spark.light_energy = 2.6
	_skill_fx(spark, at, 1.0, PyreFx.FLAME, 40.0, 0.0, true)


## Superflash das habilidades grandes (IV nível 3 e o global do F): o
## cenário apaga por um instante e um clarão sai da espada erguida.
func superflash(at: Vector2, side: float, gold: bool) -> void:
	if is_instance_valid(_owner):
		dim(_owner, 0.88, 0.22)
	var flash := _fire_sheet(&"smooth_star_l", Vector2.ZERO)
	flash.hot = gold
	flash.magnify = 2.4
	flash.angle = randf() * TAU
	flash.light_energy = 2.5
	_skill_fx(flash, at + Vector2(side * 4.0, -58.0), side, PyreFx.FLAME, 30.0, 0.0, true)


## Ar tremendo de calor num retângulo [param size] com a base em [param at].
func haze(at: Vector2, size: Vector2, life: float, power: float = 2.5) -> void:
	var layer := _layer(&"vfx_layer")
	if layer == null or not ElementPalette.is_smooth():
		return
	var node := HeatHazeFx.new()
	node.size = size
	node.life = life
	node.power = power
	layer.add_child(node)
	node.global_position = at


## II · Meia-Lua, liso: a roda de fogo em volta do peito em duas metades. A
## de trás vai para trás dos atores (mais escura), a da frente fica na
## frente; o chão fica com a meia-lua queimada que vira fuligem. Devolve a
## metade da frente (o nó que [method _skill] ainda vai pôr na cena).
func _fire_wheel(at: Vector2, side: float, reach: float, time: float) -> SheetFx:
	var grow := reach / SMOOTH_SPIN_RADIUS
	var speed := 0.48 / time
	var back := _fire_sheet(&"smooth_wheel_back", SideView.CHEST + Vector2(0.0, 4.0), speed)
	back.magnify = grow
	back.light_energy = 0.0
	_skill_fx(back, at, side, PyreFx.FLAME, reach, 0.0, false)
	if back.is_inside_tree():
		_behind_actors(back)
	var scorch := _fire_sheet(&"smooth_scorch_moon", Vector2(0.0, 1.0))
	scorch.magnify = grow
	scorch.delay = time * 0.55
	scorch.light_energy = 0.6
	_skill_fx(scorch, at, side, PyreFx.FLAME, reach, 0.0, false)
	if scorch.is_inside_tree():
		_behind_actors(scorch)
	# Fagulhas cuspidas para fora do disco, para os dois lados.
	var sparks := _burst(at + SideView.CHEST + Vector2(0.0, 4.0))
	if sparks != null:
		sparks.unshaded = true
		sparks.soft(ElementPalette.material(_tone if _tone != &"" else &"fire", false, &"smooth"))
		sparks.emit(16, Color(1, 1, 1), Vector2(side, -0.15), PI, Vector2(110, 230), Vector2(20, 60), 200.0,
			Vector2(0.18, 0.4))
	var front := _fire_sheet(&"smooth_wheel_front", SideView.CHEST + Vector2(0.0, 4.0), speed)
	front.magnify = grow
	front.light_energy = 1.0
	return front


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


## Cinza caindo (ou subindo, [param rise]) numa área de meia-largura
## [param spread].x e altura [param spread].y em volta de [param at], depois
## de [param delay] s. A borda em brasa sai na cor de [param element]. Ver
## [AshFx]. Só no estilo liso dos efeitos.
func ash(at: Vector2, count: int, spread: Vector2, delay: float = 0.0, rise: bool = false,
		element: StringName = &"fire") -> void:
	var layer := _layer(&"vfx_layer")
	if layer == null or not ElementPalette.is_smooth():
		return
	var node := AshFx.new()
	node.count = count
	node.spread = spread
	node.delay = delay
	node.rise = rise
	node.ember = ElementPalette.spark(element, AshFx.EMBER)
	layer.add_child(node)
	node.global_position = at


## Fagulhas puxadas para o herói durante [param time] segundos de carga.
func charge(at: Vector2, color: Color, time: float, radius: float = 46.0, element: StringName = &"",
		hot: bool = false) -> void:
	var node := ChargeFx.new()
	node.element = element
	node.hot = hot
	_skill_fx(node, at, 1.0, color, radius, 0.0, false, time)
	if element != &"" and ElementPalette.is_smooth() and time >= 0.5:
		# Carga longa (Pira): o círculo de brasas acende no chão, a cinza SOBE
		# do chão e o ar começa a tremer.
		var ring := _fire_sheet(&"smooth_ember_ring", Vector2.ZERO, 0.9 / time)
		ring.element = element
		ring.hot = hot
		ring.light_energy = 0.8
		_skill_fx(ring, at, 1.0, color, radius, 0.0, false)
		if ring.is_inside_tree():
			_behind_actors(ring)
		ash(at + Vector2(0.0, -3.0), int(time * 22.0), Vector2(radius * 0.9, 4.0), 0.0, true, element)
		haze(at, Vector2(radius * 2.2, 90.0), time + 0.3, 1.6)


## As três brasas giram em volta do herói e voam para a lâmina erguida
## durante [param time] segundos (carga do F despertado).
func ember_orbit(at: Vector2, side: float, time: float, element: StringName = &"fire") -> void:
	var node := EmberOrbitFx.new()
	node.element = element
	_skill_fx(node, at, side, PyreFx.FLAME, 30.0, 0.0, false, time)


## Escurece o cenário atrás de [param actor] por [param hold] segundos.
func dim(actor: Node2D, strength: float, hold: float, fade_in: float = StageDim.FADE_IN,
		fade_out: float = StageDim.FADE_OUT) -> void:
	var actors := actor.get_parent()
	if actors == null or actors.get_parent() == null:
		return
	var node := StageDim.new()
	node.strength = strength
	node.hold = hold
	node.fade_in = fade_in
	node.fade_out = fade_out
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
