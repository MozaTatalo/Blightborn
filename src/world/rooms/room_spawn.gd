class_name RoomSpawn
extends RefCounted
## Um inimigo que mora numa sala: quem é e onde fica. Só dados.
##
## O [member id] é fixo e único dentro da sala. É por ele que o estado do
## mundo ([code]WorldState[/code]) lembra quem já morreu, e é por ele que um
## servidor vai dizer a todos os jogadores da sala de qual inimigo se trata.

## Tipo dos Saqueadores: a outra facção, que briga com a praga.
const RAIDER := &"raider"

var id: StringName
## Tipo do inimigo (ver [RoomPopulation.SCENES]).
var kind: StringName
## Posição dos pés (coordenadas da sala; y negativo = acima do chão).
var at: Vector2
## Quanto ele ronda para cada lado do ponto (px).
var roam: float = 60.0
## Só aparece durante a Invasão dos Saqueadores.
var invasion_only: bool = false
var is_boss: bool = false
## Chefe global da região: raro, só fica de pé quando a região diz que ele
## despertou, e a vida dele é uma só para todos (ver [ServerRegion]).
var global_boss: bool = false
## Nome mostrado na barra de vida (só chefe).
var title: String = ""
## Final de defesa: só aparece este tempo (s) depois de a defesa começar
## (negativo = morador comum, de pé desde o começo).
var wave_at: float = -1.0
## Bando a que pertence (vazio = sozinho). O bando inteiro caído volta junto,
## e mais depressa do que um morador solto (ver [ServerRoom]).
var pack: StringName = &""
## Morto guardado para o chefe levantar ("levantar os mortos"): não fica de
## pé sozinho, só quando o chefe chama, e pode voltar a cada chamado. Não
## conta para limpar a sala.
var summon: bool = false
## Com [member summon]: não sobe no chamado comum; é o morto que o chefe
## arremessa na entrada e levanta onde cair ([ThrownBody]).
var thrown: bool = false
## Com [member summon]: condenado. Já está na sala desde o começo, pendurado
## na forca ([member Enemy.hanged]); o chamado do chefe o solta. Morto
## pendurado, não volta.
var hanged: bool = false
## Com [member hanged], no mundo aberto: emboscada. Despenca da corda
## sozinho quando um herói passa a até tantos px dele (0 = só a Sentença
## do chefe solta).
var drop_range: float = 0.0
## Quantos mortos guardados sobem a cada chamado do chefe (os primeiros que
## não estiverem de pé). A sala guarda mais covas do que isso, para o chamado
## vir cheio mesmo com alguns da leva anterior ainda vivos.
const SUMMON_BATCH := 4
