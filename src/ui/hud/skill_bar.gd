extends Control
## As quatro habilidades da classe, embaixo no centro da tela.
##
## Cada casa mostra o ícone da habilidade (assets/ui/skills/<id>.png, do
## PixelLab), a tecla no canto, se há mana para soltar e, depois de usada, a
## recarga (casa escurecida com os segundos que faltam). Ao
## soltar, o nome da habilidade aparece acima da barra; a suprema (IV) ganha
## uma entrada com o retrato do herói atravessando a tela.

const FRAME := Color(0.04, 0.03, 0.03, 0.9)
const BORDER := Color(0.32, 0.27, 0.22)
const OFF := Color(0.36, 0.34, 0.32)
const TEXT := Color(0.82, 0.78, 0.70)
const MANA := Color(0.30, 0.46, 0.82)
const SLOT := Vector2(34, 34)
## Pasta dos ícones: o nome do arquivo é o começo do id da habilidade.
const ICONS := "res://assets/ui/skills/"
const GAP := 4.0
const NAME_TIME := 1.3
const CUT_IN_TIME := 0.9

@export var hero: Hero

var _font: Font
## Clarão de cada casa ao soltar (1 -> 0).
var _pulse: Array[float] = [0.0, 0.0, 0.0, 0.0]
## Cor da casa quando a habilidade é negada (apertada no ar).
const DENIED := Color(0.85, 0.16, 0.12)
var _shown: SkillData
var _name_left: float = 0.0
var _cut_in_left: float = 0.0
## id da habilidade -> ícone (null = sem arte, mostra só a tecla).
var _icons: Dictionary = {}


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_font = ThemeDB.fallback_font
	if hero:
		hero.skill_started.connect(_on_skill_started)


func _process(delta: float) -> void:
	for index: int in _pulse.size():
		_pulse[index] = maxf(_pulse[index] - delta * 3.0, 0.0)
	_name_left = maxf(_name_left - delta, 0.0)
	_cut_in_left = maxf(_cut_in_left - delta, 0.0)
	queue_redraw()


func _draw() -> void:
	if hero == null or hero.health.is_dead:
		return
	var skills := hero.hero_class.skills
	var width := SLOT.x * skills.size() + GAP * (skills.size() - 1)
	var origin := Vector2(roundf((size.x - width) * 0.5), size.y - SLOT.y - 12.0)
	for index: int in skills.size():
		_draw_slot(Rect2(origin + Vector2((SLOT.x + GAP) * index, 0), SLOT), hero.skill_at(index), index)
	if _name_left > 0.0 and _shown != null:
		var alpha := minf(_name_left / 0.3, 1.0)
		var at := Vector2(0, origin.y - 6.0)
		_text("%s · %s" % [_shown.tier_name(), _shown.title.to_upper()], at, size.x, 8 if _shown.tier < 4 else 16,
			Color(hero.hero_class.trail_color, alpha))
	if _cut_in_left > 0.0:
		_draw_cut_in()


## Nível da habilidade: uma marca por nível possível, acesa até o atual.
func _draw_level(rect: Rect2, skill: SkillData, accent: Color) -> void:
	if skill.max_level() <= 1:
		return
	for pip: int in skill.max_level():
		var at := rect.position + Vector2(3.0 + pip * 6.0, 3.0)
		draw_rect(Rect2(at, Vector2(4, 2)), accent if pip < skill.level else Color(OFF, 0.6))


