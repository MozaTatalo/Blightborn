class_name EnemyMove
extends Resource
## Um golpe do repertório de um inimigo. Sem lógica: só números para o
## designer ajustar. Quem escolhe o golpe é o estado Chase ([method
## Enemy.pick_move]) e quem executa é o estado Attack.
##
## Os tempos e o dano são frações dos números do próprio inimigo
## ([member Enemy.attack_windup], [member Enemy.attack_damage]...): o mesmo
## golpe serve à Carcaça e ao Saqueador, cada um com o seu peso.

@export var id: StringName = &"claw"
## Prefixo das animações próprias deste golpe na folha (ex.: &"slam" toca
## slam_windup, slam_strike e slam_recover). Vazio, ou a folha sem elas = as
## comuns (windup, strike, recover).
@export var animation: StringName = &""
## Cuspe: em vez de ligar o golpe do corpo, solta um [AcidSpit].
@export var spit: bool = false
## Com [member spit]: em vez da gota em arco, uma lasca de osso em linha reta
## ([BoneShard], o tiro do Vigia).
@export var shard: bool = false

@export_group("Especial")
## Golpe que não é do corpo nem cuspe (chefes). &"bury_ward": joga terra no que
## o grupo defende (a pira); &"raise_dead": levanta os mortos guardados na sala
## ([member RoomSpawn.summon]); &"burrow": afunda e surge embaixo do alvo;
## &"dirt_toss": joga torrões de terra com a pá para onde olha ([DirtClod]);
## &"exhume": arranca um morto da terra e o arremessa ([ThrownBody]).
@export var special: StringName = &""
## Dano que, levado durante a antecipação, interrompe o golpe (e ele cambaleia).
## 0 = não se interrompe.
@export var interrupt_damage: int = 0
## Fração da vida da pira que a terra apaga (só &"bury_ward").
@export var ward_damage: float = 0.25

## Na recuperação fica na pose em que o golpe acabou, em vez de tocar a
## animação de recuo comum (que é a de outro golpe).
@export var hold_pose: bool = false
## "raise_dead" que só faz efeito no FIM da antecipação (a Sentença do
## Carrasco): dá para interromper batendo nele. Desligado, os mortos começam
## a subir junto com a conjuração (o Coveiro).
@export var cast_late: bool = false

@export_group("Quando usar")
## Só sai com a vida do inimigo nesta faixa (fração): fases de chefe.
@export_range(0.0, 1.0, 0.05) var health_above: float = 0.0
@export_range(0.0, 1.0, 0.05) var health_below: float = 1.0
## Faixa de distância horizontal (px) até o alvo em que este golpe sai.
@export var min_range: float = 0.0
@export var max_range: float = 30.0
## Diferença de altura (px) tolerada; 0 = a do inimigo ([member Enemy.height_tolerance]).
@export var height: float = 0.0
## Distância (px) em que ele tenta se plantar para usar este golpe.
@export var engage: float = 22.0
## Espera (s) até poder repetir este golpe.
@export var cooldown: float = 0.0

@export_group("Peso")
@export var windup_scale: float = 1.0
@export_range(0.02, 1.0, 0.01, "suffix:s") var active: float = 0.12
@export var recovery_scale: float = 1.0
## Velocidade (px/s) com que avança durante a fase ativa.
@export var lunge: float = 0.0
@export var damage_scale: float = 1.0
@export var knockback_scale: float = 1.0
## Alcance extra rente ao chão, à frente dos pés (px): a onda de terra da
## cravada do Coveiro pega além da pá. 0 = só onde a arma aparece.
@export var ground_reach: float = 0.0

@export_group("Aríete")
## Avançando na fase ativa e batendo numa parede, fica cravado nela este
## tempo (s), de costas abertas (animação "stuck"). 0 = não crava.
@export var stick_time: float = 0.0
## Teto (s) da corrida do aríete: sem parede pela frente, para aqui.
@export var charge_time: float = 0.0

@export_group("Onda de choque")
## Alcance (px) da onda que corre pelo chão depois do golpe ([GroundWave]):
## pula-se por cima, morre na beira do piso ou na parede. 0 = sem onda.
@export var wave_range: float = 0.0
## De onde a onda nasce, à frente dos pés (px), e a velocidade (px/s).
@export var wave_start: float = 100.0
@export var wave_speed: float = 260.0
## Dano da onda, como fração do dano do inimigo.
@export var wave_damage: float = 0.8
## Com a vida abaixo desta fração, sai também uma onda para trás.
@export_range(0.0, 1.0, 0.05) var wave_back_below: float = 0.0

@export_group("Torrões")
## Torrões de terra ([DirtClod]) que o golpe solta: ao surgir da cova
## (&"burrow"), este tanto para cada lado; jogando com a pá (&"dirt_toss",
## &"bury_ward"), este tanto para a frente. Máximo 3.
@export_range(0, 3) var clods: int = 0
## Dano de cada torrão, como fração do dano do inimigo.
@export var clod_damage: float = 0.5

@export_group("Peso")
## Depois de acertar, salta para trás com esta velocidade (px/s): a
## estocada do Vigia o joga para longe do alvo, já com o tiro pronto.
## 0 = fica onde está.
@export var recoil: float = 0.0

@export_group("Sequência")
## Quantos golpes do corpo saem em sequência (a garra tripla do Colosso).
@export_range(1, 5) var hits: int = 1
## Pausa (s) entre um golpe e o próximo da sequência; nela ele se vira para o alvo.
@export_range(0.05, 1.0, 0.01, "suffix:s") var hit_gap: float = 0.2

@export_group("Cuspe")
## Quantas gotas saem, uma atrás da outra.
@export_range(1, 5) var spit_count: int = 1
## Tempo (s) entre uma gota e a próxima.
@export_range(0.05, 1.0, 0.01, "suffix:s") var spit_gap: float = 0.25
## Distância (px) entre os pontos em que as gotas caem; a do meio cai no alvo.
@export var spit_spread: float = 0.0
## Cada gota mira de novo em onde o alvo está na hora em que sai (persegue
## quem corre), em vez de cair em fila em volta do ponto travado.
@export var spit_track: bool = false
## Tamanho da gota (1 = a da Carcaça).
@export var spit_scale: float = 1.0
## Tempo de voo a mais (s): a gota sobe mais alto e demora mais para cair.
@export var spit_loft: float = 0.0
