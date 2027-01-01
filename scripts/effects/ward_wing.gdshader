shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// Asa de luz: penas em tres fileiras, com a raiz clara e a ponta desfeita.
uniform vec3 tint : source_color = vec3(1.0, 0.95, 0.8);
uniform float strength = 1.0;
uniform float phase = 0.0;
float hash(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
float noise(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.0-2.0*f);return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1,1)),f.x),f.y);}
float fbm(vec2 p){return noise(p)*0.55+noise(p*2.1+7.3)*0.30+noise(p*4.3+3.1)*0.15;}
void vertex() { VERTEX.z += sin(TIME * 2.2) * 0.07 * UV.x * UV.x; VERTEX.y += sin(TIME * 2.2 + 0.6) * 0.04 * UV.x; }
void fragment() {
	vec2 p = vec2(UV.x * 1.05, (1.0 - UV.y) * 1.32 - 0.10); float w = 0.0;
	for (int row = 0; row < 3; row++) { float fr = float(row); float len = 0.92 - fr * 0.24;
		for (int i = 0; i < 9; i++) { float k = float(i) / 8.0; vec2 root = vec2(0.04 + 0.42 * k, 0.62 + 0.26 * sin(k * 2.2)); float ang = mix(-1.45, 0.62, k); float l = len * mix(0.55, 0.62, k); vec2 d = vec2(cos(ang), sin(ang)); vec2 q = p - root; float t = dot(q, d) / l; float s = abs(dot(q, vec2(-d.y, d.x))); float wide = mix(0.040, 0.078, smoothstep(0.0, 0.5, t)) * smoothstep(1.02, 0.78, t); float f = step(0.0, t) * smoothstep(wide, wide * 0.45, s) * step(0.001, wide); float vein = smoothstep(0.006, 0.0, s) * step(0.0, t) * step(t, 0.95); w = max(w, f * (0.55 + 0.20 * fr) * (1.15 - 0.55 * t) + vein * 0.5 * (1.0 - t)); } }
	float arm = length(p - vec2(clamp(p.x, 0.04, 0.46), 0.62 + 0.26 * sin(clamp((p.x - 0.04) / 0.42, 0.0, 1.0) * 2.2))); w = max(w, smoothstep(0.050, 0.020, arm) * 1.1);
	w *= strength * (0.85 + 0.15 * sin(TIME * 3.0 + p.y * 8.0)); ALBEDO = mix(tint, vec3(1.0), 0.45) * w; ALPHA = clamp(w, 0.0, 1.0) * 0.72;
}
