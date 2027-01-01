shader_type canvas_item;
// Refaz a pintura do corpo com as cores escolhidas, mantendo o detalhe original.
uniform sampler2D art : filter_linear;
uniform sampler2D mask : filter_linear;
uniform sampler2D marks : filter_linear;
uniform vec3 hair_from = vec3(0.3);
uniform vec3 hair_to = vec3(0.3);
uniform float hair_on = 0.0;
uniform vec3 skin_from = vec3(0.5);
uniform vec3 skin_to = vec3(0.5);
uniform float skin_on = 0.0;
// 0 cabelo original, 1 careca, 2 raspado, 3 raiz pintada sob o penteado
uniform float scalp = 0.0;
uniform bool new_skin = false;
uniform float old_hair = 1.0;
uniform vec3 mark_color = vec3(0.5, 0.05, 0.04);
uniform vec3 mark_channel = vec3(0.0);
uniform bool only_marks = false;

float lum(vec3 c) { return dot(c, vec3(0.30, 0.59, 0.11)); }
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
vec3 dye(vec3 c, vec3 from, vec3 to, float gain, float keep) {
	float l = lum(c) / max(lum(from), 0.02);
	float soft = l < 1.0 ? pow(l, gain) : 1.0 + (l - 1.0) * 0.42;
	to *= 0.90;
	vec3 flat_tone = to * soft;
	vec3 tinted = c * to / max(from, vec3(0.03)) * soft / max(l, 0.02);
	return clamp(mix(flat_tone, tinted, keep), 0.0, 1.0);
}
void fragment() {
	vec3 c = texture(art, UV).rgb;
	vec3 m = texture(mask, UV).rgb;
	m.r *= old_hair;
	float paint = clamp(dot(texture(marks, UV).rgb, mark_channel), 0.0, 1.0);
	if (only_marks) {
		COLOR = vec4(mark_color * paint, 1.0);
	} else {
		float shade = lum(c) / max(lum(skin_from), 0.02);
		vec3 tone = mix(skin_from, skin_to, skin_on);
		vec3 root = mix(hair_from, hair_to, hair_on);
		c = mix(c, dye(c, skin_from, skin_to, 0.92, 0.45), smoothstep(0.10, 0.60, m.g) * skin_on);
		if (!new_skin) c = mix(c, dye(c, hair_from, hair_to * 0.90, 0.80, 0.25), m.r * hair_on);
		float grain = hash(floor(UV * 1400.0));
		vec3 under = new_skin ? c : tone * 0.92;
		float on = smoothstep(0.25, 0.75, m.r);
		vec3 stubble = mix(under, mix(vec3(lum(root)), root, 0.45) * 0.60, 0.26 + 0.20 * grain);
		vec3 rooted = root * (0.55 + 0.25 * grain);
		if (scalp > 0.5 && scalp < 1.5 && !new_skin) c = mix(c, under, on);
		if (scalp > 1.5 && scalp < 2.5) c = mix(c, stubble, on);
		if (scalp > 2.5 && new_skin) c = mix(c, rooted, on);
		float worn = 0.80 + 0.20 * hash(floor(UV * 900.0));
		c = mix(c, mark_color * (0.42 + 0.58 * clamp(shade, 0.0, 1.6)), paint * 0.92 * worn);
		COLOR = vec4(c, 1.0);
	}
}
