shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;
// Veste o volume com a pintura: frente, costas e lados que continuam a borda.
uniform sampler2D frente : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D costas : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D baixo : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D mapa_costas : filter_linear_mipmap_anisotropic;
uniform sampler2D mapa : filter_linear_mipmap_anisotropic;
uniform sampler2D recorte : filter_linear_mipmap;
uniform vec3 glow : source_color = vec3(1.0);
uniform float glow_power = 1.5;
uniform float glow_pulse = 1.0;
uniform float shine = 0.08;
uniform float metal = 0.0;
varying vec4 info; varying vec3 flat_normal; varying vec2 wrap;
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y); }
void vertex() { info = CUSTOM0; flat_normal = NORMAL; TANGENT = vec3(1.0, 0.0, 0.0); BINORMAL = vec3(0.0, 1.0, 0.0); }
void fragment() {
	float layer = info.a; vec3 cut = texture(recorte, UV).rgb; float alpha = layer < 0.5 ? cut.r : (layer < 1.5 ? cut.g : cut.b); if (alpha < 0.28) discard;
	// r: 1 na frente, 0 nas costas. Nos lados a cor anda para dentro da pintura.
	float r = info.r; vec3 n = normalize(flat_normal); float turn = smoothstep(0.25, 0.80, abs(n.x)); float way = sign(n.x) * turn * (info.g + 0.010);
	vec2 uv = UV - vec2(way * (1.0 - r) + sign(n.x) * turn * 0.006, 0.0); vec2 rear = UV - vec2(way * r, 0.0); float isfront = smoothstep(mix(0.42, 0.22, turn), mix(0.58, 0.78, turn), r);
	vec3 a = layer < 0.5 ? texture(baixo, uv).rgb : texture(frente, uv).rgb; bool mirror = info.b > 0.5; vec3 b = mirror ? texture(frente, rear).rgb : texture(costas, rear).rgb; vec3 c = mix(b, a, isfront); c = max(mix(vec3(dot(c, vec3(0.30, 0.59, 0.11))), c, 1.22), vec3(0.0));
	vec4 m = mirror ? texture(mapa, uv) : mix(texture(mapa_costas, rear), texture(mapa, uv), isfront); float face = smoothstep(0.15, 0.6, abs(n.z)); vec2 bump = (m.rg * 2.0 - 1.0) * face * (isfront > 0.5 ? 1.0 : 0.8);
	float grain = noise(uv * 900.0) * 0.6 + noise(uv * 2100.0) * 0.4; ALBEDO = c * (0.93 + 0.14 * grain);
	vec3 bent = normalize(NORMAL + (VIEW_MATRIX * MODEL_MATRIX * vec4(bump.x, bump.y, 0.0, 0.0)).xyz * 0.9 / max(length(MODEL_MATRIX[0].xyz), 0.01)); NORMAL = bent;
	float bright = dot(c, vec3(0.3, 0.6, 0.1)); ROUGHNESS = clamp(0.95 - shine * smoothstep(0.15, 0.8, bright), 0.2, 1.0); METALLIC = metal * smoothstep(0.1, 0.5, bright); SPECULAR = 0.22;
	EMISSION = c * sqrt(c) * 1.3 * m.b * glow * glow_power * (0.82 + 0.18 * sin(TIME * 2.2) * glow_pulse)  + c * 0.05;
}
