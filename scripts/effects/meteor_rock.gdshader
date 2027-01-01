shader_type spatial;
render_mode cull_back;
varying vec3 at;
float hash(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
float noise(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.0-2.0*f);return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1,1)),f.x),f.y);}
float fbm(vec2 p){return noise(p)*0.55+noise(p*2.1+7.3)*0.30+noise(p*4.3+3.1)*0.15;}
void vertex() { at = VERTEX; float n = fbm(VERTEX.xy * 2.6 + VERTEX.z * 1.7); VERTEX += NORMAL * (n - 0.5) * 0.62; }
void fragment() { float n = fbm(at.xy * 4.0 + at.z * 3.1); float hot = smoothstep(0.10, 0.0, abs(n - 0.48)) + smoothstep(0.3, -0.8, at.y) * 0.9; ALBEDO = vec3(0.07, 0.045, 0.04); ROUGHNESS = 0.9; EMISSION = mix(vec3(1.9, 0.42, 0.05), vec3(2.6, 1.7, 0.7), clamp(hot - 0.6, 0.0, 1.0)) * hot; }
