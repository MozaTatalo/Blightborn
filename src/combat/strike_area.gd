class_name StrikeArea
extends Hitbox
## Acerto solto no mundo: área de habilidade ou projétil (ver [SkillStrike]).
##
## Nasce pelo [method spawn], acerta cada alvo uma vez e some sozinho. Como
## é um [Hitbox], inimigos e componentes o tratam igual a um golpe comum.
##
## O nó fica aos pés de quem solta; a forma de colisão sobe até a altura do
## corpo. Projéteis voam em linha reta, sem gravidade.

## Tempo (s) que uma área fica ligada.
const AREA_LIFE := 0.12
const ENEMY_HURTBOX_MASK := 16
## Folha da onda de corte (tools/art/gen_fx.py).
const WAVE: Texture2D = preload("res://assets/vfx/wave.png")
const WAVE_FIRE: Texture2D = preload("res://assets/vfx/wave_fire.png")
## Liso: a onda de fogo vira uma roda em pé que rola no chão (II nível 3).
const WHEEL_SMOOTH: Texture2D = preload("res://assets/vfx/smooth/smooth_wheel_roll.png")
const WHEEL_FRAMES := 8
## Liso: a meia-lua do Contrafogo, em pé, voando na altura do peito.
const CRESCENT_SMOOTH: Texture2D = preload("res://assets/vfx/smooth/smooth_wave.png")
const CRESCENT_FRAMES := 6
## Tamanho (px) da meia-lua no jogo e o trecho final (px) em que ela apaga.
const CRESCENT_SIZE := Vector2(40.0, 68.0)
const CRESCENT_FADE := 60.0
## Raio da roda no jogo (px) e o quanto ela anda a cada meia volta da folha.
const WHEEL_RADIUS := 17.0
const WAVE_FRAMES := 6
## Passo (px) entre as brasas que a onda de fogo deixa para trás.
const EMBER_STEP := 14.0

var strike: SkillStrike
var color: Color = Color.WHITE

var _direction: Vector2 = Vector2.RIGHT
var _travelled: float = 0.0
var _life: float = AREA_LIFE
## Onda de fogo no estilo liso dos efeitos (ver [ElementPalette]).
var _smooth: bool = false


## Cria o acerto [param data] de [param from] (o herói), mirado em
## [param aim] (direção em tela), com o dano já calculado.
## [param cosmetic]: só o efeito, sem acertar ninguém (golpe de outro jogador).
## [param sweep]: área que a arma varre no desenho do golpe (relativa aos pés
## de quem solta, olhando para a direita). O acerto junta essa área ao
## círculo dele, para pegar em tudo que a lâmina toca na tela.
static func spawn(from: Node2D, data: SkillStrike, aim: Vector2, final_damage: int, final_knockback: float,
		tint: Color, cosmetic: bool = false, sweep: Rect2 = Rect2()) -> StrikeArea:
	var layer := Scope.first(from, &"vfx_layer")
	var parent: Node = layer if layer != null else from.get_parent()
	var area := StrikeArea.new()
	area.strike = data
	area.attacker = from
	area.color = tint
	area.collision_layer = 0
	area.collision_mask = ENEMY_HURTBOX_MASK
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = data.radius
	shape.shape = circle
	shape.position = SideView.CHEST
	area.add_child(shape)
	# Leques abrem para cima e para baixo da mira.
	area._direction = aim.rotated(deg_to_rad(data.spread)).normalized()
	parent.add_child(area)
	match data.shape:
		SkillStrike.Shape.AROUND:
			area.global_position = from.global_position
		_:
			area.global_position = from.global_position + area._direction * data.distance
	if sweep.has_area() and data.damage > 0 and data.shape != SkillStrike.Shape.BOLT:
		area._add_sweep(sweep, from.global_position - area.global_position)
	area.affliction = data.affliction
	area.knockdown = data.knocks_down
	area.launch = data.launch
	area.juggle = data.juggle
	area.displace = data.displace
	# Acerto sem dano é só cenografia (risco no ar, chamas de enfeite).
	if data.damage > 0 and not cosmetic:
		area.activate(final_damage, final_knockback, data.heavy)
	area._announce()
	return area


func _ready() -> void:
	super()
	var mat := CanvasItemMaterial.new()
	# A onda é folha de pixel art opaca; o resto brilha somando luz.
	if strike == null or not _is_wave():
		mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	mat.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	material = mat
	if strike != null and _is_fire_wave() and not ElementPalette.is_off():
		# Onda de fogo: pintada pela rampa do elemento (ver ElementPalette).
		_smooth = ElementPalette.is_smooth()
		material = ElementPalette.material(&"fire", false, &"smooth" if _smooth else &"drawn")
		if _smooth:
			texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	hit_landed.connect(_on_hit_landed)


