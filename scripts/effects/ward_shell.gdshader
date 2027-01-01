shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_back, shadows_disabled, fog_disabled;
// Casca do escudo: cada elemento tem seu desenho; hit acende a casca inteira.
uniform vec3 tint : source_color = vec3(0.6, 0.8, 1.0);
uniform int style = 0;
uniform float strength = 1.0;
uniform float hit = 0.0;
varying vec3 at;
float hash(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
float noise(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.0-2.0*f);return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1,1)),f.x),f.y);}
float fbm(vec2 p){return noise(p)*0.55+noise(p*2.1+7.3)*0.30+noise(p*4.3+3.1)*0.15;}
float cells(vec2 p) { vec2 i = floor(p), f = fract(p); float a = 9.0, b = 9.0; for (int x = -1; x <= 1; x++) for (int y = -1; y <= 1; y++) { vec2 g = vec2(float(x), float(y)); vec2 o = vec2(hash(mod(i + g, vec2(14.0, 64.0))), hash(mod(i + g, vec2(14.0, 64.0)) + 31.7)); float d = length(g + o - f); if (d < a) { b = a; a = d; } else if (d < b) b = d; } return b - a; }
void vertex() { at = VERTEX; }
void fragment() {
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.2); float u = UV.x, v = UV.y; float w = 0.0; vec3 c = tint; float solid = 0.0;
	if (style == 2) { float e = cells(vec2(u * 14.0, v * 9.0)); float edge = smoothstep(0.10, 0.0, e); float frost = fbm(vec2(u * 30.0, v * 18.0)); w = rim * 0.9 + edge * (0.18 + 0.55 * rim) + frost * rim * 0.5; c = mix(tint, vec3(0.94, 1.0, 1.0), edge * 0.6 + frost * 0.4); solid = rim * 0.45 + edge * 0.10; }
	else if (style == 3) { float n = fbm(vec2(u * 14.0, v * 7.0 + TIME * 1.6)); float m = fbm(vec2(u * 24.0 + 3.0, v * 12.0 + TIME * 2.6)); float f = smoothstep(0.46, 0.74, n * 0.6 + m * 0.4 + rim * 0.22 + v * 0.10); w = f * (0.35 + 0.9 * rim) + rim * 0.45; c = mix(vec3(1.3, 0.22, 0.03), vec3(1.8, 1.25, 0.45), f * (0.5 + 0.5 * m)); }
	else if (style == 0) { vec2 g = vec2(u * 24.0, v * 13.0); g.x += 0.5 * mod(floor(g.y), 2.0); vec2 f = abs(fract(g) - 0.5); float hex = smoothstep(0.38, 0.49, max(f.x, f.y)); float scan = smoothstep(0.07, 0.0, abs(fract(v * 1.0 - TIME * 0.35) - 0.5)); float on = step(0.72, hash(floor(g) + floor(TIME * 1.5))); w = rim * 0.85 + hex * (0.10 + 0.5 * rim) + scan * 0.35 + on * (0.06 + 0.22 * rim); }
	else if (style == 1) { float ray = pow(abs(sin(u * 3.14159 * 12.0 + TIME * 0.4)), 14.0) * smoothstep(0.1, 0.5, v); float wave = smoothstep(0.05, 0.0, abs(fract(v * 2.0 + TIME * 0.5) - 0.5)); w = rim * 1.0 + ray * (0.08 + 0.35 * rim) + wave * 0.25 * (0.3 + rim); c = mix(tint, vec3(1.0, 0.98, 0.9), rim * 0.5); }
	else if (style == 4) { float e = cells(vec2(u * 14.0, v * 5.0)); float edge = smoothstep(0.14, 0.0, e); w = rim * 0.6 + edge * (0.25 + 0.5 * rim); c = mix(tint, vec3(0.45, 0.85, 0.25), edge); solid = rim * 0.35 + edge * 0.2; }
	else { float n = fbm(vec2(u * 12.0 + sin(TIME + v * 9.0) * 0.3, v * 6.0 + TIME * 0.9)); w = rim * (0.55 + 0.9 * n) + smoothstep(0.60, 0.82, n) * (0.25 + 0.6 * rim); solid = rim * n * 0.5; if (style == 6) { float beat = 0.7 + 0.3 * pow(abs(sin(TIME * 3.4)), 6.0); w *= beat; } }
	w = (w + hit * (0.35 + rim)) * strength; float k = clamp(w, 0.0, 1.6); ALBEDO = mix(c, vec3(1.0), hit * 0.5) * k; ALPHA = clamp(solid * strength + k * 0.28, 0.0, 0.85);
}
