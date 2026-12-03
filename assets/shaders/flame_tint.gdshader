shader_type canvas_item;
render_mode unshaded;
// Chama recolorida: troca o laranja do fogo pela cor pedida, guardando o
// claro e o escuro do desenho. amount = 0 deixa o fogo como é.

uniform vec4 tint : source_color = vec4(1.0);
uniform float amount : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec4 flame = texture(TEXTURE, UV);
	float light = dot(flame.rgb, vec3(0.35, 0.5, 0.15));
	// Do escuro da cor, pela cor cheia, até o miolo quase branco.
	vec3 dyed = mix(tint.rgb * 0.35, tint.rgb, smoothstep(0.15, 0.55, light));
	dyed = mix(dyed, tint.rgb * 0.5 + vec3(0.6), smoothstep(0.55, 0.95, light));
	COLOR = vec4(mix(flame.rgb, dyed, amount), flame.a);
}
