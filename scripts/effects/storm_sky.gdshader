shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// Nuvem em redemoinho de onde a chuva cai.
uniform vec3 tint : source_color = vec3(0.6, 0.8, 1.0);
uniform float strength = 1.0;
uniform float hot = 0.0;
float hash(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
float noise(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.0-2.0*f);return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1,1)),f.x),f.y);}
float fbm(vec2 p){return noise(p)*0.55+noise(p*2.1+7.3)*0.30+noise(p*4.3+3.1)*0.15;}
void fragment() {
	vec2 p = UV * 2.0 - 1.0; float r = length(p); float a = atan(p.y, p.x) + 2.6 * (1.0 - r) + TIME * 0.5; vec2 q = vec2(cos(a), sin(a)) * r; float n = fbm(q * 3.2 + TIME * 0.12); float m = fbm(q * 6.5 - TIME * 0.2);
	float body = smoothstep(1.0, 0.35, r + (n - 0.5) * 0.7); float vein = smoothstep(0.07, 0.0, abs(m - 0.5)); vec3 c = mix(tint * 0.10 + 0.04, mix(tint * 0.75, vec3(0.92), 0.25), n * n * 1.5); c += mix(tint, vec3(1.0, 0.85, 0.5), hot) * (vein * 0.9 + smoothstep(0.5, 0.0, r) * 0.7);
	float al = body * (0.55 + 0.45 * n) * strength; ALBEDO = c * al; ALPHA = al * 0.9;
}
