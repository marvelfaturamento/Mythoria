shader_type spatial;
render_mode fog_disabled, cull_disabled, shadows_disabled, blend_mix, depth_draw_opaque;
// Uma unica malha repetida desenha a chuva inteira; a placa de video move tudo.
uniform vec3 tint : source_color = vec3(0.6, 0.8, 1.0);
uniform int style = 2;
uniform float radius = 4.5;
uniform float height = 11.0;
uniform float rate = 0.8;
uniform vec2 slope = vec2(0.0);
uniform vec2 wind = vec2(0.22, 0.10);
uniform float amount = 1.0;
varying float tone; varying float along; varying float stuck;
float hash(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
float noise(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.0-2.0*f);return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1,1)),f.x),f.y);}
float fbm(vec2 p){return noise(p)*0.55+noise(p*2.1+7.3)*0.30+noise(p*4.3+3.1)*0.15;}
vec2 place(float seed, float cycle) { float a = 6.28318 * hash(vec2(seed * 91.7, cycle + 0.37)); return vec2(cos(a), sin(a)) * sqrt(hash(vec2(seed * 53.1, cycle + 5.11))); }
void vertex() {
	float seed = INSTANCE_CUSTOM.x; float size = INSTANCE_CUSTOM.y; float c = TIME * rate * (0.8 + 0.4 * INSTANCE_CUSTOM.z) + seed * 7.0; float p = fract(c); vec2 at = place(seed, floor(c)) * radius * 0.92;
	float fall = clamp(p / 0.62, 0.0, 1.0); float y = height * (1.0 - fall); vec3 dir = normalize(vec3(wind.x, 1.0, wind.y)); vec3 base = vec3(at.x, dot(at, slope), at.y);
	float keep = style == 2 || style == 0 ? smoothstep(1.0, 0.86, p) : step(p, 0.62); float born = smoothstep(0.0, 0.05, p); float s = size * keep * born * step(seed, amount);
	stuck = step(0.62, p); along = VERTEX.y; tone = hash(vec2(seed, 3.3)); vec3 v = VERTEX * s;
	if (style == 4) { float w = TIME * 6.0 + seed * 40.0; v.xy = vec2(v.x * cos(w) - v.y * sin(w), v.x * sin(w) + v.y * cos(w)); base.xz += vec2(sin(TIME * 2.0 + seed * 30.0), cos(TIME * 1.7 + seed * 20.0)) * 0.8 * (1.0 - fall); }
	vec3 side = normalize(cross(dir, vec3(0.0, 0.0, 1.0))); vec3 front = cross(side, dir); mat3 lean = mat3(side, dir, front);
	VERTEX = base + lean * v + dir * y; NORMAL = normalize(lean * NORMAL);
}
void fragment() {
	float rim = pow(1.0 - clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0), 2.0);
	if (style == 2) { ALBEDO = mix(vec3(0.30, 0.62, 0.86), vec3(0.93, 0.99, 1.0), clamp(0.25 + rim + 0.3 * tone, 0.0, 1.0)); ROUGHNESS = 0.08; SPECULAR = 0.9; EMISSION = tint * (0.16 + 0.45 * rim); ALPHA = 0.90; }
	else if (style == 4) { ALBEDO = mix(vec3(0.10, 0.26, 0.05), vec3(0.62, 0.74, 0.16), tone); ROUGHNESS = 0.6; EMISSION = tint * 0.18; }
	else if (style == 3) { float h = clamp(along * 0.5, 0.0, 1.0); float n = noise(vec2(UV.x * 9.0, along * 5.0 - TIME * 9.0)); ALBEDO = vec3(0.0); EMISSION = mix(vec3(1.55, 0.95, 0.28), vec3(1.05, 0.20, 0.01), smoothstep(0.0, 0.45, h + n * 0.2)); ALPHA = smoothstep(1.0, 0.25, h + n * 0.45) * 0.95; }
	else { float h = clamp(along * 0.5, 0.0, 1.0); ALBEDO = tint * 0.2; EMISSION = mix(mix(tint, vec3(1.0), 0.75) * 1.7, tint * 1.3, smoothstep(0.0, 0.5, h)) * (0.7 + rim); ALPHA = smoothstep(1.0, 0.2, h) * 0.95; }
}
