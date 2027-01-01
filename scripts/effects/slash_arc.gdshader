shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// Lamina de luz: corre de uma ponta a outra, afina e se desfaz em fiapos.
uniform vec3 tint : source_color = vec3(0.85, 0.92, 1.0);
uniform float age = 0.0;
uniform float side = 1.0;
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y); }
void fragment() {
	float t = side > 0.0 ? UV.x : 1.0 - UV.x; float head = smoothstep(0.0, 0.45, age) * 1.25; float tail = smoothstep(0.25, 1.0, age) * 1.2 - 0.1; float w = smoothstep(head, head - 0.10, t) * smoothstep(tail, tail + 0.35, t);
	float edge = 1.0 - UV.y; float streak = noise(vec2(UV.y * 14.0, t * 2.5 + age)); float body = pow(edge, 1.4) * (0.35 + 0.75 * streak) + smoothstep(0.80, 0.97, edge) * 1.2; w *= body * (1.0 - age * 0.6);
	ALBEDO = mix(tint, vec3(1.0), clamp(body - 0.35, 0.0, 0.85)) * w * 1.25; ALPHA = clamp(w, 0.0, 1.0) * 0.55;
}
