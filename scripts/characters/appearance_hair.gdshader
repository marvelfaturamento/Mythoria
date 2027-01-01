shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
// Fios pintados por formula: UV.x da a volta na mecha, UV.y vai da raiz a ponta.
uniform vec3 tint : source_color = vec3(0.2, 0.1, 0.05);
uniform float metal = 0.0;
uniform float feather = 0.0;

float hash(float n) { return fract(sin(n * 78.233) * 43758.5); }
float strand(float x) { float i = floor(x); float f = smoothstep(0.0, 1.0, fract(x)); return mix(hash(i), hash(i + 1.0), f); }
void fragment() {
	float wave = UV.x + 0.035 * sin(UV.y * 9.0 + COLOR.r * 20.0);
	float fine = strand(wave * 74.0 + COLOR.r * 300.0) * 0.55 + strand(wave * 31.0 + COLOR.r * 90.0) * 0.45;
	float next = strand((wave + 0.006) * 74.0 + COLOR.r * 300.0) * 0.55 + strand((wave + 0.006) * 31.0 + COLOR.r * 90.0) * 0.45;
	vec3 c = tint * mix(1.05, 2.10, fine) * (0.86 + 0.28 * COLOR.r);
	c *= mix(0.78, 1.0, smoothstep(0.0, 0.22, UV.y));
	c = mix(c, c * 1.25 + 0.015, smoothstep(0.55, 1.0, UV.y));
	float vane = abs(fract(UV.y * 22.0 + abs(UV.x * 2.0 - 1.0) * 5.0) - 0.5);
	c *= mix(1.0, 0.72 + 0.55 * vane, feather);
	ALBEDO = mix(c, tint, metal);
	METALLIC = metal * 0.7;
	ROUGHNESS = mix(0.52, 0.34, metal);
	SPECULAR = mix(0.18, 0.5, metal);
	NORMAL = normalize(NORMAL + TANGENT * (fine - next) * 1.5 * (1.0 - metal));
}
