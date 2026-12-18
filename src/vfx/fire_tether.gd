class_name FireTether
extends RefCounted
## A corrente de brasa do Contrafogo: uma tira de fogo trançado que liga a
## lâmina do herói ao gancho (a meia-lua) ou ao inimigo puxado.
##
## É só desenho: quem chama passa as duas pontas a cada quadro. A folha
## (smooth_tether, tools/art/gen_smooth_fx.py) emenda na horizontal e corre
## ao longo da corrente; a tira nunca fica reta (barriga + onda que anda),
## para ler como corrente viva e não como um risco.

const TEXTURE: Texture2D = preload("res://assets/vfx/smooth/smooth_tether.png")
## Tamanho (px do jogo) de um azulejo da folha e onde fica o fio na altura.
const TILE := Vector2(96.0, 22.0)
const SPINE := 13.0
## Comprimento (px) de cada pedaço da tira; divide o azulejo em partes iguais.
const LINK := 12.0
## Velocidade (azulejos/s) com que o fogo corre pela corrente.
const FLOW := 2.4


## Ponto da lâmina de [param holder] (posição global): é dali que a corrente
## sai. Sem desenho de lâmina neste quadro, sai do peito.
static func hand(holder: Node2D) -> Vector2:
	var visual := holder.get_node_or_null(^"Visual")
	if visual != null and visual.has_method(&"blade_point"):
		return visual.call(&"blade_point")
	return holder.global_position + SideView.CHEST


## Desenha a corrente em [param canvas] de [param from] a [param to]
## (coordenadas locais dele). [param slack] 0 a 1: 1 = solta (barriga funda e
## onda larga, a corrente indo), 0 = esticada (o puxão). [param time] move a
## onda e o fogo; [param alpha] apaga.
static func draw(canvas: CanvasItem, from: Vector2, to: Vector2, time: float, slack: float, alpha: float = 1.0) -> void:
	var along := to - from
	var length := along.length()
	if length < 6.0 or alpha <= 0.0:
		return
	var dir := along / length
	var normal := Vector2(-dir.y, dir.x)
	var sag := lerpf(2.5, minf(length * 0.14, 22.0), slack)
	var wave := lerpf(1.4, 5.5, slack)
	var tint := Color(1, 1, 1, alpha)
	var size := Vector2(TEXTURE.get_size())
	# Cada pedaço cobre um trecho da folha SEM passar da borda dela (não
	# depende de repetir textura).
	# Os cortes ficam nos múltiplos de LINK já contando o quanto o fogo correu.
	var scroll := fposmod(time * FLOW * TILE.x, TILE.x)
	var start := 0.0
	while start < length - 0.01:
		var shifted := start + scroll
		var end := minf((floorf(shifted / LINK + 0.0001) + 1.0) * LINK - scroll, length)
		var u0 := fposmod(shifted, TILE.x) / TILE.x
		var u1 := u0 + (end - start) / TILE.x
		var a := _point(from, along, normal, sag, wave, time, start / length)
		var b := _point(from, along, normal, sag, wave, time, end / length)
		# Um retângulo da folha deitado ao longo do pedaço, sempre com o fogo
		# para o céu (draw_primitive com textura saía com a textura errada num
		# dos lados: lote do Godot).
		var link := b - a
		var forward := link.normalized()
		var down := Vector2(-forward.y, forward.x)
		if down.y < 0.0:
			down = -down
		canvas.draw_set_transform_matrix(Transform2D(forward, down, a))
		canvas.draw_texture_rect_region(TEXTURE, Rect2(0.0, -SPINE, link.length() + 0.4, TILE.y),
			Rect2(u0 * size.x, 0.0, (u1 - u0) * size.x, size.y), tint)
		start = end
	canvas.draw_set_transform(Vector2.ZERO)


## Ponto da corrente em [param t] (0 = lâmina, 1 = gancho): barriga para
## baixo e uma onda que anda, presa nas duas pontas.
static func _point(from: Vector2, along: Vector2, normal: Vector2, sag: float, wave: float, time: float, t: float) -> Vector2:
	var bow := 4.0 * t * (1.0 - t)
	var ripple := sin(t * TAU * 2.2 - time * 20.0) * sin(PI * t)
	return from + along * t + Vector2(0.0, sag * bow) + normal * wave * ripple
