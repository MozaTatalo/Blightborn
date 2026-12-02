class_name PortraitFrame
extends RefCounted
## Desenha a moldura de um retrato dentro do [code]_draw[/code] de qualquer
## nó: fundo escuro, o retrato de [PortraitCatalog] e um filete na cor de
## quem aparece. Sem retrato, sobra a moldura vazia.

const BACK := Color(0.05, 0.04, 0.06, 0.95)
const BORDER := Color(0.04, 0.03, 0.03)


static func draw(canvas: CanvasItem, rect: Rect2, id: StringName, accent: Color) -> void:
	canvas.draw_rect(rect.grow(2.0), BORDER)
	canvas.draw_rect(rect.grow(1.0), accent.darkened(0.35))
	canvas.draw_rect(rect, BACK)
	# Luz de baixo, na cor do personagem: dá fundo ao retrato transparente.
	canvas.draw_rect(Rect2(rect.position + Vector2(0, rect.size.y * 0.55), Vector2(rect.size.x, rect.size.y * 0.45)), Color(accent, 0.12))
	var texture := PortraitCatalog.texture(id)
	if texture:
		canvas.draw_texture_rect(texture, rect, false)
	# Filete claro em cima: a moldura pega a luz.
	canvas.draw_rect(Rect2(rect.position - Vector2.ONE, Vector2(rect.size.x + 2.0, 1.0)), accent)
