extends Control
## As quatro habilidades da classe, em casas de ferro de borda fina perto das
## barras de vida e mana (canto de cima à esquerda).
##
## Cada casa mostra o ícone da habilidade (assets/ui/skills/<id>.png, do
## PixelLab), a tecla numa plaquinha embaixo, o nível em tracinhos, se há mana
## para soltar e a recarga: o ícone só fica colorido quando a habilidade pode
## sair; sem mana ou recarregando fica em preto e branco, e na recarga os
## segundos que faltam contam por cima. Peça de combo que já saiu neste combo
## fica riscada até ele acabar, e a casa do Fecho mostra a nota do combo. Ao soltar, o nome da habilidade aparece embaixo no meio da
## tela; a suprema (IV) ganha uma entrada com o retrato do herói.
##
## A borda das casas é arte fina (assets/ui/hud/skill_strip_thin.png, de
## tools/art/build_skill_slots.py) e entra reduzida com filtro liso, numa camada por
## cima ([member _over]); os ícones ficam por baixo, em pixel duro.

const SLOTS := 4
## A tira das quatro casas, o vão da primeira e o passo entre casas (px da
## arte, os números de tools/art/build_skill_slots.py).
const STRIP: Texture2D = preload("res://assets/ui/hud/skill_strip_thin.png")
const FIRST_HOLE := Rect2(3, 2, 25, 25)
const STEP := 37.0
## Canto do primeiro vão (a contar do pé do vidro da mana, à esquerda) e o
## lado do vão, em px da tela: logo abaixo da mana, no começo das barras.
const SLOTS_AT := Vector2(10, 12)
const HOLE_SIDE := 17.0
const STRIP_SCALE := HOLE_SIDE / 25.0

const BACK := Color(0.04, 0.03, 0.03, 0.92)
const PLATE := Color(0.07, 0.06, 0.07)
const PLATE_RIM := Color(0.30, 0.29, 0.31)
## Altura (a contar de baixo) do nome da habilidade ao soltar.
const NAME_FROM_BOTTOM := 52.0
const OFF := Color(0.36, 0.34, 0.32)
const TEXT := Color(0.82, 0.78, 0.70)
## Tom do ícone em preto e branco: um pouco apagado, para não brigar com os acesos.
const STARVED_TINT := Color(0.72, 0.72, 0.74)
## Pasta dos ícones: o nome do arquivo é o começo do id da habilidade.
const ICONS := "res://assets/ui/skills/"
const NAME_TIME := 1.3
const CUT_IN_TIME := 0.9

@export var hero: Hero

var _font: Font
## Clarão de cada casa ao soltar (1 -> 0).
var _pulse: Array[float] = [0.0, 0.0, 0.0, 0.0]
## Cor da casa quando a habilidade é negada (apertada no ar).
const DENIED := Color(0.85, 0.16, 0.12)
## Risco da casa que já saiu neste combo.
const SPENT := Color(0.62, 0.58, 0.54)
## Cor da nota do combo (C, B, A, S), as mesmas do contador do Pátio de Treino.
const GRADE_TINT: Array[Color] = [Color(0.78, 0.76, 0.70), Color(0.62, 0.80, 0.96), Color(1.0, 0.80, 0.30),
	Color(1.0, 0.42, 0.16)]
var _shown: SkillData
var _name_left: float = 0.0
var _cut_in_left: float = 0.0
## id da habilidade -> ícone (null = sem arte, mostra só a tecla).
var _icons: Dictionary = {}
## id da habilidade -> o mesmo ícone em preto e branco (não pode sair).
var _grey_icons: Dictionary = {}
## Camada de cima (ferro, níveis, recarga, teclas), com filtro liso.
var _over: Control


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_font = ThemeDB.fallback_font
	_over = Control.new()
	_over.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_over.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_over.set_anchors_preset(Control.PRESET_FULL_RECT)
	_over.draw.connect(_draw_over)
	add_child(_over)
	if hero:
		hero.skill_started.connect(_on_skill_started)


func _process(delta: float) -> void:
	for index: int in _pulse.size():
		_pulse[index] = maxf(_pulse[index] - delta * 3.0, 0.0)
	_name_left = maxf(_name_left - delta, 0.0)
	_cut_in_left = maxf(_cut_in_left - delta, 0.0)
	queue_redraw()
	_over.queue_redraw()


