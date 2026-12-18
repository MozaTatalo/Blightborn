class_name AttackData
extends Resource
## Dados de um golpe do combo. Sem lógica: só números para o designer ajustar.
##
## Fases (combate técnico, ver docs/04_Sistemas):
## [b]windup[/b] (antecipação, telegrafa o golpe) ->
## [b]active[/b] (hitbox ligado) ->
## [b]recovery[/b] (vulnerável; só a esquiva cancela).

@export var id: StringName = &"attack"
@export var animation: StringName = &"attack"
@export var damage: int = 10
@export_range(0.0, 1.0, 0.01, "suffix:s") var windup: float = 0.12
@export_range(0.0, 1.0, 0.01, "suffix:s") var active: float = 0.08
@export_range(0.0, 2.0, 0.01, "suffix:s") var recovery: float = 0.25
## Impulso (px/s no chão) dado para frente durante a fase ativa.
@export var lunge_speed: float = 40.0
## Se a esquiva pode cancelar a recuperação deste golpe.
@export var dodge_cancelable: bool = true

@export_group("Custo")

@export_group("Impacto")
## Empurrão (px/s no chão) aplicado a quem leva o golpe.
@export var knockback: float = 90.0
## Congelamento (s reais) quando o golpe conecta.
@export_range(0.0, 0.3, 0.005, "suffix:s") var hitstop: float = 0.05
## Tremor de câmera (0 a 1) quando o golpe conecta.
@export_range(0.0, 1.0, 0.05) var shake: float = 0.2
## Golpe pesado: som e rastro mais fortes.
@export var heavy: bool = false
## Derruba o inimigo atingido (cai de costas e demora a levantar). Chefes
## não caem. Vale para o golpe corpo a corpo; acertos próprios têm o deles
## ([member SkillStrike.knocks_down]).
@export var knocks_down: bool = false
## Lança o inimigo para cima a esta velocidade (px/s); ele cai derrubado.
@export var launch: float = 0.0

@export_group("Combo aéreo")
## Malabarismo: se quem apanha já está no ar, sobe de novo a esta velocidade
## (px/s) e cai devagar junto com o herói. 0 = não segura no ar.
## Ver docs/04_Sistemas/Combate Aereo.md.
@export var juggle: float = 0.0
## No ar, o herói que acerta este golpe para de cair e sobe a esta
## velocidade (px/s): os dois ficam no alto juntos. 0 = segue a queda.
@export var hang: float = 0.0
## Acertou: "Pular" (ou ↑) cancela a recuperação num pulo de perseguição
## (no chão) ou num salto no ar (uma vez por pulo).
@export var jump_cancel: bool = false

@export_group("Encenação de habilidade")
## Impulso vertical (px/s) no começo da fase ativa: positivo salta, negativo
## mergulha.
@export var rise: float = 0.0
## A fase ativa espera o herói tocar o chão e só então solta os acertos.
@export var land_strike: bool = false
## Mergulho do ar: na fase ativa o herói desce em diagonal com a lâmina à
## frente e, se ela acerta alguém, quica para cima a esta velocidade (px/s).
## Sem acerto, só pousa. 0 = não é esse golpe.
@export var pogo: float = 0.0
## Efeito de carga durante a antecipação: [code]&"blade"[/code] (cor da
## classe), [code]&"fire"[/code] ou vazio.
@export var charge: StringName = &""

## A lâmina arde enquanto esta batida toca (ver tools/art/gen_blade_fire.py).
@export var ablaze: bool = false

## Acertos próprios (projéteis, áreas). Vazio = usa o hitbox corpo a corpo do
## herói. Habilidades e classes à distância preenchem (ver [SkillKit]).
var strikes: Array[SkillStrike] = []


func total_duration() -> float:
	return windup + active + recovery