func _draw_slot(rect: Rect2, skill: SkillData, index: int) -> void:
	var cooldown := hero.skill_cooldown_left(index)
	var ready := hero.skill_ready(index)
	var accent := hero.hero_class.trail_color
	draw_rect(rect, FRAME)
	var icon := _icon(skill)
	if icon != null:
		# Sem mana ou recarregando, o ícone fica apagado.
		var lit := Color.WHITE if ready else Color(0.42, 0.40, 0.40)
		draw_texture_rect(icon, rect.grow(-1.0), false, lit)
	if ready and icon == null:
		draw_rect(rect.grow(-1.0), Color(accent, 0.16 + 0.5 * _pulse[index]))
	elif not ready and cooldown <= 0.0:
		# Quanto falta: a casa enche de baixo para cima com a mana que já existe.
		var ratio := clampf(hero.mana.current / skill.mana_cost(), 0.0, 1.0)
		var fill := rect.grow(-1.0)
		fill.position.y += fill.size.y * (1.0 - ratio)
		fill.size.y *= ratio
		draw_rect(fill, Color(MANA, 0.35))
	if ready and icon != null:
		draw_rect(rect.grow(-1.0), Color(accent, 0.45 * _pulse[index]))
	_draw_level(rect, skill, accent)
	if cooldown > 0.0:
		# Recarregando: sombra que escorre de cima para baixo e os segundos.
		var shade := rect.grow(-1.0)
		shade.size.y *= clampf(cooldown / skill.cooldown(), 0.0, 1.0)
		draw_rect(shade, Color(0, 0, 0, 0.62))
		draw_rect(rect, BORDER, false, 1.0)
		_text(str(ceili(cooldown)), rect.position + Vector2(0, rect.size.y * 0.5 + 5.0), rect.size.x, 12, TEXT)
		_draw_key(rect, index, false)
		return
	draw_rect(rect, accent if ready else BORDER, false, 1.0)
	var denied := hero.skill_denied_left(index)
	if denied > 0.0:
		# Apertou no ar: a casa pisca em vermelho (só no chão vale).
		var blink := 1.0 if int(denied * 20.0) % 2 == 0 else 0.4
		draw_rect(rect.grow(-1.0), Color(DENIED, 0.35 * blink))
		draw_rect(rect, Color(DENIED, blink), false, 1.0)
	if icon == null:
		_text(Controls.skill_key(index), rect.position + Vector2(0, rect.size.y * 0.5 + 3.0), rect.size.x, 8, TEXT if ready else OFF)
	else:
		_draw_key(rect, index, ready)


## A tecla num quadradinho escuro no canto de baixo, por cima do ícone.
func _draw_key(rect: Rect2, index: int, ready: bool) -> void:
	var key := Controls.skill_key(index)
	var tab := Rect2(rect.end - Vector2(11.0, 10.0), Vector2(10.0, 9.0))
	draw_rect(tab, Color(0.03, 0.02, 0.02, 0.85))
	_text(key, tab.position + Vector2(0, 7.0), tab.size.x, 7, TEXT if ready else OFF)


## Ícone da habilidade: o arquivo com o id dela ou com o começo do id
## ("village_pyre" serve para "village_pyre_awakened", "stoke" para "stoke_2").
func _icon(skill: SkillData) -> Texture2D:
	if skill == null:
		return null
	if _icons.has(skill.id):
		return _icons[skill.id]
	var found: Texture2D = null
	var parts := String(skill.id).split("_")
	for count: int in range(parts.size(), 0, -1):
		var path := ICONS + "_".join(parts.slice(0, count)) + ".png"
		if ResourceLoader.exists(path):
			found = load(path) as Texture2D
			break
	_icons[skill.id] = found
	return found


## Entrada da suprema: faixa escura, retrato deslizando e o nome em cima.
func _draw_cut_in() -> void:
	var t := 1.0 - _cut_in_left / CUT_IN_TIME
	var alpha := clampf(minf(t / 0.12, (1.0 - t) / 0.25), 0.0, 1.0)
	var accent := hero.hero_class.trail_color
	# Abaixo da linha dos pés: a faixa não tapa o herói durante a carga.
	var band := Rect2(0, roundf(size.y * 0.74), size.x, 76)
	draw_rect(band, Color(0.02, 0.01, 0.02, 0.82 * alpha))
	draw_rect(Rect2(band.position, Vector2(band.size.x, 1)), Color(accent, alpha))
	draw_rect(Rect2(Vector2(0, band.end.y - 1), Vector2(band.size.x, 1)), Color(accent, alpha))
	var slide := (1.0 - pow(1.0 - minf(t / 0.2, 1.0), 3.0)) * 150.0 + t * 24.0
	var portrait := Rect2(Vector2(slide - 40.0, band.position.y + 6.0), Vector2(64, 64))
	PortraitFrame.draw(self, portrait, hero.data.id, Color(accent, alpha))
	var text_at := Vector2(portrait.end.x + 16.0, band.position.y + 36.0)
	draw_string(_font, text_at + Vector2.ONE, _shown.title.to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color(0, 0, 0, alpha))
	draw_string(_font, text_at, _shown.title.to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color(accent, alpha))
	draw_string(_font, text_at + Vector2(0, 14), _shown.description, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color(TEXT, alpha))


func _text(text: String, at: Vector2, width: float, font_size: int, color: Color) -> void:
	draw_string(_font, at + Vector2.ONE, text, HORIZONTAL_ALIGNMENT_CENTER, width, font_size, Color(0, 0, 0, color.a * 0.8))
	draw_string(_font, at, text, HORIZONTAL_ALIGNMENT_CENTER, width, font_size, color)


func _on_skill_started(skill: SkillData) -> void:
	_shown = skill
	_name_left = NAME_TIME
	_pulse[skill.tier - 1] = 1.0
	if skill.tier >= 4:
		_cut_in_left = CUT_IN_TIME
