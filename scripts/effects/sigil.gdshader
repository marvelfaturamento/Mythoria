shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// Circulo magico desenhado por formula: aneis, runas e estrela de cada elemento.
// residue deixa o chao congelado, queimado ou rachado por baixo do desenho.
uniform vec3 tint : source_color = vec3(0.6, 0.8, 1.0);
uniform int style = 0;
uniform float reveal = 1.0;
uniform float strength = 1.0;
uniform float residue = 0.0;
uniform float spin = 0.35;
// Aproxima o desenho da camera para a grama nao esconder o circulo.
uniform float lift = 0.14;
float hash(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
float noise(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.0-2.0*f);return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1,1)),f.x),f.y);}
float fbm(vec2 p){return noise(p)*0.55+noise(p*2.1+7.3)*0.30+noise(p*4.3+3.1)*0.15;}
float line(float d, float w) { return smoothstep(w, w * 0.25, abs(d)) + 0.35 * smoothstep(w * 5.0, 0.0, abs(d)); }
float seg(vec2 p, vec2 a, vec2 b) { vec2 q = p - a, e = b - a; return length(q - e * clamp(dot(q, e) / dot(e, e), 0.0, 1.0)); }
vec2 turn(vec2 p, float a) { float c = cos(a), s = sin(a); return vec2(c * p.x - s * p.y, s * p.x + c * p.y); }
float star(vec2 p, int n, int k, float r) { float d = 9.0; for (int i = 0; i < n; i++) { float a = 6.28318 * float(i) / float(n); float b = a + 6.28318 * float(k) / float(n); d = min(d, seg(p, vec2(sin(a), cos(a)) * r, vec2(sin(b), cos(b)) * r)); } return d; }
float rune(vec2 c, float id) {
	float d = seg(c, vec2(0.0, -0.36), vec2(0.0, 0.36)); float h = hash(vec2(id, 3.0)), g = hash(vec2(id, 9.0)), j = hash(vec2(id, 17.0));
	float s = h > 0.5 ? 1.0 : -1.0; d = min(d, seg(c, vec2(0.0, 0.36 - 0.3 * g), vec2(0.26 * s, 0.10 - 0.2 * g)));
	if (j > 0.3) d = min(d, seg(c, vec2(0.0, -0.05), vec2(-0.26 * s, 0.22 * (g - 0.4)))); if (j > 0.65) d = min(d, seg(c, vec2(0.26 * s, 0.10 - 0.2 * g), vec2(0.0, -0.2)));
	return d; }
