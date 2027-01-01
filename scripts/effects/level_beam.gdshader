shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// Coluna de luz que desce do ceu, com fios correndo para cima.
uniform float power = 1.0;
void fragment() {
	float face = abs(dot(normalize(NORMAL), VIEW)); float core = pow(face, 2.2);
	float lines = 0.5 + 0.5 * sin(UV.x * 125.66 + sin(UV.y * 20.0 + TIME * 6.0) * 1.5); lines *= 0.5 + 0.5 * sin(UV.x * 50.27 - TIME * 4.0);
	float run = 0.65 + 0.35 * sin(UV.y * 60.0 + TIME * 26.0 + UV.x * 25.13); float top = smoothstep(0.0, 0.30, UV.y);
	ALBEDO = mix(vec3(1.0, 0.62, 0.16), vec3(1.0, 0.96, 0.80), core) * (core * 0.55 + lines * run * 0.35) * top * power; ALPHA = clamp(core * power, 0.0, 1.0);
}
