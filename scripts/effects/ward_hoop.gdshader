shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
uniform vec3 tint : source_color = vec3(0.6, 0.8, 1.0);
uniform float strength = 1.0;
float hash(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
float noise(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.0-2.0*f);return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1,1)),f.x),f.y);}
float fbm(vec2 p){return noise(p)*0.55+noise(p*2.1+7.3)*0.30+noise(p*4.3+3.1)*0.15;}
void fragment() {
	vec2 p = UV * 2.0 - 1.0; float r = length(p); float a = atan(p.y, p.x) / 6.28318; float w = smoothstep(0.022, 0.006, abs(r - 0.95)) + smoothstep(0.014, 0.004, abs(r - 0.84)); float id = floor(a * 30.0 + TIME * 1.2); float f = fract(a * 30.0 + TIME * 1.2);
	w += step(0.35, hash(vec2(id, 2.0))) * smoothstep(0.5, 0.42, abs(f - 0.5) * (1.1 + hash(vec2(id, 5.0)))) * step(0.865, r) * step(r, 0.925) * step(0.3, fract(r * 34.0 + hash(vec2(id, 8.0)))) * 0.9;
	float comet = pow(fract(a - TIME * 0.45), 6.0) * smoothstep(0.05, 0.0, abs(r - 0.95)) * 1.4; w = (w + comet) * strength; ALBEDO = mix(tint, vec3(1.0), 0.35) * w; ALPHA = clamp(w, 0.0, 1.0) * 0.45;
}