func _draw() -> void:
	if hero == null or hero.health.is_dead:
		return
	var skills := hero.hero_class.skills
	for index: int in mini(skills.size(), SLOTS):
		_draw_slot(_icon_rect(index), hero.skill_at(index), index)
	if _name_left > 0.0 and _shown != null:
		var alpha := minf(_name_left / 0.3, 1.0)
		var at := Vector2(0, size.y - NAME_FROM_BOTTOM)
		_text(self, "%s · %s" % [_shown.tier_name(), _shown.title.to_upper()], at, size.x, 8 if _shown.tier < 4 else 16,
			Color(hero.hero_class.trail_color, alpha))
	if _cut_in_left > 0.0:
		_draw_cut_in()


## Por cima dos ícones: o ferro da moldura, os níveis, a recarga e as teclas.
func _draw_over() -> void:
	if hero == null or hero.health.is_dead:
		return
	_over.draw_texture_rect(STRIP, Rect2(_strip_at(), STRIP.get_size() * STRIP_SCALE), false)
	var skills := hero.hero_class.skills
	var accent := hero.hero_class.trail_color
	for index: int in mini(skills.size(), SLOTS):
		var skill := hero.skill_at(index)
		var rect := _hole(index)
		var cooldown := hero.skill_cooldown_left(index)
		var ready := hero.skill_ready(index)
		_draw_level(rect, skill, accent)
		if cooldown > 0.0:
			_text(_over, str(ceili(cooldown)), rect.position + Vector2(0, rect.size.y * 0.5 + 4.0), rect.size.x, 10, TEXT)
		elif ready:
			# Pronta: fio da cor da classe por dentro do ferro.
			_over.draw_rect(rect, Color(accent, 0.55 + 0.45 * _pulse[index]), false, 1.0)
		if hero.skill_spent(index):
			# Já saiu neste combo: um risco na casa até o combo acabar.
			_over.draw_line(rect.position + Vector2(2, rect.size.y - 2), rect.position + Vector2(rect.size.x - 2, 2),
				Color(SPENT, 0.9), 1.5)
		elif skill.role == SkillData.FINISH and hero.combo_meter.connected() and hero.combo_meter.grade() > 0:
			_draw_grade(rect)
		var denied := hero.skill_denied_left(index)
		if denied > 0.0:
			var blink := 1.0 if int(denied * 20.0) % 2 == 0 else 0.4
			_over.draw_rect(rect, Color(DENIED, blink), false, 1.0)
		_draw_key(rect, index, ready)


## A nota do combo no canto do Fecho: é ela que diz quanto o Fecho rende.
func _draw_grade(rect: Rect2) -> void:
	var grade := hero.combo_meter.grade()
	var tab := Rect2(rect.position + Vector2(rect.size.x - 1.5, -4.0), Vector2(8.0, 9.0))
	_over.draw_rect(tab.grow(1.0), PLATE_RIM)
	_over.draw_rect(tab, PLATE)
	_text(_over, hero.combo_meter.letter(), tab.position + Vector2(0, 7.5), tab.size.x, 8, GRADE_TINT[grade - 1])


## Canto da tira na tela (preso a terços de pixel).
func _strip_at() -> Vector2:
	var mana := HudOrnate.tube("mana", HudOrnate.corner)
	var at := Vector2(mana.position.x, mana.end.y) + SLOTS_AT - FIRST_HOLE.position * STRIP_SCALE
	return (at * 3.0).round() / 3.0


## O vão da casa [param index] na tela.
func _hole(index: int) -> Rect2:
	var at := _strip_at() + (FIRST_HOLE.position + Vector2(STEP * index, 0)) * STRIP_SCALE
	return Rect2(at, FIRST_HOLE.size * STRIP_SCALE)


## Onde o ícone entra: o vão e um fio a mais (a borda morde o ícone).
func _icon_rect(index: int) -> Rect2:
	return _hole(index).grow(0.5)


## Nível da habilidade: uma marca por nível possível, acesa até o atual.
func _draw_level(rect: Rect2, skill: SkillData, accent: Color) -> void:
	if skill.max_level() <= 1:
		return
	for pip: int in skill.max_level():
		var at := rect.position + Vector2(2.0 + pip * 5.0, 2.0)
		_over.draw_rect(Rect2(at - Vector2(0.5, 0.5), Vector2(5, 3)), Color(0, 0, 0, 0.7))
		_over.draw_rect(Rect2(at, Vector2(4, 2)), accent if pip < skill.level else OFF)


