shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
// Vapor: cartoes que sobem, crescem e se desmancham.
uniform float radius = 4.0;
uniform float strength = 1.0;
uniform float high = 5.0;
uniform vec3 tint : source_color = vec3(0.93, 0.95, 0.97);
varying float life; varying float seed;
float hash(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
float noise(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.0-2.0*f);return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1,1)),f.x),f.y);}
float fbm(vec2 p){return noise(p)*0.55+noise(p*2.1+7.3)*0.30+noise(p*4.3+3.1)*0.15;}
void vertex() {
	seed = INSTANCE_CUSTOM.x; float c = TIME * (0.26 + 0.14 * INSTANCE_CUSTOM.y) + seed * 9.0; life = fract(c); float a = 6.28318 * hash(vec2(seed, floor(c))); float d = sqrt(hash(vec2(seed + 3.0, floor(c)))) * radius; float s = (0.9 + 2.2 * life) * (0.7 + INSTANCE_CUSTOM.y * 0.6);
	vec3 base = vec3(cos(a) * d + sin(life * 3.0 + seed * 20.0) * 0.5, 0.2 + high * life, sin(a) * d); MODELVIEW_MATRIX = VIEW_MATRIX * MODEL_MATRIX; VERTEX = base + (inverse(MODEL_MATRIX) * vec4(INV_VIEW_MATRIX[0].xyz * VERTEX.x * s + INV_VIEW_MATRIX[1].xyz * VERTEX.y * s, 0.0)).xyz;
}
void fragment() { vec2 q = UV * 2.0 - 1.0; float n = fbm(q * 1.8 + vec2(seed * 30.0, -TIME * 0.5)); float a = smoothstep(1.0, 0.15, length(q) + (n - 0.5) * 0.9); ALBEDO = tint * (0.82 + 0.22 * n); ALPHA = a * smoothstep(0.0, 0.15, life) * (1.0 - life) * 0.62 * strength; }
