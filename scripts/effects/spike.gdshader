shader_type spatial;
render_mode cull_back, diffuse_burley;
// Cristais, pedras e espinhos que rompem o chao do centro para fora.
uniform vec3 tint : source_color = vec3(0.6, 0.85, 1.0);
uniform int style = 2;
uniform float rise = 0.0;
uniform float sink = 0.0;
varying float h; varying float tone;
float hash(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
float noise(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.0-2.0*f);return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1,1)),f.x),f.y);}
float fbm(vec2 p){return noise(p)*0.55+noise(p*2.1+7.3)*0.30+noise(p*4.3+3.1)*0.15;}
void vertex() {
	float wait = INSTANCE_CUSTOM.x; float k = clamp((rise - wait * 0.6) / 0.28, 0.0, 1.0); k = 1.0 - pow(1.0 - k, 3.0); k *= 1.0 + 0.12 * sin(k * 3.14159); tone = INSTANCE_CUSTOM.y; h = VERTEX.y; VERTEX.y = VERTEX.y * k - 0.15 * (1.0 - k) - sink * 1.2; VERTEX.xz *= 0.3 + 0.7 * k;
}
void fragment() {
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.4); float n = fbm(vec2(UV.x * 7.0 + tone * 9.0, h * 4.0));
	float facet = 0.5 + 0.5 * dot(normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz), vec3(0.62, 0.45, 0.64));
	if (style == 2) { ALBEDO = mix(vec3(0.20, 0.50, 0.76), vec3(0.94, 0.99, 1.0), clamp(h * 0.30 + rim * 0.5 + n * 0.35 + facet * 0.75 - 0.45, 0.0, 1.0)); ROUGHNESS = 0.07; SPECULAR = 0.9; EMISSION = tint * (0.06 + 0.5 * rim + 0.5 * smoothstep(0.045, 0.0, abs(n - 0.5))); }
	else if (style == 3) { float crack = smoothstep(0.07, 0.0, abs(n - 0.5)); ALBEDO = vec3(0.09, 0.055, 0.045); ROUGHNESS = 0.85; EMISSION = vec3(2.0, 0.55, 0.08) * (crack + smoothstep(0.35, 0.0, h)); }
	else if (style == 4) { ALBEDO = mix(vec3(0.16, 0.10, 0.05), vec3(0.28, 0.40, 0.12), smoothstep(0.4, 0.7, n)); ROUGHNESS = 0.8; EMISSION = tint * 0.35 * smoothstep(0.05, 0.0, abs(n - 0.5)); }
	else if (style == 6) { ALBEDO = mix(vec3(0.24, 0.21, 0.18), vec3(0.46, 0.41, 0.35), n); ROUGHNESS = 0.92; EMISSION = tint * 0.7 * smoothstep(0.28, 0.0, h); }
	else { ALBEDO = tint * 0.22; ROUGHNESS = 0.15; SPECULAR = 0.8; EMISSION = tint * (0.16 + 0.9 * rim + 0.5 * smoothstep(0.06, 0.0, abs(n - 0.5))); }
}
