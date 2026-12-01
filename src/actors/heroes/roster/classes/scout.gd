class_name ScoutClass
extends RefCounted
## Andarilho · Batedor: besta de repetição. Luta de longe e fura fileiras,
## mas é o mais frágil dos quatro e sofre quando é cercado.
## Desenho e orçamento em docs/04_Sistemas/Classes e Habilidades.md.

const A1 := &"attack_1"
const A2 := &"attack_2"
const A3 := &"attack_3"


static func build() -> ClassData:
	var c := ClassData.new()
	c.id = &"scout"
	c.title = "Batedor"
	c.weapon = "besta de repetição"
	c.style = "Virotes de longe. Mantém distância ou morre."
	c.damage_type = "perfurante"
	c.sheet_path = "res://assets/sprites/heroes/wanderer_crossbow"
	c.trail_color = Color(1.0, 0.7, 0.35)
	c.max_health = 80
	c.move_speed = 72.0
	c.dodge_stamina_cost = 20.0
	c.ranged = true
	c.ratings = {"dano": 2, "alcance": 5, "ritmo": 3, "defesa": 1, "controle": 4}
	c.combo = [
		SkillKit.shot(&"bolt_1", A1, Vector3(0.14, 0.05, 0.24), 8.0, [SkillKit.bolt(7, 150.0)]),
		SkillKit.shot(&"bolt_2", A2, Vector3(0.14, 0.05, 0.24), 8.0, [SkillKit.bolt(7, 150.0)]),
		SkillKit.shot(&"bolt_3", A3, Vector3(0.26, 0.06, 0.40), 14.0, [SkillKit.bolt(13, 170.0, 0.0, true, true)], true),
	]
	c.skills = [
		SkillKit.skill(&"ember_bolt", 1, "Virote em Brasa", "Um virote pesado que incendeia o alvo.", [
			SkillKit.beat(A3, Vector3(0.16, 0.06, 0.26), 0.0, [SkillKit.bolt(24, 190.0, 0.0, false, true, &"burn", 0.0, 7.0, 340.0)], true),
		]),
		SkillKit.skill(&"fan", 2, "Leque", "Cinco virotes abertos em leque. De perto, todos acertam.", [
			SkillKit.beat(A1, Vector3(0.14, 0.08, 0.30), 0.0, [
				SkillKit.bolt(13, 130.0, -24.0), SkillKit.bolt(13, 130.0, -12.0), SkillKit.bolt(13, 130.0), SkillKit.bolt(13, 130.0, 12.0), SkillKit.bolt(13, 130.0, 24.0),
			]),
		]),
		SkillKit.skill(&"backstep_volley", 3, "Salva Recuada", "Salta para trás disparando quatro virotes que atravessam.", [
			SkillKit.beat(A2, Vector3(0.08, 0.20, 0.30), -260.0, [
				SkillKit.bolt(24, 170.0, 0.0, true), SkillKit.bolt(24, 170.0, -5.0, true, false, &"", 0.05),
				SkillKit.bolt(24, 170.0, 5.0, true, false, &"", 0.10), SkillKit.bolt(24, 170.0, 0.0, true, true, &"", 0.15),
			]),
		]),
		SkillKit.skill(&"iron_rain", 4, "Chuva de Ferro", "Dispara para o alto. Os virotes caem numa área à frente.", [
			SkillKit.beat(A3, Vector3(0.30, 0.55, 0.40), 0.0, _rain(), true),
		]),
	]
	return c


static func _rain() -> Array[SkillStrike]:
	var strikes: Array[SkillStrike] = []
	for index: int in 11:
		var distance := 46.0 + 22.0 * float(index % 4)
		var spread := -26.0 + 26.0 * float((index * 2) % 3)
		var hit := SkillKit.front(16, distance, 24.0, 60.0, index % 3 == 2, &"", 0.05 * float(index))
		hit.spread = spread
		strikes.append(hit)
	return strikes
