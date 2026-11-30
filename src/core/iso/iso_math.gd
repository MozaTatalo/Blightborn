class_name IsoMath
extends RefCounted
## Utilitários de projeção isométrica 2:1.
##
## Convenção: "chão" (cartesiano) é o plano do mundo, onde distâncias são reais.
## "Tela" (iso) é como o chão aparece: x - y na horizontal, (x + y) / 2 na
## vertical. Toda a jogabilidade calcula velocidade no chão e projeta na tela,
## assim o herói anda a mesma distância real em qualquer direção.

## Tamanho do tile em pixels (provisório, ver "Questões em Aberto").
const TILE_SIZE := Vector2i(64, 32)


## Chão (cartesiano) -> tela (iso 2:1).
static func cart_to_iso(cart: Vector2) -> Vector2:
	return Vector2(cart.x - cart.y, (cart.x + cart.y) * 0.5)


## Tela (iso 2:1) -> chão (cartesiano). Inverso de [method cart_to_iso].
static func iso_to_cart(iso: Vector2) -> Vector2:
	return Vector2(iso.y + iso.x * 0.5, iso.y - iso.x * 0.5)


## Converte uma direção de input em tela (ex.: WASD) numa velocidade de tela
## com [param speed] constante no chão. "Cima" na tela anda para cima na tela.
static func screen_dir_to_velocity(screen_dir: Vector2, speed: float) -> Vector2:
	if screen_dir.is_zero_approx():
		return Vector2.ZERO
	var ground_dir := iso_to_cart(screen_dir).normalized()
	return cart_to_iso(ground_dir * speed)


## Índice de 8 direções para escolher sprite/animação a partir de uma direção
## em tela. 0 = leste, 1 = sudeste, 2 = sul ... 7 = nordeste (sentido horário,
## y para baixo, como na tela do Godot).
static func direction_8(screen_dir: Vector2) -> int:
	if screen_dir.is_zero_approx():
		return 2
	return wrapi(roundi(screen_dir.angle() / (TAU / 8.0)), 0, 8)


## Coordenada de tile (grade do chão) -> posição em tela do centro do tile.
static func tile_to_screen(tile: Vector2i) -> Vector2:
	var half := Vector2(TILE_SIZE) * 0.5
	return Vector2((tile.x - tile.y) * half.x, (tile.x + tile.y) * half.y)


## Posição em tela -> coordenada de tile que a contém.
static func screen_to_tile(screen_pos: Vector2) -> Vector2i:
	var half := Vector2(TILE_SIZE) * 0.5
	var fx := (screen_pos.x / half.x + screen_pos.y / half.y) * 0.5
	var fy := (screen_pos.y / half.y - screen_pos.x / half.x) * 0.5
	return Vector2i(roundi(fx), roundi(fy))
