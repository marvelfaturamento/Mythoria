shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled, specular_schlick_ggx;
// Placa de gelo sobre o rio: cresce do centro, racha e derrete pela borda.
uniform float grow = 0.0;
uniform float radius = 4.0;
varying vec2 at;
float hash(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
float noise(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.0-2.0*f);return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1,1)),f.x),f.y);}
float fbm(vec2 p){return noise(p)*0.55+noise(p*2.1+7.3)*0.30+noise(p*4.3+3.1)*0.15;}
float cells(vec2 p) { vec2 i = floor(p), f = fract(p); float a = 9.0, b = 9.0; for (int x = -1; x <= 1; x++) for (int y = -1; y <= 1; y++) { vec2 g = vec2(float(x), float(y)); vec2 o = vec2(hash(i + g), hash(i + g + 31.7)); float d = length(g + o - f); if (d < a) { b = a; a = d; } else if (d < b) b = d; } return b - a; }
void vertex() { at = VERTEX.xz; }
void fragment() {
	vec2 w = (MODEL_MATRIX * vec4(at.x, 0.0, at.y, 1.0)).xz; float r = length(at) / radius + (fbm(w * 1.3) - 0.5) * 0.45; float edge = grow * 1.25 - r; if (edge < 0.0) discard;
	float big = cells(w * 0.55); float small = cells(w * 1.9 + 4.0); float crack = smoothstep(0.035, 0.0, big) + 0.5 * smoothstep(0.03, 0.0, small); float snow = smoothstep(0.52, 0.70, fbm(w * 1.1 + 9.0)); float rim = smoothstep(0.16, 0.0, edge);
	vec3 c = mix(vec3(0.16, 0.46, 0.60), vec3(0.52, 0.80, 0.90), fbm(w * 2.4)); c = mix(c, vec3(0.93, 0.98, 1.0), clamp(crack * 0.8 + snow * 0.75 + rim, 0.0, 1.0)); ALBEDO = c; ROUGHNESS = mix(0.07, 0.7, clamp(snow + rim, 0.0, 1.0)); SPECULAR = 0.8; EMISSION = vec3(0.25, 0.55, 0.75) * (0.10 + 0.25 * crack);
	float e = 0.08; float h = fbm(w * 3.0); vec2 s = vec2(fbm(w * 3.0 + vec2(e, 0.0)) - h, fbm(w * 3.0 + vec2(0.0, e)) - h) / e; NORMAL = normalize((VIEW_MATRIX * vec4(-s.x * 0.10, 1.0, -s.y * 0.10, 0.0)).xyz); ALPHA = mix(0.84, 1.0, clamp(crack + snow + rim, 0.0, 1.0));
}