void vertex() { vec4 v = MODELVIEW_MATRIX * vec4(VERTEX, 1.0); v.xyz *= 1.0 - lift / max(length(v.xyz), 1.0); POSITION = PROJECTION_MATRIX * v; }
void fragment() {
	vec2 p = UV * 2.0 - 1.0; float r = length(p); float t = TIME * spin; float a = atan(p.y, p.x);
	float draw = smoothstep(0.0, 0.05, reveal * 1.06 - r * 0.45 - 0.55 * fract(a / 6.28318 + 0.25));
	float w = 0.0;
	w += line(r - 0.955, 0.010) + line(r - 0.925, 0.005) + line(r - 0.770, 0.008);
	vec2 q = turn(p, t); float band = atan(q.y, q.x) / 6.28318 * 26.0; float id = floor(band); vec2 cell = vec2(fract(band) - 0.5, (r - 0.848) / 0.125);
	w += smoothstep(0.085, 0.030, rune(cell, id)) * step(abs(cell.y), 0.5);
	vec2 i1 = turn(p, -t * 1.4), i2 = turn(p, t * 0.9);
	if (style == 0) { w += line(star(i1, 6, 2, 0.76), 0.009) + line(star(i2, 6, 2, 0.43), 0.007) + line(r - 0.43, 0.006) + line(r - 0.14, 0.007); }
	else if (style == 1) { w += line(star(i1, 8, 3, 0.76), 0.007) + line(r - 0.36, 0.009); float ray = pow(abs(cos(atan(i2.y, i2.x) * 4.0)), 22.0); w += ray * smoothstep(0.36, 0.40, r) * smoothstep(0.74, 0.50, r) * 0.7; w += line(min(seg(i2, vec2(-0.26, 0.0), vec2(0.26, 0.0)), seg(i2, vec2(0.0, -0.26), vec2(0.0, 0.26))), 0.016); }
	else if (style == 2) { float k = 6.28318 / 6.0; float an = mod(atan(i1.y, i1.x) + k * 0.5, k) - k * 0.5; vec2 f = vec2(cos(an), abs(sin(an))) * r; float d = seg(f, vec2(0.06, 0.0), vec2(0.74, 0.0)); d = min(d, seg(f, vec2(0.34, 0.0), vec2(0.48, 0.14))); d = min(d, seg(f, vec2(0.50, 0.0), vec2(0.62, 0.12))); d = min(d, seg(f, vec2(0.20, 0.0), vec2(0.27, 0.08))); w += line(d, 0.011) + line(star(i2, 6, 1, 0.30), 0.006); }
	else if (style == 3) { float tongue = 0.50 + 0.14 * abs(sin(atan(i1.y, i1.x) * 6.0)) + 0.05 * noise(vec2(a * 4.0, TIME * 3.0)); w += line(r - tongue, 0.014) + line(star(i2, 3, 1, 0.50), 0.010) + line(star(-i2, 3, 1, 0.50), 0.010) + line(r - 0.24, 0.008); }
	else if (style == 4) { float pet = 0.56 * abs(cos(atan(i1.y, i1.x) * 2.5)) + 0.14; w += line(r - pet, 0.012) + line(r - 0.5 * (0.5 * abs(sin(atan(i2.y, i2.x) * 2.5)) + 0.25), 0.009) + line(r - 0.70, 0.007); }
	else if (style == 5) { w += line(star(i1, 7, 3, 0.76), 0.008) + line(star(i2, 3, 1, 0.34), 0.010) + line(r - 0.36, 0.007) + line(length(vec2(i2.x, i2.y * 2.4)) - 0.16, 0.014); }
	else { float crack = abs(noise(vec2(a * 3.0, r * 5.0)) - 0.5); w += smoothstep(0.045, 0.0, crack) * smoothstep(0.76, 0.5, r) * 1.2 + line(star(i1, 4, 1, 0.76), 0.010) + line(star(turn(i1, 0.785), 4, 1, 0.76), 0.010); }
	w = min(w, 1.7) * draw; float pulse = 0.85 + 0.15 * sin(TIME * 4.0 - r * 9.0); float inside = smoothstep(1.0, 0.94, r);
	float wave = smoothstep(0.10, 0.0, abs(fract(TIME * 0.55) - r)) * 0.22 * inside * (1.0 - r);
	vec3 light = mix(tint, vec3(1.0), clamp(w * 0.45 - 0.15, 0.0, 0.7)) * w * pulse + tint * (wave + 0.10 * inside * draw);
	float dark = inside * 0.34 * draw; vec3 ground = vec3(0.0); float cover = 0.0;
	if (residue > 0.0) {
		float n = fbm(p * 5.0); float rim = smoothstep(1.0, 0.62, r + (n - 0.5) * 0.5) * residue;
		if (style == 2) { float vein = smoothstep(0.05, 0.0, abs(noise(p * 9.0) - 0.5)); ground = mix(vec3(0.55, 0.78, 0.92), vec3(0.95, 1.0, 1.0), n + vein * 0.5); cover = rim * (0.62 + 0.3 * vein); }
		else if (style == 3) { float hot = smoothstep(0.10, 0.0, abs(fbm(p * 6.0 + 4.0) - 0.48)) * (0.6 + 0.4 * sin(TIME * 3.0 + n * 20.0)); ground = mix(vec3(0.035, 0.022, 0.018), vec3(1.9, 0.62, 0.10), hot); cover = rim * 0.88; }
		else if (style == 1) { float hot = smoothstep(0.07, 0.0, abs(fbm(p * 7.0) - 0.5)); ground = mix(vec3(0.24, 0.15, 0.05), vec3(1.9, 1.35, 0.45), hot); cover = rim * 0.66; }
		else if (style == 4) { ground = mix(vec3(0.05, 0.16, 0.04), vec3(0.34, 0.62, 0.16), n); cover = rim * 0.5; }
		else { float hot = smoothstep(0.06, 0.0, abs(fbm(p * 6.0 + TIME * 0.05) - 0.5)); ground = mix(tint * 0.05, tint * 1.5, hot); cover = rim * 0.8; }
	}
	float s = strength; ALBEDO = ground * cover * s + light * s; ALPHA = clamp(max(cover, dark) * s + min(w, 1.0) * 0.5 * s, 0.0, 0.97);
}
