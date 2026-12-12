extends Control
## Retrato, nível e barras de vida, mana e experiência do herói
## (canto superior esquerdo). Também anuncia o nível novo no meio da tela.
##
## O retrato vem de [PortraitCatalog] pelo id do herói e treme junto com as
## barras quando ele apanha.
##
## A vida perdida fica um instante em claro antes de escoar ("barra fantasma"):
## mostra o tamanho do golpe que acabou de entrar. A mana é cortada em quatro
## quartos de 25: cada um paga um degrau de habilidade (ver [SkillData]).
## A vida traz o número "atual/máximo" escrito por cima; a mana não tem
## número (lê-se pelos quartos e pelo risco do custo da próxima habilidade).
## As duas são desenhadas por [HudOrnate]: um medalhão redondo de ferro escuro para o
## retrato, com as duas barras saindo dele. O aro pequeno ao lado do medalhão
## mostra o nível do herói.

const HEALTH := Color(0.66, 0.10, 0.09)
const HEALTH_GHOST := Color(0.9, 0.82, 0.7)
const MANA := Color(0.30, 0.46, 0.82)
## Risco do custo da próxima habilidade na barra de mana.
const MANA_GOAL := Color(0.86, 0.94, 1.0)
const MANA_FULL := Color(0.62, 0.78, 1.0)
const XP := Color(0.80, 0.66, 0.30)
## Segundos que o aviso de nível novo fica na tela.
const LEVEL_SHOUT := 2.6
const GHOST_DELAY := 0.45
const NAME := Color(0.82, 0.78, 0.70)
## Fio de ferro em volta da experiência.
const XP_RIM := Color(0.27, 0.25, 0.27)
const XP_BACK := Color(0.03, 0.02, 0.02, 0.95)
## Canto de cima da peça da HUD (moldura + barras) na tela.
const HUD_AT := Vector2(2, 2)
const LEVEL := Color(0.95, 0.82, 0.45)
## Quanto vale cada marca das barras: 25 pontos (um quarto da mana).
const MARK_STEP := 25.0

@export var hero: Hero
@export var xp_size: Vector2 = Vector2(100, 3)

var _ghost_ratio: float = 1.0
var _ghost_wait: float = 0.0
var _shake: float = 0.0
## Aviso de nível novo: 1 quando sobe, escoa até 0.
var _level_flash: float = 0.0
## Distância (px) da ponta da barra de mana até as brasas.
const SIGNATURE_GAP := 22.0
## Distância (px) do pé do vidro da mana até o fio de experiência.
const XP_DROP := 5.0
var _font: Font


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	# A arte da HUD é mais fina que o cenário: reduzida, precisa de filtro liso.
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_font = ThemeDB.fallback_font
	if hero:
		hero.health.damaged.connect(_on_damaged)
		hero.leveled_up.connect(func(_level: int) -> void: _level_flash = 1.0)


func _process(delta: float) -> void:
	if hero == null:
		return
	_shake = maxf(_shake - delta * 5.0, 0.0)
	# Subiu de nível com o nome da sala (ou outro aviso grande) na tela: o
	# "NÍVEL X" espera ele sair em vez de aparecer empilhado embaixo.
	if not _banner_busy():
		_level_flash = maxf(_level_flash - delta / LEVEL_SHOUT, 0.0)
	var ratio := _health_ratio()
	if _ghost_wait > 0.0:
		_ghost_wait -= delta
	elif _ghost_ratio > ratio:
		_ghost_ratio = maxf(_ghost_ratio - delta * 0.6, ratio)
	_ghost_ratio = maxf(_ghost_ratio, ratio)
	queue_redraw()


