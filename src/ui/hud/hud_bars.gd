extends Control
## Retrato, nome, nível e barras de vida, mana e experiência do herói
## (canto superior esquerdo). Também anuncia o nível novo no meio da tela.
##
## O retrato vem de [PortraitCatalog] pelo id do herói e treme junto com as
## barras quando ele apanha.
##
## A vida perdida fica um instante em claro antes de escoar ("barra fantasma"):
## mostra o tamanho do golpe que acabou de entrar. A mana é cortada em quatro
## quartos de 25: cada um paga um degrau de habilidade (ver [SkillData]).
## As duas barras trazem o número "atual/máximo" escrito por cima e são
## desenhadas por [HudGauge] (moldura, calha, volume).

const HEALTH := Color(0.66, 0.10, 0.09)
const HEALTH_GHOST := Color(0.9, 0.82, 0.7)
const MANA := Color(0.30, 0.46, 0.82)
const MANA_FULL := Color(0.62, 0.78, 1.0)
const XP := Color(0.80, 0.66, 0.30)
## Segundos que o aviso de nível novo fica na tela.
const LEVEL_SHOUT := 2.6
const GHOST_DELAY := 0.45
const NAME := Color(0.82, 0.78, 0.70)
## Lado do retrato na HUD (metade do tamanho guardado: escala exata).
const PORTRAIT_SIZE := 32.0
const PORTRAIT_GAP := 5.0
## Espaço entre uma barra e a de baixo.
const BAR_GAP := 1.0
## Quanto vale cada marca das barras: 25 pontos (um quarto da mana).
const MARK_STEP := 25.0

@export var hero: Hero
## Tamanhos de fora (com a moldura). Vida + mana + experiência somam a
## altura do retrato.
@export var health_size: Vector2 = Vector2(140, 14)
@export var mana_size: Vector2 = Vector2(108, 12)
@export var xp_size: Vector2 = Vector2(108, 4)

var _ghost_ratio: float = 1.0
var _ghost_wait: float = 0.0
var _shake: float = 0.0
## Aviso de nível novo: 1 quando sobe, escoa até 0.
var _level_flash: float = 0.0
var _font: Font


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_font = ThemeDB.fallback_font
	if hero:
		hero.health.damaged.connect(_on_damaged)
		hero.leveled_up.connect(func(_level: int) -> void: _level_flash = 1.0)


func _process(delta: float) -> void:
	if hero == null:
		return
	_shake = maxf(_shake - delta * 5.0, 0.0)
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
	var corner := Vector2(9, 9) + Vector2(randf_range(-2, 2), randf_range(-2, 2)).round() * _shake
	var portrait := Rect2(corner, Vector2.ONE * PORTRAIT_SIZE)
	var accent := hero.data.glow_color
	if _shake > 0.05:
		accent = accent.lerp(HEALTH.lightened(0.3), _shake)
	PortraitFrame.draw(self, portrait, hero.data.id, accent)
	var origin := corner + Vector2(PORTRAIT_SIZE + PORTRAIT_GAP, 0)
	var ratio := _health_ratio()
	var health_rect := Rect2(origin, health_size)
	HudGauge.draw_frame(self, health_rect)
	HudGauge.draw_flat(self, health_rect, _ghost_ratio, HEALTH_GHOST)
	var health_color := HEALTH
	if ratio < 0.35:
		health_color = HEALTH.lightened(0.25 * (0.5 + 0.5 * sin(Time.get_ticks_msec() / 90.0)))
	HudGauge.draw_fill(self, health_rect, ratio, health_color)
	HudGauge.draw_ticks(self, health_rect, hero.health.max_health, MARK_STEP, false)
	HudGauge.draw_value(self, health_rect, _font, hero.health.current_health, hero.health.max_health)

	var mana_rect := Rect2(origin + Vector2(0, health_size.y + BAR_GAP), mana_size)
	var mana_now := hero.mana.max_mana if hero.mana.infinite else hero.mana.current
	var mana_ratio := mana_now / hero.mana.max_mana
	HudGauge.draw_frame(self, mana_rect)
	var mana_color := MANA.lerp(MANA_FULL, 0.5 + 0.5 * sin(Time.get_ticks_msec() / 140.0)) if mana_ratio >= 1.0 else MANA
	HudGauge.draw_fill(self, mana_rect, mana_ratio, mana_color)
	HudGauge.draw_ticks(self, mana_rect, hero.mana.max_mana, MARK_STEP, true)
	HudGauge.draw_value(self, mana_rect, _font, floori(mana_now), roundi(hero.mana.max_mana))

	# Experiência: um fio fino sob a mana; enche até o próximo nível.
	var xp_rect := Rect2(mana_rect.position + Vector2(0, mana_size.y + BAR_GAP), xp_size)
	var xp_needed := HeroProgress.xp_needed(hero.data.id)
	var xp_ratio := float(HeroProgress.xp(hero.data.id)) / xp_needed if xp_needed > 0 else 1.0
	draw_rect(xp_rect, HudGauge.OUTLINE)
	draw_rect(Rect2(xp_rect.position + Vector2.ONE, Vector2((xp_size.x - 2.0) * xp_ratio, xp_size.y - 2.0)),
		XP.lerp(Color.WHITE, _level_flash))

	var label := "NV %d · %s · %s" % [HeroProgress.level(hero.data.id), hero.data.display_name.to_upper(),
		hero.hero_class.title.to_upper()]
	var name_at := Vector2(corner.x, xp_rect.end.y + 10)
	if _level_flash > 0.0:
		var shout := "NÍVEL %d" % HeroProgress.level(hero.data.id)
		var shout_at := Vector2(0, 118)
		draw_string(_font, shout_at + Vector2.ONE, shout, HORIZONTAL_ALIGNMENT_CENTER, size.x, 16, Color(0, 0, 0, 0.8 * _level_flash))
		draw_string(_font, shout_at, shout, HORIZONTAL_ALIGNMENT_CENTER, size.x, 16, Color(XP.lightened(0.3), _level_flash))
		var free := HeroProgress.points_free(hero.data.id)
		if free > 0:
			var hint := "%d ponto%s para gastar na santa" % [free, "" if free == 1 else "s"]
			draw_string(_font, shout_at + Vector2(0, 12), hint, HORIZONTAL_ALIGNMENT_CENTER, size.x, 8, Color(NAME, _level_flash))
	draw_string(_font, name_at + Vector2.ONE, label, HORIZONTAL_ALIGNMENT_LEFT, 260, 8, Color(0, 0, 0, 0.8))
	draw_string(_font, name_at, label, HORIZONTAL_ALIGNMENT_LEFT, 260, 8, NAME)


func _health_ratio() -> float:
	return float(hero.health.current_health) / float(hero.health.max_health)


func _on_damaged(_amount: int, _source: Node) -> void:
	_ghost_wait = GHOST_DELAY
	_shake = 1.0
