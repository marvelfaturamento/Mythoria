shader_type canvas_item;
// Achata o relevo (ou o brilho) da textura original na borda do cabelo retirado.
uniform sampler2D art : filter_linear;
uniform sampler2D rim : filter_linear;
uniform vec3 plain = vec3(0.5, 0.5, 1.0);
void fragment() {
	vec3 c = texture(art, UV).rgb;
	if (plain.b > 0.9) c.b = 1.0;
	COLOR = vec4(mix(c, plain, texture(rim, UV).r), 1.0);
}
