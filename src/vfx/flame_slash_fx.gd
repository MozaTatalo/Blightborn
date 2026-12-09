class_name FlameSlashFx
extends SkillFx
## Corte em chamas: a lua do golpe feita de fogo, em pixel art quadro a quadro
## (tools/art/gen_fx.py). O fio claro desce (ou sobe) na frente do herói,
## esfria e se solta em labaredas. Três raios; o mais próximo do golpe é o
## usado. É a versão de fogo do [SlashFx].

const FRAMES := 8
## Distância (px) da borda esquerda da folha até o centro do arco.
const PAD := 14.0
## raio (px) -> [corte que desce, corte que sobe].
const SHEETS := {
	30: [preload("res://assets/vfx/slash_fire_30.png"), preload("res://assets/vfx/slash_fire_up_30.png")],
	50: [preload("res://assets/vfx/slash_fire_50.png"), preload("res://assets/vfx/slash_fire_up_50.png")],
	82: [preload("res://assets/vfx/slash_fire_82.png"), preload("res://assets/vfx/slash_fire_up_82.png")],
}

var downward: bool = true
## Corte alto e pesado: arco maior, um pouco acima do peito.
var cleave: bool = false


func _init() -> void:
	duration = 0.36
	light_energy = 2.0
	light_color = PyreFx.FLAME


func _ready() -> void:
	super()
	opaque()


func _paint(t: float) -> void:
	var reach := radius + (20.0 if cleave else 12.0)
	var best := 30
	for size: int in SHEETS:
		if absf(size - reach) < absf(best - reach):
			best = size
	var sheet: Texture2D = SHEETS[best][0 if downward else 1]
	var cell := Vector2(sheet.get_width() / float(FRAMES), sheet.get_height())
	var center := Vector2(maxf(distance - 10.0, 0.0), SideView.CHEST.y - (4.0 if cleave else 0.0))
	var corner := (center - Vector2(PAD, cell.y * 0.5)).round()
	var frame := mini(int(t * FRAMES), FRAMES - 1)
	draw_texture_rect_region(sheet, Rect2(corner, cell), Rect2(frame * cell.x, 0, cell.x, cell.y))


## Pontos do caminho do corte que ficam ardendo (ver [FireLickFx]), com o
## mesmo centro e raio que o desenho usa.
static func burn_path(radius: float, distance: float, cleave: bool) -> PackedVector2Array:
	var reach := radius + (20.0 if cleave else 12.0)
	var center := Vector2(maxf(distance - 10.0, 0.0), SideView.CHEST.y - (4.0 if cleave else 0.0))
	# O arco da folha vai de cima (atrás) até embaixo, na frente do herói.
	return FireLickFx.arc_line(center + Vector2(-PAD + 14.0, 0.0), reach * 0.78, -1.15, 1.05, 4)
