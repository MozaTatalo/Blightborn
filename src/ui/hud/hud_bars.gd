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
## desenhadas por [HudOrnate] (bola de ossos entrelaçados e tubo de vidro); o retrato
## fica dentro de uma moldura de ossos entrelaçados, com as barras coladas nela.

const HEALTH := Color(0.66, 0.10, 0.09)
const HEALTH_GHOST := Color(0.9, 0.82, 0.7)
const MANA := Color(0.30, 0.46, 0.82)
const MANA_FULL := Color(0.62, 0.78, 1.0)
const XP := Color(0.80, 0.66, 0.30)
## Segundos que o aviso de nível novo fica na tela.
const LEVEL_SHOUT := 2.6
const GHOST_DELAY := 0.45
const NAME := Color(0.82, 0.78, 0.70)
const XP_BACK := Color(0.03, 0.02, 0.02, 0.95)
## Canto de cima da moldura do retrato na tela.
const FRAME_AT := Vector2(3, 2)
## A moldura é desenhada na metade do tamanho da arte.
const FRAME_SCALE := 0.5
## O vão da moldura, onde o retrato aparece (a partir do canto dela).
const FRAME_HOLE := Rect2(12, 12, 35, 35)
## Onde cada barra começa, a partir do canto da moldura: a bola de ossos
## encosta na moldura, como se saísse dela.
const HEALTH_AT := Vector2(54, 1)
const MANA_AT := Vector2(54, 29)
const NAME_AT := Vector2(4, 73)
## Quanto vale cada marca das barras: 25 pontos (um quarto da mana).
const MARK_STEP := 25.0

@export var hero: Hero
@export var xp_size: Vector2 = Vector2(70, 3)

var _ghost_ratio: float = 1.0
var _ghost_wait: float = 0.0
var _shake: float = 0.0
## Aviso de nível novo: 1 quando sobe, escoa até 0.
var _level_flash: float = 0.0
var _font: Font
var _frame: Texture2D = preload("res://assets/ui/hud/portrait_frame.png")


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
	var corner := FRAME_AT + shake
	var portrait := Rect2(corner + FRAME_HOLE.position, FRAME_HOLE.size)
	var accent := hero.data.glow_color
	if _shake > 0.05:
		accent = accent.lerp(HEALTH.lightened(0.3), _shake)
	PortraitFrame.draw(self, portrait, hero.data.id, accent)
	draw_texture_rect(_frame, Rect2(corner, _frame.get_size() * FRAME_SCALE), false)

	var ratio := _health_ratio()
	var health_at := corner + HEALTH_AT
	var health_tint := Color.WHITE
	if ratio < 0.35:
		health_tint = Color.WHITE.lerp(Color(1.6, 1.3, 1.3), 0.5 + 0.5 * sin(Time.get_ticks_msec() / 90.0))
	HudOrnate.draw(self, &"health", health_at, ratio, health_tint)
	HudOrnate.draw_ghost(self, &"health", health_at, ratio, _ghost_ratio, HEALTH_GHOST)
	HudOrnate.draw_ticks(self, &"health", health_at, hero.health.max_health, MARK_STEP, 0.3)
	HudOrnate.draw_head(self, &"health", health_at)
	HudOrnate.draw_value(self, &"health", health_at, _font, hero.health.current_health, hero.health.max_health)

	var mana_at := corner + MANA_AT
	var mana_now := hero.mana.max_mana if hero.mana.infinite else hero.mana.current
	var mana_ratio := mana_now / hero.mana.max_mana
	var mana_tint := Color.WHITE
	if mana_ratio >= 1.0:
		mana_tint = Color.WHITE.lerp(Color(1.35, 1.35, 1.5), 0.5 + 0.5 * sin(Time.get_ticks_msec() / 140.0))
	HudOrnate.draw(self, &"mana", mana_at, mana_ratio, mana_tint)
	HudOrnate.draw_ticks(self, &"mana", mana_at, hero.mana.max_mana, MARK_STEP, 0.7)
	HudOrnate.draw_head(self, &"mana", mana_at)
	HudOrnate.draw_value(self, &"mana", mana_at, _font, floori(mana_now), roundi(hero.mana.max_mana))

	# Experiência: um fio fino sob a mana; enche até o próximo nível.
	var mana_tube := HudOrnate.tube(&"mana", mana_at)
	var xp_rect := Rect2(Vector2(mana_tube.position.x, mana_tube.end.y + 5.0), xp_size)
	var xp_needed := HeroProgress.xp_needed(hero.data.id)
	var xp_ratio := float(HeroProgress.xp(hero.data.id)) / xp_needed if xp_needed > 0 else 1.0
	draw_rect(xp_rect, XP_BACK)
	draw_rect(Rect2(xp_rect.position + Vector2.ONE, Vector2((xp_size.x - 2.0) * xp_ratio, xp_size.y - 2.0)),
		XP.lerp(Color.WHITE, _level_flash))

	var label := "NV %d · %s · %s" % [HeroProgress.level(hero.data.id), hero.data.display_name.to_upper(),
		hero.hero_class.title.to_upper()]
	var name_at := corner + NAME_AT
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
