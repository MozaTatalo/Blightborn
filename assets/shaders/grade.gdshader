shader_type canvas_item;
// Acabamento de cor da tela inteira, pixel a pixel (não borra nada):
// sombras puxadas para o frio, luzes para o quente e um pouco mais de
// contraste e de cor. É o que separa o fogo do resto e tira o "cinza geral".

uniform sampler2D screen : hint_screen_texture, filter_nearest;
uniform vec3 shadow_tint : source_color = vec3(0.07, 0.11, 0.2);
uniform vec3 light_tint : source_color = vec3(1.0, 0.86, 0.62);
uniform float split : hint_range(0.0, 1.0) = 0.3;
uniform float contrast : hint_range(0.8, 1.4) = 1.12;
uniform float saturation : hint_range(0.5, 1.6) = 1.18;

void fragment() {
	vec3 color = texture(screen, SCREEN_UV).rgb;
	float luma = dot(color, vec3(0.299, 0.587, 0.114));
	// Sombras frias (soma um azul fundo), luzes quentes (multiplica).
	color += shadow_tint * split * (1.0 - smoothstep(0.0, 0.45, luma));
	color = mix(color, color * light_tint * 1.12, split * smoothstep(0.35, 0.9, luma));
	color = (color - 0.5) * contrast + 0.5;
	luma = dot(color, vec3(0.299, 0.587, 0.114));
	color = mix(vec3(luma), color, saturation);
	COLOR = vec4(clamp(color, 0.0, 1.0), 1.0);
}
