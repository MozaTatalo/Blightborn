class_name WorkCatalog
extends RefCounted
## As obras da região: o que a comunidade ergue junta, com cinzas guardadas.
##
## Regras em [ServerWorks]; desenho em docs/04_Sistemas/Mundo Vivo Online.md.
## Metas e efeitos são provisórios, para o Italo ajustar.

const FORWARD_FIRE := &"forward_fire"
const BARRICADE := &"barricade"
const BELL_TOWER := &"bell_tower"

## Ataduras a mais por saída com a Fogueira Avançada de pé.
const FIRE_BANDAGES := 1
## Multiplicador da subida da praga com a Barricada de pé.
const BARRICADE_RISE := 0.75
## Multiplicador do prêmio dos eventos com a Torre do Sino de pé.
const BELL_PRIZE := 1.5

static var _works: Array[WorkData] = []


static func all() -> Array[WorkData]:
	if _works.is_empty():
		_works = [
			WorkData.make(FORWARD_FIRE, "Fogueira Avançada", "todos saem do Refúgio com +%d atadura" % FIRE_BANDAGES, 150),
			WorkData.make(BARRICADE, "Barricada", "a praga sobe 25% mais devagar", 250),
			WorkData.make(BELL_TOWER, "Torre do Sino", "eventos vencidos pagam 50% a mais", 200),
		]
	return _works


static func find(work_id: StringName) -> WorkData:
	for work: WorkData in all():
		if work.id == work_id:
			return work
	return null
