shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
// Superficie do robe: interpola a grade de controle, soma pregas e pinta.
uniform vec3 ctrl[200];
uniform sampler2D art : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D relief : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D orm : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 tint : source_color = vec3(1.0);
uniform float fold = 0.010;
uniform float glow = 0.0;
const int COLS = 20;
const int ROWS = 10;
vec3 node(int c, int r) { return ctrl[clamp(r, 0, ROWS - 1) * COLS + (c + COLS * 2) % COLS]; }
vec4 cubic(float x) { float y = x * x, z = y * x; return vec4(-z + 2.0 * y - x, 3.0 * z - 5.0 * y + 2.0, -3.0 * z + 4.0 * y + x, z - y) * 0.5; }
vec3 curve(vec2 uv) {
	float cf = (uv.x - 0.5) * float(COLS), rf = clamp(uv.y, 0.0, 1.0) * float(ROWS - 1);
	int c = int(floor(cf)), r = min(int(rf), ROWS - 2); vec4 w = cubic(cf - floor(cf)); vec4 h = cubic(rf - float(r));
	vec3 a = node(c - 1, r) * w.x + node(c, r) * w.y + node(c + 1, r) * w.z + node(c + 2, r) * w.w;
	vec3 b = node(c - 1, r + 1) * w.x + node(c, r + 1) * w.y + node(c + 1, r + 1) * w.z + node(c + 2, r + 1) * w.w;
	vec3 o = r > 0 ? node(c - 1, r - 1) * w.x + node(c, r - 1) * w.y + node(c + 1, r - 1) * w.z + node(c + 2, r - 1) * w.w : a * 2.0 - b;
	vec3 e = r < ROWS - 2 ? node(c - 1, r + 2) * w.x + node(c, r + 2) * w.y + node(c + 1, r + 2) * w.z + node(c + 2, r + 2) * w.w : b * 2.0 - a;
	return o * h.x + a * h.y + b * h.z + e * h.w;
}
vec3 place(vec2 uv) {
	vec3 p = curve(uv); vec3 side = curve(uv + vec2(0.01, 0.0)) - curve(uv - vec2(0.01, 0.0));
	vec3 out_dir = normalize(vec3(-side.z, 0.0, side.x) + 1e-5);
	// Pregas so para fora; o painel da frente fica quase liso.
	float panel = smoothstep(0.10, 0.17, abs(uv.x - 0.5));
	float wave = 0.5 + 0.5 * cos(uv.x * 6.28318 * 15.0);
	return p + out_dir * fold * (pow(wave, 1.4) * panel * smoothstep(0.02, 0.7, uv.y) * 2.2 + (1.0 - panel) * 0.5);
}
varying float valley;
void vertex() {
	valley = mix(1.0, 0.55 + 0.45 * pow(0.5 + 0.5 * cos(UV.x * 6.28318 * 15.0), 0.8), smoothstep(0.10, 0.17, abs(UV.x - 0.5)) * smoothstep(0.02, 0.5, UV.y));
	vec3 p = place(UV); vec3 tx = place(UV + vec2(0.006, 0.0)) - place(UV - vec2(0.006, 0.0)); vec3 ty = place(UV + vec2(0.0, 0.012)) - place(UV - vec2(0.0, 0.012));
	VERTEX = p; vec3 n = normalize(cross(ty, tx)); vec3 c = curve(vec2(UV.x + 0.5, UV.y)); vec3 away = p - c; if (dot(n, away) < 0.0) n = -n;
	NORMAL = n; TANGENT = normalize(tx); BINORMAL = normalize(cross(NORMAL, TANGENT));
}
void fragment() {
	vec4 a = texture(art, UV); vec3 o = texture(orm, UV).rgb;
	ALBEDO = a.rgb * tint * valley * mix(0.72, 1.0, smoothstep(0.0, 0.25, UV.y)) * (FRONT_FACING ? 1.0 : 0.42); ROUGHNESS = o.g; METALLIC = o.b * 0.45; SPECULAR = 0.35;
	NORMAL_MAP = texture(relief, UV).rgb; NORMAL_MAP_DEPTH = 0.9; EMISSION = a.rgb * o.r * glow;
}
