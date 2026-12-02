extends Control
## Retrato, nome, nível e barras de vida, fôlego, mana e experiência do herói
## (canto superior esquerdo). Também anuncia o nível novo no meio da tela.
##
## O retrato vem de [PortraitCatalog] pelo id do herói e treme junto com as
## barras quando ele apanha.
##
## A vida perdida fica um instante em claro antes de escoar ("barra fantasma"):
## mostra o tamanho do golpe que acabou de entrar. A mana é cortada em quatro
## quartos: cada um paga um degrau de habilidade (ver [SkillData]).

const FRAME := Color(0.04, 0.03, 0.03, 0.9)
const HEALTH := Color(0.62, 0.08, 0.08)
const HEALTH_GHOST := Color(0.9, 0.82, 0.7)
const STAMINA := Color(0.62, 0.66, 0.30)
const STAMINA_EMPTY := Color(0.5, 0.2, 0.15)
const MANA := Color(0.30, 0.46, 0.82)
const MANA_FULL := Color(0.62, 0.78, 1.0)
const XP := Color(0.80, 0.66, 0.30)
## Segundos que o aviso de nível novo fica na tela.
const LEVEL_SHOUT := 2.6
const GHOST_DELAY := 0.45
const NAME := Color(0.82, 0.78, 0.70)
## Lado do retrato na HUD (metade do tamanho guardado: escala exata).
const PORTRAIT_SIZE := 32.0
const PORTRAIT_GAP := 7.0

@export var hero: Hero
@export var health_size: Vector2 = Vector2(110, 7)
@export var stamina_size: Vector2 = Vector2(84, 4)
@export var mana_size: Vector2 = Vector2(84, 4)
@export var xp_size: Vector2 = Vector2(84, 2)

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
	var origin := corner + Vector2(PORTRAIT_SIZE + PORTRAIT_GAP, 1)
	var ratio := _health_ratio()
	draw_rect(Rect2(origin - Vector2.ONE, health_size + Vector2(2, 2)), FRAME)
	draw_rect(Rect2(origin, Vector2(health_size.x * _ghost_ratio, health_size.y)), HEALTH_GHOST)
	var health_color := HEALTH
	if ratio < 0.35:
		health_color = HEALTH.lightened(0.25 * (0.5 + 0.5 * sin(Time.get_ticks_msec() / 90.0)))
	draw_rect(Rect2(origin, Vector2(health_size.x * ratio, health_size.y)), health_color)
	draw_rect(Rect2(origin, Vector2(health_size.x * ratio, 1)), health_color.lightened(0.3))

	var stamina_origin := origin + Vector2(0, health_size.y + 3)
	var stamina_ratio := hero.stamina.current / hero.stamina.max_stamina
	draw_rect(Rect2(stamina_origin - Vector2.ONE, stamina_size + Vector2(2, 2)), FRAME)
	if stamina_ratio <= 0.0:
		draw_rect(Rect2(stamina_origin, stamina_size), Color(STAMINA_EMPTY, 0.6))
	draw_rect(Rect2(stamina_origin, Vector2(stamina_size.x * stamina_ratio, stamina_size.y)), STAMINA)
	var mana_origin := stamina_origin + Vector2(0, stamina_size.y + 3)
	var mana_ratio := 1.0 if hero.mana.infinite else hero.mana.current / hero.mana.max_mana
	draw_rect(Rect2(mana_origin - Vector2.ONE, mana_size + Vector2(2, 2)), FRAME)
	var mana_color := MANA.lerp(MANA_FULL, 0.5 + 0.5 * sin(Time.get_ticks_msec() / 140.0)) if mana_ratio >= 1.0 else MANA
	draw_rect(Rect2(mana_origin, Vector2(mana_size.x * mana_ratio, mana_size.y)), mana_color)
	for quarter: int in range(1, 4):
		var x := mana_origin.x + roundf(mana_size.x * quarter / 4.0)
		draw_rect(Rect2(x, mana_origin.y, 1, mana_size.y), FRAME)

	# Experiência: um fio fino sob a mana; enche até o próximo nível.
	var xp_origin := mana_origin + Vector2(0, mana_size.y + 3)
	var xp_needed := HeroProgress.xp_needed(hero.data.id)
	var xp_ratio := float(HeroProgress.xp(hero.data.id)) / xp_needed if xp_needed > 0 else 1.0
	draw_rect(Rect2(xp_origin - Vector2.ONE, xp_size + Vector2(2, 2)), FRAME)
	draw_rect(Rect2(xp_origin, Vector2(xp_size.x * xp_ratio, xp_size.y)), XP.lerp(Color.WHITE, _level_flash))

	var label := "NV %d · %s · %s" % [HeroProgress.level(hero.data.id), hero.data.display_name.to_upper(),
		hero.hero_class.title.to_upper()]
	var name_at := xp_origin + Vector2(0, xp_size.y + 11)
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
