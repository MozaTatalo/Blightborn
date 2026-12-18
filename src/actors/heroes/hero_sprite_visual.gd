extends SheetVisual
## Visual do herói com folha de sprites (um lado; o outro é espelhado).
##
## Escuta os sinais do [Hero]; o herói não sabe que este nó existe. A
## jogabilidade manda no tempo: os quadros dos golpes seguem as fases do
## [AttackData] (antecipação, ativo, recuperação) e a esquiva segue a duração
## dela, então mexer nos números do combate não desalinha a animação.
##
## Os efeitos presos ao corpo usam os marcadores da folha ([method
## ActorSheet.marker]): o [WeaponTrail] segue a lâmina de verdade e a
## [ActorGlow] acende na lanterna/velas e na arma carregada.

## Centro do giro da arma (peito), relativo aos pés: o rastro é interpolado
## em arco em volta dele, não em linha reta entre dois quadros.
## Quanto a animação de andar acelera quando faz as vezes da corrida.
const RUN_FALLBACK_SPEED := 1.5
## Pixels subidos por quadro na escada de mão: um ciclo de 8 quadros (duas
## pegadas) cobre uns dois degraus da escada do jogo.
const CLIMB_STEP := 7.5
## Quadro da subida que a chegada ao topo continua (tools/art/import_climb_top.py).
const CLIMB_TOP_FRAME := 6
const SWING_CENTER := Vector2(0.0, -40.0)
const TRAIL_SUBSTEPS := 3
const GHOST := Color(0.55, 0.68, 0.80)
const GHOST_INTERVAL := 0.035
const GHOST_LIFE := 0.25
## Quadros por segundo da labareda da lâmina acesa.
const BLADE_FIRE_FPS := 12.0
const BLADE_EMBER_INTERVAL := 0.06
const BLADE_LIGHT := 1.4

@export var hero: Hero

var _animation: StringName = &"idle"
var _time: float = 0.0
## Tempo desde o início da animação atual.
var _animation_time: float = 0.0
var _time_scale: float = 1.0
var _attack: AttackData
var _ghosts: Array[Dictionary] = []  # { "at": Vector2 (global), "region": Rect2, "left": bool, "life": float }
var _ghost_timer: float = 0.0
## Vultos em brasa (estilo liso, habilidade de fogo): desenhados numa camada
## própria que soma luz, atrás do corpo. Ver [method _draw_ember_ghosts].
var _ember_layer: Node2D
var _trail: WeaponTrail
var _aura: ActorGlow
## Posição (fracionária) no golpe no quadro anterior; < 0 = sem golpe.
var _last_swing: float = -1.0
var _impact_done: bool = false
## Último quadro mostrado, para soltar o passo só na troca de quadro.
var _last_frame: int = -1
## Lâmina em chamas: folha de fogo por cima do corpo (tools/art/gen_blade_fire.py).
## Só existe para herói que tem a folha "<folha>_fire".
var _blade_fire: Sprite2D
var _blade_light: PointLight2D
## Material da labareda sem pintura (teste "Original" do Esc).
var _blade_plain: CanvasItemMaterial
## { frame, phases, animations: nome -> coluna, centers: [[x, y], ...] }.
var _blade_info: Dictionary = {}
var _blade_ember_timer: float = 0.0
## Quadro (dentro da animação) que está na tela: ver [method blade_point].
var _blade_frame: int = 0


func _ready() -> void:
	super()
	# A lanterna do herói clareia os heróis, não os outros atores.
	body.light_mask = SideView.LIGHT_ACTORS | SideView.LIGHT_HEROES
	if hero == null:
		hero = owner as Hero
	hero.animation_requested.connect(_on_animation_requested)
	hero.attack_started.connect(_on_attack_started)
	# Filhos ficam prontos antes do pai: espera o herói resolver seus nós.
	if not hero.is_node_ready():
		await hero.ready
	hero.health.damaged.connect(func(_amount: int, _source: Node) -> void: flash())
	_trail = WeaponTrail.new()
	_trail.name = "WeaponTrail"
	_trail.color = hero.hero_class.trail_color
	add_child(_trail)
	_aura = ActorGlow.new()
	_aura.name = "Aura"
	_aura.color = hero.data.glow_color
	_aura.weapon_color = hero.hero_class.trail_color
	add_child(_aura)
	_setup_blade_fire()
	_ember_layer = Node2D.new()
	_ember_layer.name = "EmberGhosts"
	var glow := ShaderMaterial.new()
	glow.shader = preload("res://src/vfx/silhouette_add.gdshader")
	_ember_layer.material = glow
	_ember_layer.draw.connect(_draw_ember_ghosts)
	add_child(_ember_layer)
	move_child(_ember_layer, body.get_index())