func _physics_process(delta: float) -> void:
	if strike.shape == SkillStrike.Shape.BOLT:
		var step := strike.speed * delta
		global_position += _direction * step
		if _is_fire_wave() and int(_travelled / EMBER_STEP) != int((_travelled + step) / EMBER_STEP):
			Vfx.embers(global_position + SideView.CHEST + Vector2(0.0, randf_range(-20.0, 20.0)), 2, &"fire")
			# A onda de fogo vai deixando o chão por onde passa queimando (a
			# meia-lua do Contrafogo voa alto: não queima o chão).
			if strike.fx == &"fire_wave" and int(_travelled / EMBER_STEP) % 3 == 0:
				Vfx.fire_lick(global_position, 1.0, PackedVector2Array([Vector2.ZERO]), 1.3, 0.3)
		_travelled += step
		if _travelled >= strike.reach:
			if strike.fx == &"fire_wave" and _smooth:
				# A roda estoura onde acaba (no último da fila).
				var end := global_position + Vector2(0.0, -WHEEL_RADIUS)
				Vfx.smooth_burst(end, -1.0 if _direction.x < 0.0 else 1.0, &"fire", true)
				Vfx.ash(end, 6, Vector2(16.0, 10.0), 0.3)
			queue_free()
		queue_redraw()
		return
	_life -= delta
	if _life <= 0.0:
		queue_free()


func _draw() -> void:
	if strike.shape != SkillStrike.Shape.BOLT:
		return
	var lift := SideView.CHEST
	if _is_wave():
		# Onda de corte: uma lua em pé, em pixel art, que voa de frente.
		var fire := _is_fire_wave()
		var sheet := WAVE_FIRE if fire else WAVE
		var tint := Color.WHITE if fire else color
		var cell := Vector2(sheet.get_width() / float(WAVE_FRAMES), sheet.get_height())
		var frame := int(_travelled / strike.speed * 14.0) % WAVE_FRAMES
		var nose := strike.radius + 3.0
		var region := Rect2(frame * cell.x, 0, cell.x, cell.y)
		if fire and _smooth:
			if strike.fx == &"fire_backdraft":
				_draw_crescent()
			else:
				_draw_wheel()
			return
		if _direction.x < 0.0:
			var corner := (lift + Vector2(-nose, -cell.y * 0.5)).round()
			draw_texture_rect_region(sheet, Rect2(corner + Vector2(cell.x, 0.0), Vector2(-cell.x, cell.y)), region, tint)
		else:
			draw_texture_rect_region(sheet, Rect2((lift + Vector2(nose - cell.x, -cell.y * 0.5)).round(), cell), region, tint)
		return
	# Projétil: um traço claro com cauda, na altura do corpo.
	var tail := -_direction * (10.0 + strike.radius)
	draw_line(lift + tail, lift, Color(color, 0.55), maxf(strike.radius * 0.5, 2.0))
	draw_line(lift + tail * 0.4, lift, Color(1, 1, 1, 0.9), 1.0)
	draw_circle(lift, maxf(strike.radius * 0.45, 1.5), Color(color, 0.9))


## Liso: a roda de fogo rolando, com o pé no chão; gira pelo caminho andado
## (a folha dá meia volta em 8 quadros) e espelha indo para a esquerda.
func _draw_wheel() -> void:
	var cell := Vector2(WHEEL_SMOOTH.get_width() / float(WHEEL_FRAMES), WHEEL_SMOOTH.get_height())
	var frame := int(_travelled / (PI * WHEEL_RADIUS) * WHEEL_FRAMES) % WHEEL_FRAMES
	var region := Rect2(frame * cell.x, 0.0, cell.x, cell.y)
	# Centro do aro no quadro da folha (gen_smooth_fx.wheel_roll: 46, 32).
	var anchor := Vector2(46.0, 32.0)
	var mirror := -1.0 if _direction.x < 0.0 else 1.0
	draw_set_transform(Vector2(0.0, -WHEEL_RADIUS - 1.0), 0.0, Vector2(mirror / 3.0, 1.0 / 3.0))
	draw_texture_rect_region(WHEEL_SMOOTH, Rect2(-anchor * 3.0, cell), region)
	draw_set_transform(Vector2.ZERO)


