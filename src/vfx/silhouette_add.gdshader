shader_type canvas_item;
// Silhueta acesa: só o recorte do quadro, cheio da cor do vértice, somando
// luz (os vultos em brasa do avanço do Aurélio, estilo liso dos efeitos).
render_mode unshaded, blend_add;

varying vec4 tint;

void vertex() {
	tint = COLOR;
}

void fragment() {
	float a = texture(TEXTURE, UV).a;
	COLOR = vec4(tint.rgb, a * tint.a);
}
