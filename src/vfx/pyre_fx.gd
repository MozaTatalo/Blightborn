class_name PyreFx
extends SkillFx
## Pira: uma parede de chamas em pixel art sobe do chão em toda a área, mais
## alta no centro, queima e apaga.
##
## As chamas são folhas animadas quadro a quadro (tools/art/gen_fx.py), em
## quatro tamanhos. Cada coluna troca de tamanho para crescer e morrer, em vez
## de esticar a imagem: o pixel nunca muda de tamanho. Uma fileira de trás,
## mais escura, dá profundidade.

const DEEP := Color(0.55, 0.08, 0.04)
const FLAME := Color(1.0, 0.45, 0.10)
const CORE := Color(1.0, 0.88, 0.45)
const GOLD_FLAME := Color(1.0, 0.80, 0.35)
const GOLD_CORE := Color(1.0, 0.98, 0.85)

## Folhas da menor para a maior: 8 quadros lado a lado, base no pé da imagem.
const SHEETS: Array[Texture2D] = [
	preload("res://assets/vfx/fire_small.png"),
	preload("res://assets/vfx/fire_mid.png"),
	preload("res://assets/vfx/fire_tall.png"),
	preload("res://assets/vfx/fire_pillar.png"),
]
## As mesmas folhas em branco-dourado (tools/art/gen_fire_gold.py): F despertado.
const GOLD_SHEETS: Array[Texture2D] = [
	preload("res://assets/vfx/fire_small_gold.png"),
	preload("res://assets/vfx/fire_mid_gold.png"),
	preload("res://assets/vfx/fire_tall_gold.png"),
	preload("res://assets/vfx/fire_pillar_gold.png"),
]
const SHEET_FRAMES := 8
const FPS := 12.0
## Altura pedida (px) a partir da qual cada folha entra.
const TIER_FROM: Array[float] = [9.0, 30.0, 62.0, 130.0]
## Tom da fileira de trás.
const BACK_TINT := Color(0.78, 0.42, 0.36)
## Quanto a chama demora para chegar à borda (fração da duração).
const SPREAD := 0.22

## Multiplica a altura das chamas (coluna de erupção, inferno).
var tall: float = 1.0
## Estoura um clarão na tela inteira no primeiro instante.
var screen_flash: bool = false
## Fogo branco-dourado (F despertado) em vez do laranja.
var gold: bool = false
## Fração da duração até a chama acender (pontas da cruz de fogo).
var start_delay: float = 0.0
## Quanto a chama demora para chegar à borda (fração da duração).
var spread: float = SPREAD

## Colunas de chama: [x, altura no auge, índice de ruído, fileira de trás].
var _columns: Array[Array] = []


func _init() -> void:
	duration = 0.8
	light_energy = 2.4
	light_color = FLAME


func _ready() -> void:
	super()
	# Chama é desenho opaco com contorno: soma de luz lavaria as cores.
	(material as CanvasItemMaterial).blend_mode = CanvasItemMaterial.BLEND_MODE_MIX
	_plant(true)
	_plant(false)


func _paint(t: float) -> void:
	if start_delay > 0.0:
		if t < start_delay:
			return
		t = (t - start_delay) / (1.0 - start_delay)
	for column: Array in _columns:
		_flame(column, t)
	_embers(t)
	if screen_flash and t < 0.12:
		draw_rect(Rect2(-700, -500, 1400, 1000), Color(1.0, 0.9, 0.7, 0.85 * (1.0 - t / 0.12)))


## Espalha as colunas de uma fileira pela área: o passo acompanha a largura
## da chama de cada trecho, para a parede fechar sem empilhar demais.
func _plant(back: bool) -> void:
	var x := -radius + (4.0 if back else 0.0)
	var index := 100 if back else 0
	while x <= radius:
		var centre := 1.0 - absf(x) / maxf(radius, 1.0)
		var peak := (22.0 + 46.0 * centre + 16.0 * noise(index + 11)) * tall * (1.15 if back else 0.9)
		_columns.append([roundf(x), peak, index, back])
		x += _width(_tier(peak)) * (0.5 + 0.2 * noise(index + 3))
		index += 1


## Desenha uma coluna: acende do centro para fora, segura e morre encolhendo.
func _flame(column: Array, t: float) -> void:
	var x: float = column[0]
	var index: int = column[2]
	var back: bool = column[3]
	var delay := spread * absf(x) / maxf(radius, 1.0)
	var local := (t - delay) / (1.0 - delay)
	if local <= 0.0:
		return
	var envelope := ease_out(local / 0.16) * (1.0 - pow(clampf((local - 0.5) / 0.5, 0.0, 1.0), 1.6))
	var tier := _tier(float(column[1]) * envelope)
	if tier < 0:
		return
	var sheet := (GOLD_SHEETS if gold else SHEETS)[tier]
	var size := Vector2(_width(tier), sheet.get_height())
	var frame := int(_time * FPS + noise(index) * SHEET_FRAMES) % SHEET_FRAMES
	var flip := noise(index + 5) > 0.5
	var rect := Rect2(x - size.x * 0.5, -size.y, size.x, size.y)
	if flip:
		rect = Rect2(rect.position.x, rect.position.y, -size.x, size.y)
	draw_texture_rect_region(sheet, rect, Rect2(frame * size.x, 0, size.x, size.y),
			BACK_TINT if back else Color.WHITE)


## Brasas quadradas subindo em passos de pixel.
func _embers(t: float) -> void:
	var count := int(radius * 0.35) + 6
	for index: int in count:
		var born := noise(index + 300) * 0.6
		var life := (t - born) / 0.4
		if life <= 0.0 or life >= 1.0:
			continue
		var x := (noise(index + 310) * 2.0 - 1.0) * radius
		var rise := (30.0 + 70.0 * noise(index + 320)) * tall * life
		var at := Vector2(x + sin(life * 6.0 + index) * 3.0, -8.0 - rise).round()
		var tone := CORE if life < 0.4 else (FLAME if life < 0.75 else DEEP)
		if gold:
			tone = GOLD_CORE if life < 0.5 else GOLD_FLAME
		var dot := 2.0 if noise(index + 330) > 0.6 and life < 0.6 else 1.0
		draw_rect(Rect2(at, Vector2(dot, dot)), tone)


## Folha que cabe na altura [param height] (px), ou -1 se ainda não há chama.
func _tier(height: float) -> int:
	var tier := -1
	for index: int in TIER_FROM.size():
		if height >= TIER_FROM[index]:
			tier = index
	return tier


func _width(tier: int) -> float:
	return SHEETS[maxi(tier, 0)].get_width() / float(SHEET_FRAMES)