func _process(delta: float) -> void:
	super(delta)
	_time += delta
	_animation_time += delta * _time_scale
	var frame := _current_frame()
	show_frame(_animation, frame, hero.facing)
	if frame != _last_frame:
		_last_frame = frame
		_footstep(frame)
	body.modulate.a = _body_alpha()
	_update_trail()
	_update_aura()
	_update_blade_fire(frame, delta)

	hero.afterimage_time = maxf(hero.afterimage_time - delta, 0.0)
	if _animation == &"dodge" or hero.afterimage_time > 0.0:
		_ghost_timer -= delta
		if _ghost_timer <= 0.0:
			_ghost_timer = GHOST_INTERVAL
			var ember := hero.blade_ablaze() and ElementPalette.is_smooth()
			_ghosts.append({"at": global_position, "region": body.region_rect, "left": facing_left, "life": 1.0,
				"ember": ember})
	for ghost: Dictionary in _ghosts:
		ghost["life"] = float(ghost["life"]) - delta / GHOST_LIFE
	_ghosts = _ghosts.filter(func(ghost: Dictionary) -> bool: return float(ghost["life"]) > 0.0)
	if _ember_layer:
		_ember_layer.queue_redraw()


## Onde está a lâmina agora (posição global; o meio dela no quadro que está
## na tela). Sem lâmina medida neste quadro, o peito. Só para efeitos.
func blade_point() -> Vector2:
	var fallback := global_position + SideView.CHEST
	if sheet == null:
		return fallback
	var starts: Dictionary = _blade_info.get("animations", {})
	var centers: Array = _blade_info.get("centers", [])
	if not starts.has(String(_animation)):
		return fallback
	var column := int(starts[String(_animation)]) + _blade_frame
	if column < 0 or column >= centers.size() or float(centers[column][0]) < 0.0:
		return fallback
	var at := (Vector2(float(centers[column][0]), float(centers[column][1])) - sheet.pivot) * sheet.scale
	if facing_left:
		at.x = -at.x
	return global_position + at


## O quadro que o herói mostra agora, para um efeito desenhar uma cópia
## dele (o vulto de cinza do Passo de Cinza, ver [AshGhostFx]).
func ghost_frame() -> Dictionary:
	if sheet == null or sheet.texture == null:
		return {}
	return {"texture": sheet.texture, "region": body.region_rect, "left": facing_left,
		"pivot": sheet.pivot * sheet.scale, "size": sheet.frame_size * sheet.scale}


func _draw() -> void:
	draw_contact_shadow()
	# Rastro da esquiva: cópias do quadro, esfriando.
	for ghost: Dictionary in _ghosts:
		if ghost.get("ember", false):
			continue
		var pivot := sheet.pivot * sheet.scale
		var size := sheet.frame_size * sheet.scale
		var at: Vector2 = (ghost["at"] as Vector2) - global_position - pivot
		var target := Rect2(at, size)
		if ghost["left"]:
			# Largura negativa só espelha o quadro: o canto continua sendo o
			# de cima à esquerda, então ele é o do quadro já espelhado em
			# volta dos pés.
			target = Rect2(at.x + 2.0 * pivot.x - size.x, at.y, -size.x, size.y)
		draw_texture_rect_region(sheet.texture, target, ghost["region"], Color(GHOST, 0.45 * float(ghost["life"])))


## Vultos em brasa: a silhueta do quadro, cheia da cor do fogo do herói,
## esfriando do laranja para o vermelho escuro (camada que soma luz).
func _draw_ember_ghosts() -> void:
	var tone := ElementPalette.light(_element(), PyreFx.FLAME)
	for ghost: Dictionary in _ghosts:
		if not ghost.get("ember", false):
			continue
		var life := float(ghost["life"])
		var pivot := sheet.pivot * sheet.scale
		var size := sheet.frame_size * sheet.scale
		var at: Vector2 = (ghost["at"] as Vector2) - _ember_layer.global_position - pivot
		var target := Rect2(at, size)
		if ghost["left"]:
			target = Rect2(at.x + 2.0 * pivot.x - size.x, at.y, -size.x, size.y)
		var hot := tone.lerp(Color(0.55, 0.08, 0.03), 1.0 - life)
		_ember_layer.draw_texture_rect_region(sheet.texture, target, ghost["region"], Color(hot, 0.7 * life))


# --- Efeitos presos ao corpo ---------------------------------------------------

