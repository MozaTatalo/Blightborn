shader_type canvas_item;
// Atmosfera em tela cheia: neblina da praga à deriva, vinheta escura e
// vinheta vermelha de dano/vida baixa. Tudo em blocos de 1 pixel do viewport
// (640x360) para combinar com a pixel art.

uniform vec2 viewport_size = vec2(640.0, 360.0);
// Posição da câmera no mundo: a neblina fica presa ao chão, não à tela.
uniform vec2 world_offset = vec2(0.0);
uniform vec4 fog_color : source_color = vec4(0.30, 0.38, 0.30, 1.0);
uniform float fog_strength : hint_range(0.0, 1.0) = 0.2;
uniform float vignette_strength : hint_range(0.0, 1.0) = 0.8;
uniform vec4 hurt_color : source_color = vec4(0.55, 0.02, 0.02, 1.0);
// 0 a 1: clarão ao levar dano (decai no script).
uniform float hurt = 0.0;
// 0 a 1: quão perto da morte (pulsa).
uniform float danger = 0.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float value_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x),
		mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x),
		f.y
	);
}

float fbm(vec2 p) {
	return value_noise(p) * 0.55 + value_noise(p * 2.1 + 7.3) * 0.3 + value_noise(p * 4.3 + 1.7) * 0.15;
}

void fragment() {
	vec2 pixel = floor(UV * viewport_size);
	vec2 world = pixel + floor(world_offset);

	// Neblina: bancos largos que derivam devagar; achatada em Y (deitada no chão).
	float n = fbm(vec2(world.x, world.y * 2.0) / 110.0 + vec2(TIME * 0.035, TIME * 0.012));
	float fog = smoothstep(0.42, 0.8, n);
	// Rasteira: some para o alto da tela, não cobre o céu.
	fog *= smoothstep(0.2, 0.65, UV.y);
	fog = floor(fog * 5.0) / 5.0 * fog_strength;  // degraus, sem gradiente liso

	vec2 centered = UV - 0.5;
	float distance_to_center = length(centered * vec2(1.0, 0.8));
	float vignette = smoothstep(0.3, 0.75, distance_to_center) * vignette_strength;

	float pulse = 0.6 + 0.4 * sin(TIME * 5.0);
	float red = clamp(hurt + danger * pulse * 0.6, 0.0, 1.0) * smoothstep(0.15, 0.7, distance_to_center);

	// Compõe as três camadas com "over": neblina, depois vinheta preta,
	// depois vermelho. Trabalha com cor pré-multiplicada e divide no fim.
	vec3 premultiplied = fog_color.rgb * fog * (1.0 - vignette);
	float alpha = vignette + fog * (1.0 - vignette);
	premultiplied = hurt_color.rgb * red + premultiplied * (1.0 - red);
	alpha = red + alpha * (1.0 - red);
	COLOR = vec4(premultiplied / max(alpha, 0.001), alpha);
}
