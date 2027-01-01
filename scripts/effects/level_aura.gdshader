shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// Labaredas douradas que sobem coladas ao corpo.
uniform float power = 1.0;
float hash(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
float noise(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); float w = 12.0; vec2 a = vec2(mod(i.x, w), i.y), b = vec2(mod(i.x + 1.0, w), i.y); return mix(mix(hash(a), hash(b), f.x), mix(hash(a + vec2(0, 1)), hash(b + vec2(0, 1)), f.x), f.y); }
void vertex() { float h = 1.0 - UV.y; VERTEX.xz *= 1.0 + 0.16 * sin(UV.x * 37.7 + TIME * 9.0) * h + 0.10 * sin(UV.x * 62.8 - TIME * 13.0) * h; }
void fragment() {
	float h = 1.0 - UV.y; float n = noise(vec2(UV.x * 12.0, h * 2.2 - TIME * 3.4)) * 0.62 + noise(vec2(UV.x * 24.0, h * 5.0 - TIME * 5.5)) * 0.38;
	float f = smoothstep(h * 0.95, h * 0.95 + 0.30, n + 0.16) * smoothstep(0.0, 0.06, h); float rim = pow(1.0 - abs(dot(normalize(NORMAL), VIEW)), 1.3);
	vec3 c = mix(vec3(1.0, 0.36, 0.02), vec3(1.0, 0.86, 0.34), f); ALBEDO = c * f * (0.20 + 1.0 * rim) * power; ALPHA = clamp(f * power, 0.0, 1.0);
}
