shader_type spatial;
render_mode cull_disabled, diffuse_burley;
// Capa rasgada: UV.y desce do ombro a barra.
uniform vec3 cloth : source_color = vec3(0.07, 0.05, 0.11);
uniform vec3 glow : source_color = vec3(0.55, 0.25, 1.0);
float hash(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5); }
float noise(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y); }
void vertex() {
	float h = UV.y * UV.y; float x = UV.x * 2.0 - 1.0;
	VERTEX.z += -h * (0.05 + 0.05 * sin(TIME * 1.7 + x * 2.0) + 0.035 * sin(TIME * 3.1 + x * 5.0 + UV.y * 4.0)); VERTEX.x += h * 0.03 * sin(TIME * 1.3 + UV.y * 3.0);
	NORMAL = normalize(NORMAL + vec3(0.45 * cos(x * 19.0), 0.0, 0.0));
}
void fragment() {
	float torn = noise(vec2(UV.x * 15.0, 2.0)) * 0.16 + noise(vec2(UV.x * 46.0, 7.0)) * 0.06; float hole = noise(UV * vec2(9.0, 13.0) + 3.0);
	float edge = 1.0 - torn - UV.y; if (edge < 0.0 || (hole > 0.86 && UV.y > 0.45)) discard;
	float weave = 0.85 + 0.15 * sin(UV.x * 900.0) * sin(UV.y * 1300.0); ALBEDO = cloth * weave * (0.7 + 0.6 * noise(UV * 24.0)); ROUGHNESS = 1.0; SPECULAR = 0.0; if (!FRONT_FACING) ALBEDO *= 0.55;
	EMISSION = glow * (smoothstep(0.045, 0.0, edge) + smoothstep(0.80, 0.86, hole) * step(0.45, UV.y) * 0.7) * (0.6 + 0.3 * sin(TIME * 2.0 + UV.x * 9.0));
}
