shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// Batida de cada gota no chao: anel que abre e lingua que sobe, no mesmo relogio da queda.
uniform vec3 tint : source_color = vec3(0.6, 0.8, 1.0);
uniform int style = 2;
uniform float radius = 4.5;
uniform float rate = 0.8;
uniform vec2 slope = vec2(0.0);
uniform float amount = 1.0;
uniform float flat_ring = 1.0;
varying float life; varying float grain;
float hash(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
float noise(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.0-2.0*f);return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1,1)),f.x),f.y);}
float fbm(vec2 p){return noise(p)*0.55+noise(p*2.1+7.3)*0.30+noise(p*4.3+3.1)*0.15;}
vec2 place(float seed, float cycle) { float a = 6.28318 * hash(vec2(seed * 91.7, cycle + 0.37)); return vec2(cos(a), sin(a)) * sqrt(hash(vec2(seed * 53.1, cycle + 5.11))); }
void vertex() {
	grain = INSTANCE_CUSTOM.x; float c = TIME * rate * (0.8 + 0.4 * INSTANCE_CUSTOM.z) + grain * 7.0; float f = fract(c); vec2 at = place(grain, floor(c)) * radius * 0.92; life = clamp((f - 0.62) / 0.34, 0.0, 1.0);
	float s = step(0.62, f) * step(grain, amount) * INSTANCE_CUSTOM.y; vec3 base = vec3(at.x, dot(at, slope) + 0.10, at.y);
	if (flat_ring > 0.5) VERTEX = base + vec3(VERTEX.x, 0.0, VERTEX.y) * s * (0.5 + 2.6 * sqrt(life));
	else { vec3 right = normalize((inverse(MODEL_MATRIX) * vec4(INV_VIEW_MATRIX[0].xyz, 0.0)).xyz); VERTEX = base + (right * VERTEX.x + vec3(0.0, VERTEX.y + 0.5, 0.0) * (1.2 + life)) * s * (1.2 + 1.3 * life); }
}
void fragment() {
	vec2 q = UV * 2.0 - 1.0; float r = length(q); float fade = 1.0 - life; float a;
	if (flat_ring > 0.5) { a = smoothstep(0.24, 0.0, abs(r - 0.72)) * fade + smoothstep(0.7, 0.0, r) * fade * fade; }
	else { float y = 1.0 - UV.y; float n = noise(vec2(UV.x * 6.0 + grain * 40.0, y * 4.0 - TIME * 5.0)); float wide = (1.0 - y) * 0.40 * (0.6 + 0.8 * n); a = smoothstep(wide, wide * 0.3, abs(UV.x - 0.5)) * smoothstep(0.0, 0.1, y) * smoothstep(1.0, 0.45, y + life * 0.5) * fade; }
	vec3 c = style == 3 ? mix(vec3(1.0, 0.20, 0.01), vec3(1.5, 0.95, 0.28), a) : mix(tint, vec3(1.0), 0.35 + 0.4 * a); ALBEDO = c * a; ALPHA = a * (style == 2 ? 0.75 : (style == 3 ? 0.8 : 0.45));
}