func _draw() -> void:
	if hero == null:
		return
	var shake := Vector2(randf_range(-2, 2), randf_range(-2, 2)).round() * _shake
	var corner := HUD_AT + shake
	HudOrnate.corner = corner
	var accent := hero.data.glow_color
	if _shake > 0.05:
		accent = accent.lerp(HEALTH.lightened(0.3), _shake)
	HudOrnate.draw_portrait(self, corner, hero.data.id, accent)

	var ratio := _health_ratio()
	var health_tint := Color.WHITE
	if ratio < 0.35:
		health_tint = Color.WHITE.lerp(Color(1.6, 1.3, 1.3), 0.5 + 0.5 * sin(Time.get_ticks_msec() / 90.0))
	HudOrnate.draw_liquid(self, "health", corner, ratio, health_tint)
	HudOrnate.draw_ghost(self, "health", corner, ratio, _ghost_ratio, HEALTH_GHOST)
	HudOrnate.draw_ticks(self, "health", corner, hero.health.max_health, MARK_STEP, 0.3)

	var mana_now := hero.mana.max_mana if hero.mana.is_endless() else hero.mana.current
	var mana_ratio := mana_now / hero.mana.max_mana
	var mana_tint := Color.WHITE
	if mana_ratio >= 1.0:
		mana_tint = Color.WHITE.lerp(Color(1.35, 1.35, 1.5), 0.5 + 0.5 * sin(Time.get_ticks_msec() / 140.0))
	HudOrnate.draw_liquid(self, "mana", corner, mana_ratio, mana_tint)
	HudOrnate.draw_ticks(self, "mana", corner, hero.mana.max_mana, MARK_STEP, 0.7)

	HudOrnate.draw_frame(self, corner)
	_draw_mana_goal(corner)
	HudOrnate.draw_slot(self, "slot", corner, _font, str(HeroProgress.level(hero.data.id)), LEVEL.lerp(Color.WHITE, _level_flash))
	HudOrnate.draw_value(self, "health", corner, _font, hero.health.current_health, hero.health.max_health)

	# Experiência: um fio fino sob a mana; enche até o próximo nível.
	var mana_tube := HudOrnate.tube("mana", corner)
	var xp_rect := Rect2(Vector2(mana_tube.position.x + 2.0, mana_tube.end.y + XP_DROP), xp_size)
	var xp_needed := HeroProgress.xp_needed(hero.data.id)
	var xp_ratio := float(HeroProgress.xp(hero.data.id)) / xp_needed if xp_needed > 0 else 1.0
	draw_rect(xp_rect.grow(0.5), XP_RIM)
	draw_rect(xp_rect, XP_BACK)
	draw_rect(Rect2(xp_rect.position + Vector2.ONE, Vector2((xp_rect.size.x - 2.0) * xp_ratio, xp_rect.size.y - 2.0)),
		XP.lerp(Color.WHITE, _level_flash))
	# Recurso próprio do herói (Brasa do Aurélio): logo depois da ponta da mana.
	var slot := hero.signature.data.awakened_slot if hero.signature.is_active() else 0
	HudSignature.draw(self, Vector2(mana_tube.end.x + SIGNATURE_GAP + HudOrnate.tip_extra(), mana_tube.get_center().y - HudSignature.SIZE * 0.5),
		hero.signature, _font, Controls.skill_key(slot))

	if _level_flash > 0.0 and not _banner_busy():
		var shout := "NÍVEL %d" % HeroProgress.level(hero.data.id)
		var shout_at := Vector2(0, 118)
		draw_string(_font, shout_at + Vector2.ONE, shout, HORIZONTAL_ALIGNMENT_CENTER, size.x, 16, Color(0, 0, 0, 0.8 * _level_flash))
		draw_string(_font, shout_at, shout, HORIZONTAL_ALIGNMENT_CENTER, size.x, 16, Color(XP.lightened(0.3), _level_flash))
		var free := HeroProgress.points_free(hero.data.id)
		if free > 0:
			var hint := "%d ponto%s para gastar na santa" % [free, "" if free == 1 else "s"]
			draw_string(_font, shout_at + Vector2(0, 12), hint, HORIZONTAL_ALIGNMENT_CENTER, size.x, 8, Color(NAME, _level_flash))
	# Modo Deus ligado (teste): lembrete discreto acima da vida.
	if hero.health.undying:
		var god_at := Vector2(HudOrnate.tube("health", corner).position.x + 4.0, corner.y + 16.0)
		draw_string(_font, god_at + Vector2.ONE, "MODO DEUS", HORIZONTAL_ALIGNMENT_LEFT, 260, 7, Color(0, 0, 0, 0.8))
		draw_string(_font, god_at, "MODO DEUS", HORIZONTAL_ALIGNMENT_LEFT, 260, 7, LEVEL)


## Risco na barra de mana: até onde ela precisa encher para pagar a
## habilidade mais barata que ainda não dá para soltar. Some quando todas
## cabem na mana (ou quando ela não acaba, no Refúgio).
func _draw_mana_goal(corner: Vector2) -> void:
	if hero.mana.is_endless():
		return
	var goal := 0.0
	for skill: SkillData in hero.hero_class.skills:
		var cost := skill.mana_cost()
		if cost > hero.mana.current and cost <= hero.mana.max_mana and (goal <= 0.0 or cost < goal):
			goal = cost
	if goal <= 0.0:
		return
	var tube := HudOrnate.tube("mana", corner)
	var x := tube.position.x + tube.size.x * goal / hero.mana.max_mana
	var glow := 0.65 + 0.35 * sin(Time.get_ticks_msec() / 220.0)
	var color := Color(MANA_GOAL, glow)
	draw_rect(Rect2(x - 1.0, tube.position.y, 2.0, tube.size.y), Color(0, 0, 0, 0.6))
	draw_rect(Rect2(x - 0.5, tube.position.y, 1.0, tube.size.y), color)
	# Duas setinhas, em cima e embaixo do vidro, apontando para o risco.
	for side: float in [-1.0, 1.0]:
		var tip := Vector2(x, tube.get_center().y + side * (tube.size.y * 0.5 - 0.5))
		var base := tip + Vector2(0, side * 3.0)
		draw_colored_polygon(PackedVector2Array([tip, base + Vector2(-2.5, 0), base + Vector2(2.5, 0)]), color)


func _banner_busy() -> bool:
	for node: Node in get_tree().get_nodes_in_group(&"hud_banner"):
		if node.has_method(&"banner_busy") and node.call(&"banner_busy"):
			return true
	return false


func _health_ratio() -> float:
	return float(hero.health.current_health) / float(hero.health.max_health)


func _on_damaged(_amount: int, _source: Node) -> void:
	_ghost_wait = GHOST_DELAY
	_shake = 1.0
