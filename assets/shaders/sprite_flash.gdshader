shader_type canvas_item;
// Material dos sprites de ator (SheetVisual):
// - clarão de dano: mistura o sprite com uma cor chapada (branco por padrão);
// - luz contida: atores recebem só parte da luz das chamas, senão o herói
//   estoura de claro debaixo da própria lanterna;
// - luz com volume: o lado do desenho virado para a chama clareia mais, na
//   cor do próprio desenho e caindo aos poucos para dentro do corpo. Não é
//   contorno: nada é somado por cima (o contorno laranja foi reprovado).

uniform float flash : hint_range(0.0, 1.0) = 0.0;
uniform vec4 flash_color : source_color = vec4(1.0);
uniform float light_gain : hint_range(0.0, 2.0) = 0.4;
// Força da luz com volume (0 = sem).
uniform float shape_gain : hint_range(0.0, 4.0) = 2.6;
// -1 quando o quadro está espelhado (o lado da luz troca na textura).
uniform float facing = 1.0;
// Para onde o volume do desenho "olha" neste pixel: a direção do vazio mais
// próximo, medida pela transparência em volta (3 anéis de 8 amostras).
varying vec2 bulge;

void fragment() {
	COLOR.rgb = mix(COLOR.rgb, flash_color.rgb, flash);
	vec2 px = TEXTURE_PIXEL_SIZE;
	vec2 push = vec2(0.0);
	for (int ring = 1; ring <= 3; ring++) {
		float reach = float(ring) * 2.0;
		for (int index = 0; index < 8; index++) {
			float angle = float(index) * 0.7853982;
			vec2 dir = vec2(cos(angle), sin(angle));
			push += dir * (1.0 - texture(TEXTURE, UV + dir * px * reach).a) / float(ring);
		}
	}
	bulge = push / 6.0;
}

void light() {
	vec3 lit = LIGHT_COLOR.rgb * COLOR.rgb * LIGHT_ENERGY * light_gain;
	vec2 toward = normalize(LIGHT_DIRECTION.xy + vec2(0.0001));
	toward.x *= facing;
	float facing_light = clamp(dot(bulge, toward) * 1.6, 0.0, 1.0);
	lit += LIGHT_COLOR.rgb * COLOR.rgb * LIGHT_ENERGY * facing_light * shape_gain * COLOR.a;
	LIGHT = vec4(lit, LIGHT_COLOR.a);
}