## Liso: o gancho do Contrafogo (uma meia-lua de barriga para a frente, na
## altura do peito) na ponta da corrente de brasa que sai da lâmina. Nasce
## pequeno, cresce no primeiro palmo e apaga no fim do caminho.
func _draw_crescent() -> void:
	var cell := Vector2(CRESCENT_SMOOTH.get_width() / float(CRESCENT_FRAMES), CRESCENT_SMOOTH.get_height())
	var frame := int(_travelled / strike.speed * 16.0) % CRESCENT_FRAMES
	var grow := lerpf(0.55, 1.0, clampf(_travelled / 40.0, 0.0, 1.0))
	var fade := clampf((strike.reach - _travelled) / CRESCENT_FADE, 0.0, 1.0)
	var mirror := -1.0 if _direction.x < 0.0 else 1.0
	var size := CRESCENT_SIZE * grow
	# A corrente de brasa: da lâmina de quem lançou até o gancho, solta e
	# ondulando enquanto ele voa.
	if is_instance_valid(attacker) and attacker is Node2D:
		var head := SideView.CHEST + Vector2(mirror * (strike.radius - 10.0), 0.0)
		var holder := attacker as Node2D
		var hand := FireTether.hand(holder)
		# O gancho que sai para as costas (nível 3) parte do peito: saindo da
		# lâmina, a corrente atravessaria o corpo dele.
		var facing: Variant = holder.get(&"facing")
		if facing is Vector2 and (facing as Vector2).x * mirror < 0.0:
			hand = holder.global_position + SideView.CHEST
		FireTether.draw(self, to_local(hand), head, _travelled / strike.speed, 1.0, fade)
	draw_set_transform(SideView.CHEST + Vector2(mirror * (strike.radius + 4.0), 0.0), 0.0, Vector2(mirror, 1.0))
	# A barriga da lua fica na ponta da frente (borda direita do quadro).
	draw_texture_rect_region(CRESCENT_SMOOTH, Rect2(-size.x, -size.y * 0.5, size.x, size.y),
		Rect2(frame * cell.x, 0.0, cell.x, cell.y), Color(1, 1, 1, fade))
	draw_set_transform(Vector2.ZERO)


## Junta ao acerto a área que a arma varre: na frente para um acerto à
## frente, dos dois lados para um acerto em volta. [param feet]: pés de quem
## solta, relativos a este nó.
func _add_sweep(sweep: Rect2, feet: Vector2) -> void:
	var sides: Array[float] = [-1.0 if _direction.x < 0.0 else 1.0]
	if strike.shape == SkillStrike.Shape.AROUND:
		sides = [-1.0, 1.0]
	for side: float in sides:
		var rect := RectangleShape2D.new()
		rect.size = sweep.size
		var shape := CollisionShape2D.new()
		shape.shape = rect
		var center := sweep.get_center()
		shape.position = feet + Vector2(side * center.x, center.y)
		add_child(shape)


## Efeito de quando o acerto nasce.
func _announce() -> void:
	SkillSounds.announce(self, strike.visual(), strike.fx_time, strike.sound, Affliction.is_fire(strike.affliction))
	if strike.shape == SkillStrike.Shape.BOLT:
		return
	# O nó de um acerto à frente nasce deslocado: o efeito volta aos pés do herói.
	var feet := global_position - _direction * strike.distance if strike.shape == SkillStrike.Shape.FRONT else global_position
	var side := -1.0 if _direction.x < 0.0 else 1.0
	var kind := strike.visual()
	# Efeito em chamas não leva a cor da classe: estilhaços e luz são de fogo.
	var fiery := String(kind).begins_with("fire_")
	if fiery:
		color = ElementPalette.spark(&"fire", PyreFx.FLAME)
	Vfx.skill(kind, feet, side, color, strike.radius, strike.distance if strike.shape == SkillStrike.Shape.FRONT else 0.0,
		strike.heavy, strike.fx_time, &"", attacker as Node2D)
	if kind in [&"scar", &"fire_scar", &"none", &"fire_x", &"fire_grave", &"fire_comet", &"fire_slit",
			&"fire_nick_down", &"fire_nick_up"]:
		return
	# Os golpes grandes sacodem a tela mesmo sem acertar ninguém.
	match kind:
		&"cleave", &"fire_cleave", &"quake", &"fire_iaido":
			GameFeel.shake(0.45)
		&"fire_graves":
			GameFeel.shake(0.7)
			GameFeel.hitstop(0.08)
		&"eruption":
			GameFeel.shake(0.8)
			GameFeel.hitstop(0.10)
		&"inferno":
			GameFeel.shake(1.0)
			GameFeel.hitstop(0.18)
		&"gold_pyre":
			GameFeel.shake(0.6)
		&"gold_inferno":
			GameFeel.shake(1.0)
			GameFeel.hitstop(0.18)
		&"fire_global":
			# Tremor próprio do global: a maior pausa e o maior tremor do jogo.
			GameFeel.hitstop(0.30)
			GameFeel.shake(1.6)
	var burst_at := feet + Vector2(side * strike.distance, -6.0)
	Vfx.shards(burst_at, color, 10 if strike.heavy else 4)
	if strike.heavy:
		Vfx.dust(feet + Vector2(side * strike.distance, 0.0), 6)
	if Affliction.is_fire(strike.affliction):
		Vfx.embers(burst_at, 10, &"fire")
	elif fiery:
		Vfx.embers(burst_at, 5, &"fire")


func _is_wave() -> bool:
	return strike.fx == &"wave" or _is_fire_wave()


## Onda de fogo: a roda que rola (fire_wave) ou a meia-lua do Contrafogo.
func _is_fire_wave() -> bool:
	return strike.fx == &"fire_wave" or strike.fx == &"fire_backdraft"


func _on_hit_landed(hurtbox: Hurtbox) -> void:
	if strike.shape == SkillStrike.Shape.BOLT and not strike.pierce:
		Vfx.shards(global_position + SideView.CHEST, color, 4)
		queue_free()
