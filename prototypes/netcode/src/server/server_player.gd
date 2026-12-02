class_name ServerPlayer
extends RefCounted
## Um herói do ponto de vista do servidor: de quem é, o estado oficial e a
## fila de entradas que chegaram do cliente e ainda não foram usadas.

var id: int = 0
## Conexão dona do herói (0 = herói falso, movido pelo próprio servidor).
var peer: int = 0
var state := HeroState.new()
## passo do cliente -> botões.
var inputs: Dictionary[int, int] = {}
## Próximo passo do cliente que o servidor espera usar.
var next_tick: int = -1
var last_buttons: int = 0
## Último passo do cliente já aplicado (volta no retrato para a correção).
var ack: int = 0
## Ida e volta medida (passos), suavizada.
var rtt_ticks: float = 0.0
## Inimigos já acertados pelo golpe em curso.
var struck: Dictionary[int, bool] = {}
## Ataques inimigos que já acertaram este herói / de que ele já esquivou.
var hit_by: Dictionary[int, bool] = {}
var dodged: Dictionary[int, bool] = {}
var bytes_out: int = 0
## Herói falso: lado em que anda e passos até mudar de ideia.
var bot_dir: int = 0
var bot_wait: int = 0
