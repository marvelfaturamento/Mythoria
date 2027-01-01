shader_type spatial;
render_mode blend_mix, cull_disabled, depth_draw_never;
// Olho em alta definicao: UV percorre a abertura das palpebras, UV2 a iris.
uniform vec3 iris : source_color = vec3(0.2, 0.5, 0.9);
uniform vec3 white : source_color = vec3(0.86, 0.83, 0.80);
uniform float glow = 0.0;
uniform float slit = 0.0;

float hash(float n) { return fract(sin(n * 91.7) * 43758.5); }
float fiber(float a) { float i = floor(a); float f = smoothstep(0.0, 1.0, fract(a)); return mix(hash(i), hash(i + 1.0), f); }
void fragment() {
	vec2 lid = UV; vec2 p = UV2;
	float open = abs(lid.y) - pow(max(0.0, 1.0 - lid.x * lid.x), 0.62);
	float edge = 1.0 - smoothstep(-0.16, 0.02, open);
	float r = length(p); float a = (atan(p.y, p.x) / 6.28318 + 0.5);
	float n = fiber(a * 46.0) * 0.6 + fiber(a * 97.0 + 3.0) * 0.4;
	vec3 c = white * (1.0 - 0.30 * smoothstep(0.55, 1.0, abs(lid.x)));
	c = mix(c, vec3(0.62, 0.30, 0.26), 0.35 * smoothstep(0.72, 1.0, abs(lid.x)));
	vec3 color = iris * mix(0.55, 1.45, n) * mix(1.25, 0.62, smoothstep(0.35, 0.95, r));
	color += iris * 0.55 * smoothstep(0.58, 0.40, r) * n;
	color *= 1.0 - 0.80 * smoothstep(0.80, 0.99, r);
	c = mix(color, c, smoothstep(0.96, 1.05, r));
	vec2 q = vec2(p.x * mix(1.0, 3.1, slit), p.y * mix(1.0, 0.52, slit));
	c = mix(vec3(0.008), c, smoothstep(0.34, 0.42, length(q)));
	float shade = smoothstep(0.95, 0.10, lid.y);
	c *= mix(0.34, 1.0, shade);
	float lash = smoothstep(-0.34, -0.02, open) * smoothstep(-0.5, 0.35, lid.y);
	c = mix(c, vec3(0.03, 0.02, 0.02), lash * 0.9);
	float spark = smoothstep(0.24, 0.13, length(p - vec2(-0.33, 0.36))) + 0.45 * smoothstep(0.13, 0.06, length(p - vec2(0.34, -0.30)));
	float inside = smoothstep(1.02, 0.90, r) * smoothstep(0.30, 0.48, length(q));
	ALBEDO = c;
	ROUGHNESS = 0.22;
	SPECULAR = 0.45;
	EMISSION = vec3(spark) * 0.75 * (1.0 - lash) + c * 0.16 + iris * glow * inside * (0.7 + 0.8 * n);
	ALPHA = edge;
}
