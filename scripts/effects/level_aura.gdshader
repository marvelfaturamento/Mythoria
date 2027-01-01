shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// Labaredas que sobem em volta do corpo: gota larga embaixo, linguas no topo.
uniform float power = 1.0;
uniform float clock = 0.0;
uniform float depth = 0.0;
uniform float front = 0.0;
float hash(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
float noise(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y); }
void vertex() {
	// Gira so em torno do eixo vertical, para a chama ficar de pe.
	vec3 at = MODEL_MATRIX[3].xyz; vec3 to = CAMERA_POSITION_WORLD - at; to.y = 0.0; to = normalize(to); vec3 side = normalize(cross(vec3(0, 1, 0), to));
	float size = length(MODEL_MATRIX[1].xyz);
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(at + (side * VERTEX.x + vec3(0, VERTEX.y, 0)) * size + to * depth, 1.0);
}
void fragment() {
	float h = 1.0 - UV.y; float x = (UV.x - 0.5) * 2.0; float t = clock;
	float sway = (noise(vec2(h * 3.0 - t * 3.0, 7.0)) - 0.5) * 0.30 * h;
	float tongue = noise(vec2((x + sway) * 5.0 + 20.0, h * 1.6 - t * 3.6)) * 0.60 + noise(vec2((x + sway) * 11.0 + 50.0, h * 3.4 - t * 6.2)) * 0.40;
	float body = 0.30 + 0.34 * smoothstep(0.0, 0.16, h) - 0.50 * pow(h, 1.7);
	float d = abs(x + sway) - body - (tongue - 0.52) * (0.34 + 0.62 * h);
	float fill = smoothstep(0.05, -0.20, d); float edge = smoothstep(0.03, -0.03, d) * smoothstep(-0.22, -0.02, d);
	float streak = smoothstep(0.45, 0.85, noise(vec2((x + sway) * 17.0 + 9.0, h * 2.0 - t * 5.0)));
	float a = (edge * 1.15 + fill * (0.16 + 0.34 * streak) * (1.0 - 0.75 * front)) * smoothstep(0.0, 0.05, h) * (1.0 - 0.55 * front);
	vec3 c = mix(vec3(1.0, 0.36, 0.01), vec3(1.0, 0.76, 0.20), clamp(edge * 0.9 + streak * 0.5, 0.0, 1.0));
	ALBEDO = c * a * power; ALPHA = clamp(a * power, 0.0, 1.0);
}
