class_name SkillFx
extends Node2D
## Base dos efeitos de habilidade em visão lateral.
##
## Os cortes são desenhados à mão, sem textura (a tela do jogo é 640x360
## ampliada, então polígonos sem suavização já saem como pixel art). Fogo,
## giro, tremor, carga e poeira usam folhas de pixel art animadas quadro a
## quadro (tools/art/gen_fx.py), pintadas opacas ([method opaque]). O nó
## nasce aos pés de quem solta ([code]y = 0[/code] é o chão), brilha por
## cima da luz da cena e some sozinho no fim de [member duration].
##
## Filhos implementam só o [method _paint]. Para o lado esquerdo o desenho é
## espelhado: todo efeito é escrito como se o herói olhasse para a direita.

## Cor da classe (rastro da arma).
var color: Color = Color.WHITE
## Tamanho da área atingida (px).
var radius: float = 24.0
## Distância do centro do acerto até o herói (px).
var distance: float = 0.0
## Acerto pesado: efeito mais forte.
var heavy: bool = false
## +1 olhando para a direita, -1 para a esquerda.
var side: float = 1.0
var duration: float = 0.3
## Força da luz que o efeito joga na cena (0 = sem luz).
var light_energy: float = 1.4
var light_color: Color = Color(0, 0, 0, 0)
## Elemento que pinta o efeito (ver [ElementPalette]): vazio = cores do
## próprio desenho. Precisa ser escolhido antes de entrar na árvore.
var element: StringName = &""
## Com [member element]: fogo despertado (degraus mais claros da rampa).
var hot: bool = false
## Família do desenho (ver [constant ElementPalette.CUTS]).
var source: StringName = &"drawn"
## Desenha no estilo liso (ver [method use_smooth]).
var smooth: bool = false

var _time: float = 0.0
var _light: PointLight2D
var _seed: int = 0


func _ready() -> void:
	var painted := ElementPalette.material(element, hot, source) if element != &"" else null
	if painted != null:
		material = painted
	else:
		var mat := CanvasItemMaterial.new()
		mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		mat.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
		material = mat
	_seed = randi()
	if light_energy > 0.0:
		_light = PointLight2D.new()
		_light.range_item_cull_mask = SideView.LIGHT_ALL
		_light.texture = glow_texture()
		_light.color = light_color if light_color.a > 0.0 else color
		if element != &"":
			_light.color = ElementPalette.light(element, _light.color)
		_light.position = Vector2(distance * side, SideView.CHEST.y)
		var reach := radius * 2.0 + 28.0
		_light.scale = Vector2.ONE * reach / 32.0
		add_child(_light)


func _process(delta: float) -> void:
	_time += delta
	if _time >= duration:
		queue_free()
		return
	if _light:
		_light.energy = light_energy * pow(1.0 - _time / duration, 1.5)
	queue_redraw()


func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(side, 1.0))
	_paint(_time / duration)


## Desenha o efeito no instante [param _t] (0 a 1).
func _paint(_t: float) -> void:
	pass


## Lua crescente: arco de [param from] a [param to] (radianos) que afina nas
## pontas. [param width] é a espessura no meio. [param squash] achata o arco
## na vertical (giro visto de lado).
func crescent(center: Vector2, arc_radius: float, from: float, to: float, width: float, tint: Color,
		squash: float = 1.0) -> void:
	if absf(to - from) < 0.02 or width < 0.5:
		return
	var steps := maxi(int(absf(to - from) * arc_radius / 3.0), 4)
	var last_out := Vector2.ZERO
	var last_in := Vector2.ZERO
	for index: int in steps + 1:
		var u := float(index) / steps
		var dir := Vector2.from_angle(lerpf(from, to, u))
		dir.y *= squash
		var thick := maxf(width * sin(PI * u), 0.6)
		var outer := center + dir * arc_radius
		var inner := center + dir * (arc_radius - thick)
		if index > 0:
			quad(last_out, outer, inner, last_in, tint)
		last_out = outer
		last_in = inner


## Passa o efeito para o estilo liso, se ele estiver ligado e o efeito
## tiver elemento (ver [ElementPalette]): material de rampa lisa e filtro
## liso. Chamar no [code]_ready[/code] ANTES de [code]super()[/code].
func use_smooth() -> bool:
	if element == &"" or not ElementPalette.is_smooth():
		return false
	smooth = true
	source = &"smooth"
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	return true


## Troca a soma de luz por tinta opaca: é o que os efeitos feitos de folhas
## de pixel art usam (a soma lavaria o contorno e a paleta). Efeito pintado
## por elemento já tem a mistura própria (ver [ElementPalette]).
func opaque() -> void:
	if material is CanvasItemMaterial:
		(material as CanvasItemMaterial).blend_mode = CanvasItemMaterial.BLEND_MODE_MIX


## Desenha o quadro [param frame] de uma folha com [param frames] quadros lado
## a lado. [param at] é a base ao centro ([param centered] = o meio da imagem).
func sprite(sheet: Texture2D, frames: int, frame: int, at: Vector2, centered: bool = false, flip: bool = false,
		tint: Color = Color.WHITE) -> void:
	var cell := Vector2(sheet.get_width() / float(frames), sheet.get_height())
	var corner := (at - Vector2(cell.x * 0.5, cell.y * 0.5 if centered else cell.y)).round()
	var rect := Rect2(corner, cell)
	if flip:
		rect = Rect2(corner.x + cell.x, corner.y, -cell.x, cell.y)
	draw_texture_rect_region(sheet, rect, Rect2(clampi(frame, 0, frames - 1) * cell.x, 0, cell.x, cell.y), tint)


## Triângulo cheio. Ao contrário de [method CanvasItem.draw_colored_polygon],
## não reclama quando os pontos quase se alinham (pontas de arco, chama baixa).
func tri(a: Vector2, b: Vector2, c: Vector2, tint: Color) -> void:
	draw_primitive(PackedVector2Array([a, b, c]), PackedColorArray([tint, tint, tint]), PackedVector2Array())


func quad(a: Vector2, b: Vector2, c: Vector2, d: Vector2, tint: Color) -> void:
	tri(a, b, c, tint)
	tri(a, c, d, tint)


## Número estável (0 a 1) para o item [param index]: mesma forma em todo quadro.
func noise(index: int) -> float:
	return float(hash(_seed + index * 7919) % 1000) / 1000.0


static func ease_out(value: float) -> float:
	var v := clampf(value, 0.0, 1.0)
	return 1.0 - pow(1.0 - v, 3.0)


static func glow_texture() -> GradientTexture2D:
	var gradient := Gradient.new()
	gradient.set_color(0, Color.WHITE)
	gradient.set_color(1, Color.BLACK)
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.width = 64
	texture.height = 64
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1.0, 0.5)
	return texture