## Alimenta o rastro com a posição da arma do fim da antecipação até o começo
## da recuperação (a arma passa do ponto antes de voltar).
func _update_trail() -> void:
	if _trail == null:
		return
	var counts := sheet.phases(_animation) if _is_attacking() else []
	if counts.size() != 3 or not sheet.has_marker(&"weapon_tip") or hero.hero_class.ranged:
		_last_swing = -1.0
		return
	# Z em chamas (liso): a fita é o fogo preso à lâmina (ver WeaponTrail.fire).
	var tone := _element()
	_trail.set_fire(hero.blade_ablaze() and ElementPalette.is_smooth() and tone != &"" and _animation != &"attack_run",
		tone if tone != &"" else &"fire")
	var swing := _attack_position()
	var from := float(counts[0]) - 0.5
	var to := float(counts[0] + counts[1]) + 1.0
	if swing >= from and swing <= to:
		var start := maxf(_last_swing, from) if _last_swing >= 0.0 else swing
		for step: int in range(1, TRAIL_SUBSTEPS + 1):
			var at := lerpf(start, swing, float(step) / TRAIL_SUBSTEPS)
			_trail.add_sample(global_position + _weapon_point(&"weapon_base", at), global_position + _weapon_point(&"weapon_tip", at))
		if _attack.heavy and not _impact_done and swing >= float(counts[0]) + 1.0:
			_impact_done = true
			_heavy_impact()
	_last_swing = swing


## Marcador da arma numa posição fracionária do golpe: nos cortes, gira em
## arco em volta do peito entre o quadro atual e o próximo.
func _weapon_point(marker_name: StringName, swing: float) -> Vector2:
	var centered := maxf(swing - 0.5, 0.0)
	var frame := int(centered)
	var a := marker_at(marker_name, _animation, frame) - SWING_CENTER
	var b := marker_at(marker_name, _animation, frame + 1) - SWING_CENTER
	var t := centered - float(frame)
	if _attack.heavy:
		return SWING_CENTER + a.lerp(b, t)  # golpe de cima para baixo: desce reto
	return SWING_CENTER + Vector2.from_angle(lerp_angle(a.angle(), b.angle(), t)) * lerpf(a.length(), b.length(), t)


## O golpe pesado bate no chão: anel, poeira e faíscas onde a arma desce.
func _heavy_impact() -> void:
	var ground := hero.facing * (hero.hero_class.reach + 6.0)
	var at := hero.global_position + ground
	Vfx.ring(at, Color(hero.hero_class.trail_color, 0.8), 30.0)
	Vfx.dust(at, 7)
	Vfx.sparks(at + Vector2(0, -4), Vector2.UP, 5)


## Monta a camada de fogo da lâmina, se a folha do herói tiver uma.
func _setup_blade_fire() -> void:
	var path := sheet_path + "_fire"
	if not ResourceLoader.exists(path + ".png") or not ResourceLoader.exists(path + ".json"):
		return
	var json := load(path + ".json") as JSON
	if json == null or not (json.data is Dictionary):
		return
	_blade_info = json.data
	_blade_fire = Sprite2D.new()
	_blade_fire.name = "BladeFire"
	_blade_fire.texture = load(path + ".png") as Texture2D
	_blade_fire.region_enabled = true
	_blade_fire.centered = false
	_blade_fire.visible = false
	# O fogo não espera a luz da cena: brilha no escuro.
	_blade_plain = CanvasItemMaterial.new()
	_blade_plain.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	_blade_fire.material = _blade_plain
	add_child(_blade_fire)
	move_child(_blade_fire, body.get_index() + 1)
	_blade_light = PointLight2D.new()
	_blade_light.range_item_cull_mask = SideView.LIGHT_ALL
	_blade_light.name = "BladeLight"
	_blade_light.texture = SkillFx.glow_texture()
	_blade_light.color = PyreFx.FLAME
	_blade_light.energy = 0.0
	_blade_light.scale = Vector2.ONE * 2.6
	add_child(_blade_light)


