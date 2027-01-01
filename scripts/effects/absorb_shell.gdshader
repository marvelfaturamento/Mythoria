shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_back, shadows_disabled, fog_disabled;
// Barreira: quase invisivel de frente, acesa na borda, com placas que pulsam.
uniform vec3 tint : source_color = vec3(1.0);
void fragment() {
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.6);
	vec2 g = UV * vec2(18.0, 12.0); g.x += 0.5 * mod(floor(g.y), 2.0); vec2 f = abs(fract(g) - 0.5);
	float cell = smoothstep(0.40, 0.49, max(f.x, f.y)); float sweep = 0.5 + 0.5 * sin(UV.y * 14.0 - TIME * 3.0);
	ALBEDO = tint * (rim * 0.75 + cell * (0.10 + 0.22 * sweep) * (0.25 + rim)); ALPHA = clamp(rim + cell * 0.3, 0.0, 0.8);
}
