shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// Onda de choque no chao, com raios e runas.
uniform float power = 1.0;
void fragment() {
	vec2 p = UV * 2.0 - 1.0; float r = length(p), a = atan(p.y, p.x);
	float wave = exp(-pow((r - 0.86) * 15.0, 2.0)) + 0.5 * exp(-pow((r - 0.62) * 24.0, 2.0)); float rays = pow(0.5 + 0.5 * sin(a * 24.0), 6.0) * smoothstep(0.1, 0.5, r) * smoothstep(0.9, 0.6, r) * 0.4;
	ALBEDO = vec3(1.0, 0.72, 0.25) * (wave + rays) * power * step(r, 1.0); ALPHA = clamp((wave + rays) * power, 0.0, 1.0);
}