## Mostra o quadro de fogo que casa com o quadro do corpo enquanto uma
## habilidade de fogo toca; a labareda troca sozinha para o fogo tremer.
func _update_blade_fire(frame: int, delta: float) -> void:
	_blade_frame = frame
	if _blade_fire == null:
		return
	var starts: Dictionary = _blade_info.get("animations", {})
	var lit := hero.blade_ablaze() and starts.has(String(_animation)) and _animation != &"dead"
	# Liso: no avanço a faixa do cometa (CometFx) é o fogo; o rastro desenhado
	# na folha da lâmina viraria uma barra por cima do corpo.
	if lit and _animation == &"attack_run" and ElementPalette.is_smooth():
		lit = false
	_blade_fire.visible = lit
	_blade_light.energy = move_toward(_blade_light.energy, BLADE_LIGHT if lit else 0.0, delta * 9.0)
	if not lit:
		return
	# A labareda é pintada pelo elemento do herói (ver ElementPalette).
	var element := _element()
	if element != &"":
		# Estilo liso: a mesma folha, borrada e pintada pela rampa lisa.
		var smooth := ElementPalette.is_smooth()
		var painted := ElementPalette.material(element, false, &"soft" if smooth else &"drawn")
		_blade_fire.material = painted if painted != null else _blade_plain
		_blade_fire.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR if smooth else CanvasItem.TEXTURE_FILTER_PARENT_NODE
		_blade_light.color = ElementPalette.light(element, PyreFx.FLAME)
	var size := sheet.frame_size
	var column := int(starts[String(_animation)]) + frame
	var phases := int(_blade_info.get("phases", 1))
	var phase := int(_time * BLADE_FIRE_FPS) % phases
	# A folha vem em faixas de "wrap" colunas, cada uma com as suas linhas de labareda.
	var wrap := int(_blade_info.get("wrap", 0))
	var band := column / wrap if wrap > 0 else 0
	var cell := column % wrap if wrap > 0 else column
	_blade_fire.region_rect = Rect2(cell * size.x, (band * phases + phase) * size.y, size.x, size.y)
	_blade_fire.flip_h = body.flip_h
	_blade_fire.offset = body.offset
	_blade_fire.scale = body.scale
	var centers: Array = _blade_info.get("centers", [])
	if column >= centers.size() or float(centers[column][0]) < 0.0:
		return
	var at := (Vector2(float(centers[column][0]), float(centers[column][1])) - sheet.pivot) * sheet.scale
	if facing_left:
		at.x = -at.x
	_blade_light.position = at
	_blade_ember_timer -= delta
	if _blade_ember_timer <= 0.0:
		_blade_ember_timer = BLADE_EMBER_INTERVAL
		Vfx.embers(global_position + at + Vector2(randf_range(-9.0, 9.0), randf_range(-5.0, 5.0)), 1, element)


func _element() -> StringName:
	return hero.data.element if hero.data != null else &""


func _update_aura() -> void:
	if _aura == null:
		return
	# Folha sem marcadores (personagem importado) não tem onde acender a luz.
	_aura.enabled = _animation != &"dead" and sheet.has_marker(&"glow")
	var frame := _current_frame()
	if sheet.has_marker(&"glow"):
		_aura.glow_at = marker_at(&"glow", _animation, frame)
		_aura.lit = sheet.marker_lit(&"glow", _animation, frame)
	_aura.weapon_at = marker_at(&"weapon_tip", _animation, frame)
	# A arma acende enquanto o golpe pesado é erguido e apaga logo depois.
	var target := 0.0
	if _is_attacking() and _attack.heavy:
		var since_active := _animation_time - _attack.windup
		target = clampf(_animation_time / _attack.windup, 0.0, 1.0) if since_active < 0.0 else maxf(1.0 - since_active / 0.18, 0.0)
	_aura.charge = target


# --- Auxiliares ----------------------------------------------------------------

func _is_attacking() -> bool:
	return _attack != null and String(_animation).begins_with("attack")


## Habilidade que pediu para seguir as fases da batida (ver
## [method ActorSheet.follows_beat]): todo desenho dela aparece, no tempo certo.
func _follows_beat() -> bool:
	return _attack != null and _attack.animation == _animation and sheet.follows_beat(_animation)


func _current_frame() -> int:
	if _is_attacking() or _follows_beat():
		return _attack_frame()
	match _animation:
		&"dodge":
			return sheet.frame_at_progress(_animation, _animation_time / hero.dodge_duration)
		&"hurt":
			return sheet.frame_at_progress(_animation, _animation_time / hero.hurt_stun)
		&"getup":
			return sheet.frame_at_progress(_animation, _animation_time / hero.getup_time)
		&"climb":
			return _climb_frame()
	return sheet.frame_at(_animation, _animation_time)


## Quadro da subida pela altura do herói: anda junto com o corpo, para quando
## ele para e volta quando ele desce. Vale igual para quem é visto pela rede.
func _climb_frame() -> int:
	var count := sheet.frame_count(&"climb")
	var at := hero.global_position
	var ladder := Ladder.near(hero, at, 4.0, 4.0)
	if ladder == null:
		return posmod(int(floorf(-at.y / CLIMB_STEP)), count)
	# Contado a partir do ponto em que a chegada ao topo começa, que mostra o
	# quadro CLIMB_TOP_FRAME: subir para a beira (e descer dela) não dá salto.
	var from_top := ladder.top_y() + ClimbTopState.reach() - at.y
	return posmod(CLIMB_TOP_FRAME + int(floorf(from_top / CLIMB_STEP)), count)


