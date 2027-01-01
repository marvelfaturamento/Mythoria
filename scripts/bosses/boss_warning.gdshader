shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// Aviso no chao: o miolo enche ate a borda no instante do golpe.
uniform vec4 tint : source_color = vec4(1.0, 0.3, 0.1, 1.0);
uniform float fill = 0.0;
uniform float flash = 0.0;
uniform float line = 0.0;
float hash(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5); }
float noise(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y); }
void fragment() {
	vec2 p = UV * 2.0 - 1.0; float r = mix(length(p), max(abs(p.x), abs(p.y) * 0.999), line); float grow = mix(r, UV.y, line);
	float edge = smoothstep(0.90, 0.955, r) * smoothstep(1.0, 0.975, r); float inner = smoothstep(0.80, 0.82, r) * smoothstep(0.84, 0.82, r) * (1.0 - line);
	float a = atan(p.y, p.x); float ticks = step(0.5, fract(a * 36.0 / 6.28318)) * smoothstep(0.83, 0.85, r) * smoothstep(0.90, 0.88, r) * (1.0 - line);
	float body = step(r, 0.97) * step(grow, fill) * (0.30 + 0.35 * noise(p * 7.0 + fill * 3.0)); float front = smoothstep(0.06, 0.0, abs(grow - fill)) * step(r, 0.97);
	float power = edge + inner * 0.6 + ticks * 0.5 + body + front * 0.7 + flash * step(r, 0.97);
	ALBEDO = mix(tint.rgb, vec3(1.0, 0.95, 0.8), clamp(flash + front * 0.5, 0.0, 1.0)) * (1.0 + edge); ALPHA = clamp(power + 0.10 * step(r, 0.97), 0.0, 0.95) * tint.a;
}
