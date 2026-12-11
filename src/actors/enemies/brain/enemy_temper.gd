class_name EnemyTemper
extends Resource
## O temperamento de um inimigo: os números que o [EnemyBrain] pesa para
## decidir onde ficar (segurar, avançar, recuar, partir para cima). Sem
## lógica, só o que o designer ajusta. Cada inimigo aponta para o seu em
## [member Enemy.temper]; sem temperamento, vale a perseguição simples.

## Briga de longe (Vigia): segura a faixa de conforto do tiro e recua de quem
## chega. Desligado = briga de perto (Carcaça): a distância é a do golpe, e a
## cabeça decide cerco, fúria e espera.
@export var keeps_distance: bool = true

@export_group("Faixa de conforto")
## Folga (px) para dentro do alcance mínimo do tiro: mais perto que isso, o
## alvo "entrou no espaço dele".
@export var near_margin: float = 15.0
## Folga (px) para dentro do alcance máximo do tiro: mais longe, chega mais.
@export var far_margin: float = 30.0
## Quanto (px) abre além da beira de perto quando recua: passo curto, não fuga.
@export var retreat_step: float = 30.0

@export_group("Recuo")
## Tempo (s) que aguenta recuando sem parar antes de plantar o pé.
@export var retreat_stamina: float = 1.1
## Tempo (s) parado para o fôlego do recuo voltar inteiro.
@export var retreat_rest: float = 2.5
## Depois de cansar (ou encurralado), fica este tempo (s) sem recuar: segura
## o lugar e, com o alvo colado, parte para o golpe de perto.
@export var stand_time: float = 3.0

@export_group("Terreno")
## Não larga o piso em que está (não desce da beirada atrás do alvo).
@export var holds_ground: bool = true
## Tempo (s) sem nenhum tiro possível até desistir do posto e ir atrás.
@export var patience: float = 4.0
## Depois de desistir do posto, tempo (s) em que pode descer de beirada.
@export var release_time: float = 6.0

@export_group("Bando")
## Dá a volta para o outro lado do alvo quando o bando está todo de um lado.
@export var flanks: bool = false
## Tempo máximo (s) tentando dar a volta, e descanso (s) até tentar de novo.
@export var flank_timeout: float = 4.0
@export var flank_rest: float = 6.0

@export_group("Ler o alvo")
## Chance (0 a 1) de entrar em fúria quando o alvo usa a atadura por perto:
## por [member frenzy_time] s vem para cima sem hesitar.
@export_range(0.0, 1.0, 0.05) var heal_frenzy: float = 0.0
@export var frenzy_time: float = 2.2
@export var frenzy_range: float = 260.0
## Com o alvo caído (invulnerável), espera à distância em vez de bater no vazio.
@export var waits_downed: bool = false
