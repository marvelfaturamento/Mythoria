shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_back, shadows_disabled, fog_disabled;
// Energia que sobe pela arma. Usa a posicao no proprio modelo, sem textura.
uniform vec4 tint : source_color = vec4(1.0);
uniform float power = 0.5;
uniform float surge = 0.0;
varying vec3 at;
float hash(vec3 p){ p=fract(p*0.3183099+0.1); p*=17.0; return fract(p.x*p.y*p.z*(p.x+p.y+p.z)); }
float noise(vec3 x){ vec3 i=floor(x); vec3 f=fract(x); f=f*f*(3.0-2.0*f);
	return mix(mix(mix(hash(i),hash(i+vec3(1,0,0)),f.x),mix(hash(i+vec3(0,1,0)),hash(i+vec3(1,1,0)),f.x),f.y),
		mix(mix(hash(i+vec3(0,0,1)),hash(i+vec3(1,0,1)),f.x),mix(hash(i+vec3(0,1,1)),hash(i+vec3(1,1,1)),f.x),f.y),f.z); }
void vertex(){ at=VERTEX; VERTEX+=NORMAL*0.004; }
void fragment(){
	float flow=noise(at*vec3(14.0,6.0,14.0)-vec3(0.0,TIME*2.6,0.0))*0.65+noise(at*28.0-vec3(0.0,TIME*4.4,0.0))*0.35;
	float veins=smoothstep(0.52,0.78,flow);
	float rim=pow(1.0-clamp(dot(NORMAL,VIEW),0.0,1.0),2.6);
	// O punho fica limpo: a energia nasce logo acima da mao.
	float blade=smoothstep(0.10,0.24,abs(at.y));
	ALBEDO=tint.rgb*(veins*0.80+rim*0.30)*(power+surge*0.55)*blade;
}