## Quadro do golpe a partir da fase em que ele está.
func _attack_frame() -> int:
	var counts := sheet.phases(_animation)
	if counts.size() != 3:
		return sheet.frame_at_progress(_animation, _animation_time / _attack.total_duration())
	return clampi(int(_attack_position()), 0, sheet.frame_count(_animation) - 1)


## Posição fracionária no golpe, em quadros (2.5 = meio do terceiro quadro).
## Cada fase do [AttackData] estica ou encolhe os quadros dela.
func _attack_position() -> float:
	var counts := sheet.phases(_animation)
	var durations: Array[float] = [_attack.windup, _attack.active, _attack.recovery]
	var time := _animation_time
	var first := 0.0
	for phase: int in 3:
		var frames := float(counts[phase])
		if time < durations[phase] or phase == 2:
			var progress := time / maxf(durations[phase], 0.001)
			return first + minf(progress * frames, frames - 0.001)
		time -= durations[phase]
		first += frames
	return first


## Som e poeira do passo quando o quadro é um dos que o pé toca o chão.
func _footstep(frame: int) -> void:
	if not (_animation == &"move" or _animation == &"run") or not hero.is_on_floor():
		return
	if not sheet.steps(_animation).has(float(frame)) and not sheet.steps(_animation).has(frame):
		return
	var sprinting := _animation == &"run"
	Sfx.play(Sfx.footstep(), -11.0 if sprinting else -14.0)
	Vfx.dust(hero.global_position, 4 if sprinting else 2)


## Transparência da esquiva e piscar da invulnerabilidade pós-dano.
func _body_alpha() -> float:
	if _animation == &"dodge":
		return 0.6
	if hero.is_in_mercy() and not hero.is_down() and fmod(_time, 0.12) < 0.06:
		return 0.35
	return 1.0


func _on_animation_requested(animation: StringName) -> void:
	# Folha sem animação de queda: usa a de pulo.
	if animation == &"fall" and not sheet.has_animation(animation):
		animation = &"jump"
	# Folha sem animação de pulo: usa a de andar.
	if animation == &"jump" and not sheet.has_animation(animation):
		animation = &"move"
	# Folha sem animação de corrida: usa a de andar, mais depressa.
	_time_scale = 1.0
	if animation == &"run" and not sheet.has_animation(animation):
		animation = &"move"
		_time_scale = RUN_FALLBACK_SPEED
	# Folha sem golpe no ar: usa o primeiro golpe do chão.
	if (animation == &"attack_air" or animation == &"attack_run") and not sheet.has_animation(animation):
		animation = &"attack_1"
	# Folha sem a pose do mergulho: usa o golpe no ar.
	if animation == &"attack_down_air" and not sheet.has_animation(animation):
		animation = &"attack_air"
	# Folha sem as animações de derrubado: voa com a de dano, fica caído com
	# o último quadro da de morte e levanta com a de parado.
	if animation == &"knockdown_air" and not sheet.has_animation(animation):
		animation = &"hurt"
	if animation == &"knockdown" and not sheet.has_animation(animation):
		animation = &"dead"
	if animation == &"getup" and not sheet.has_animation(animation):
		animation = &"idle"
	# Escada de mão: parado ou subindo é a mesma animação; o quadro sai da
	# altura na escada (ver _climb_frame), então parar congela o quadro.
	if animation == &"climb_idle" and not sheet.has_animation(animation):
		animation = &"climb"
	if animation == &"climb" and not sheet.has_animation(animation):
		animation = &"jump"
	if not sheet.has_animation(animation):
		return
	hero.animated_steps = not sheet.steps(animation).is_empty()
	if animation != _animation or String(animation).begins_with("attack"):
		_animation_time = hero.animation_start
	_animation = animation
	_last_frame = -1
	match animation:
		&"dodge":
			squash = Vector2(1.2, 0.8)
		&"hurt":
			squash = Vector2(0.8, 1.2)


func _on_attack_started(attack: AttackData) -> void:
	_attack = attack
	_animation_time = 0.0
	_last_swing = -1.0
	_impact_done = false
	_trail.clear()
	_trail.heavy = attack.heavy
	squash = Vector2(0.9, 1.08) if not attack.heavy else Vector2(0.82, 1.18)
