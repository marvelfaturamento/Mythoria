shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
// Parede de agua arremessada por um impacto.
uniform float strength = 1.0;
float hash(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
float noise(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.0-2.0*f);return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1,1)),f.x),f.y);}
float fbm(vec2 p){return noise(p)*0.55+noise(p*2.1+7.3)*0.30+noise(p*4.3+3.1)*0.15;}
void fragment() { float y = 1.0 - UV.y; float n = fbm(vec2(UV.x * 22.0, y * 3.0 - TIME * 3.2)); float m = noise(vec2(UV.x * 46.0, y * 8.0 - TIME * 5.0)); float cut = smoothstep(y - 0.10, y + 0.12, 0.30 + n * 0.80); float foam = smoothstep(0.42, 0.72, m * 0.5 + n * 0.3 + y * 0.35); ALBEDO = mix(vec3(0.20, 0.50, 0.58), vec3(0.95, 0.99, 1.0), foam); ROUGHNESS = 0.25; EMISSION = ALBEDO * 0.16; ALPHA = cut * (0.50 + 0.45 * foam) * strength; }
