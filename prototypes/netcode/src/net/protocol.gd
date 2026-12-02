class_name Protocol
extends RefCounted
## Tipos de pacote e números da rede do protótipo.

const PORT := 24565
const TICK_RATE := 60
## O servidor manda um retrato da sala a cada tantos passos (20 por segundo).
const SNAPSHOT_EVERY := 3
## Atraso (passos) com que o cliente desenha os outros, para o movimento ficar liso.
const INTERP_TICKS := 6
## Teto (passos) da compensação de atraso a favor de quem esquiva: 200 ms.
const MAX_COMPENSATION := 12
## Cada pacote de entrada repete as últimas, para aguentar perda.
const INPUT_REDUNDANCY := 4
## Bytes de cabeçalho (IP + UDP + ENet) somados a cada pacote na conta de banda.
const PACKET_OVERHEAD := 40

## Cliente -> servidor.
const INPUT := 1
const CONFIG := 5
## Servidor -> cliente.
const SNAPSHOT := 2
const EVENT := 3
const WELCOME := 4
const STATS := 6

const EVENT_ENEMY_DAMAGED := 1
const EVENT_HURT := 2
const EVENT_DODGED := 3

## Posições viajam em 1/8 de pixel dentro de 16 bits.
const POSITION_SCALE := 8.0
