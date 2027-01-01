shader_type spatial;
render_mode cull_disabled, diffuse_burley;
// Folhas em cartoes: forma recortada por formula, nervura e balanco de vento.
uniform vec3 dark : source_color = vec3(0.04, 0.09, 0.02);
uniform vec3 light : source_color = vec3(0.20, 0.33, 0.07);
varying float tone;
void vertex() {
	float id = float(INSTANCE_ID); tone = fract(sin(id * 12.9898) * 43758.5); float h = UV.y;
	VERTEX.x += h * 0.10 * sin(TIME * 1.9 + id * 0.7); VERTEX.z += h * h * (0.25 + 0.10 * sin(TIME * 2.3 + id));
}
void fragment() {
	float y = UV.y; float x = abs(UV.x - 0.5) * 2.0; float wide = sin(3.14159 * pow(clamp(y, 0.0, 1.0), 0.72)) * 0.86; wide *= 1.0 - 0.10 * step(0.5, fract(y * 9.0));
	if (x > wide) discard;
	float rib = smoothstep(0.05, 0.0, x) + 0.4 * smoothstep(0.10, 0.0, abs(fract(y * 6.0 - x * 1.4) - 0.5) - 0.42);
	vec3 c = mix(dark, light, clamp(0.25 + 0.55 * y + 0.4 * (tone - 0.5), 0.0, 1.0)); ALBEDO = c * (1.0 + 0.25 * rib); ROUGHNESS = 0.55; SPECULAR = 0.3; BACKLIGHT = light * 0.3;
}
