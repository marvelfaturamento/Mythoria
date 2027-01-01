shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// Faixa em pe ao redor do corpo: fogo, fumaca, luz ou onda que se abre.
uniform vec3 tint : source_color = vec3(1.0, 0.5, 0.2);
uniform float strength = 1.0;
uniform float speed = 1.5;
uniform int look = 0;
float hash(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
float noise(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.0-2.0*f);return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1,1)),f.x),f.y);}
float fbm(vec2 p){return noise(p)*0.55+noise(p*2.1+7.3)*0.30+noise(p*4.3+3.1)*0.15;}
void fragment() {
	float y = 1.0 - UV.y; float t = TIME * speed; float a;
	vec3 c;
	if (look == 1) { a = pow(1.0 - y, 1.6) * (0.35 + 0.65 * smoothstep(0.35, 0.75, noise(vec2(UV.x * 40.0, 3.0)))) * 0.75; c = mix(tint, vec3(1.0), 0.35); }
	else if (look == 2) { float n = fbm(vec2(UV.x * 26.0, y * 2.0 - t * 0.4)); a = smoothstep(0.0, 0.08, y) * smoothstep(1.0, 0.1, y + n * 0.6); c = mix(tint, vec3(1.0), 0.4 * (1.0 - y)); }
	else { float n = fbm(vec2(UV.x * 16.0 + y * 1.5, y * 2.4 - t)); float m = noise(vec2(UV.x * 34.0 + y * 3.0, y * 5.0 - t * 1.7)); float f = n * 0.65 + m * 0.35; a = smoothstep(0.0, 0.06, y) * smoothstep(0.30 + y * 0.55, 0.52 + y * 0.55, f + 0.16); c = mix(tint * tint, mix(tint, vec3(1.0, 0.92, 0.6), 0.55) * 1.25, smoothstep(0.45, 0.9, f) * (1.0 - y)); }
	a *= strength * smoothstep(0.02, 0.45, abs(dot(NORMAL, VIEW))); ALBEDO = c * a; ALPHA = a * (look == 0 ? 0.82 : 0.45);
}