func _draw_slot(rect: Rect2, skill: SkillData, index: int) -> void:
	var cooldown := hero.skill_cooldown_left(index)
	var ready := hero.skill_ready(index)
	var accent := hero.hero_class.trail_color
	draw_rect(rect, BACK)
	var icon := _icon(skill)
	# Colorido só quando dá para soltar. Sem mana ou recarregando, o ícone
	# perde a cor (preto e branco); na recarga, os segundos contam por cima.
	if icon != null:
		if ready:
			draw_texture_rect(icon, rect, false)
		else:
			draw_texture_rect(_grey(skill, icon), rect, false, STARVED_TINT)
	if ready:
		draw_rect(rect, Color(accent, (0.45 if icon != null else 0.16 + 0.5) * _pulse[index]))
	elif icon == null:
		draw_rect(rect, Color(OFF, 0.25))
	if cooldown > 0.0:
		# Recarregando: sombra que escorre de cima para baixo.
		var shade := rect
		shade.size.y *= clampf(cooldown / skill.cooldown(), 0.0, 1.0)
		draw_rect(shade, Color(0, 0, 0, 0.5))
	var denied := hero.skill_denied_left(index)
	if denied > 0.0:
		# Apertou no ar: a casa pisca em vermelho (só no chão vale).
		var blink := 1.0 if int(denied * 20.0) % 2 == 0 else 0.4
		draw_rect(rect, Color(DENIED, 0.35 * blink))


## A tecla numa plaquinha de ferro sobre a borda de baixo da casa: o ícone
## fica livre e a letra não some na arte.
func _draw_key(rect: Rect2, index: int, ready: bool) -> void:
	var tab := Rect2(Vector2(rect.get_center().x - 5.0, rect.end.y - 1.5), Vector2(10.0, 9.0))
	_over.draw_rect(tab.grow(1.0), PLATE_RIM)
	_over.draw_rect(tab, PLATE)
	_text(_over, Controls.skill_key(index), tab.position + Vector2(0, 7.5), tab.size.x, 8, TEXT if ready else OFF)


## Ícone da habilidade: o arquivo com o id dela ou com o começo do id
## ("village_pyre" serve para "village_pyre_awakened", "stoke" para "stoke_2").
func _icon(skill: SkillData) -> Texture2D:
	if skill == null:
		return null
	if _icons.has(skill.id):
		return _icons[skill.id]
	var found: Texture2D = null
	var parts := String(skill.icon if skill.icon != &"" else skill.id).split("_")
	for count: int in range(parts.size(), 0, -1):
		var path := ICONS + "_".join(parts.slice(0, count)) + ".png"
		if ResourceLoader.exists(path):
			found = load(path) as Texture2D
			break
	_icons[skill.id] = found
	return found


## O ícone sem cor (cinzas pela luminância), feito uma vez por habilidade.
func _grey(skill: SkillData, icon: Texture2D) -> Texture2D:
	if _grey_icons.has(skill.id):
		return _grey_icons[skill.id]
	var image := icon.get_image()
	if image.is_compressed():
		image.decompress()
	image.convert(Image.FORMAT_RGBA8)
	for y: int in image.get_height():
		for x: int in image.get_width():
			var pixel := image.get_pixel(x, y)
			var light := pixel.get_luminance()
			image.set_pixel(x, y, Color(light, light, light, pixel.a))
	var grey := ImageTexture.create_from_image(image)
	_grey_icons[skill.id] = grey
	return grey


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


func _text(canvas: CanvasItem, text: String, at: Vector2, width: float, font_size: int, color: Color) -> void:
	canvas.draw_string(_font, at + Vector2.ONE, text, HORIZONTAL_ALIGNMENT_CENTER, width, font_size, Color(0, 0, 0, color.a * 0.8))
	canvas.draw_string(_font, at, text, HORIZONTAL_ALIGNMENT_CENTER, width, font_size, color)


func _on_skill_started(skill: SkillData) -> void:
	_shown = skill
	_name_left = NAME_TIME
	_pulse[skill.tier - 1] = 1.0
	if skill.tier >= 4:
		_cut_in_left = CUT_IN_TIME
