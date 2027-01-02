shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_disabled;
// Lona: costuras, listras opcionais, brasao de onda e luz atravessando o pano.
uniform vec4 base:source_color=vec4(0.90,0.84,0.70,1.0);
uniform vec4 stripe:source_color=vec4(0.75,0.25,0.18,1.0);
uniform float stripes=0.0;
uniform float crest=0.0;
uniform float wind=0.06;
float hash(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
float noise(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.0-2.0*f);return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1,1)),f.x),f.y);}
void vertex(){float free_edge=sin(UV.x*3.14159)*UV.y;VERTEX+=NORMAL*(sin(TIME*2.1+UV.x*6.0+UV.y*4.0)*0.6+sin(TIME*3.7+UV.y*9.0)*0.4)*wind*free_edge;}
void fragment(){
	vec2 p=UV;vec3 c=base.rgb;
	if(stripes>0.5)c=mix(c,stripe.rgb,step(0.5,fract(p.x*stripes)));
	c*=0.84+0.18*noise(p*vec2(9.0,7.0))+0.08*noise(p*42.0);
	float seam=1.0-smoothstep(0.0,0.012,abs(fract(p.x*6.0)-0.5)*0.166);c*=1.0-seam*0.16;
	if(crest>0.5){
		vec2 q=(p-vec2(0.5,0.48))*vec2(1.25,1.0);float r=length(q);
		float ring=1.0-smoothstep(0.006,0.014,abs(r-0.24));float wave=0.0;
		for(int i=0;i<3;i++){float y=q.y-0.03-float(i)*0.06;wave=max(wave,(1.0-smoothstep(0.008,0.017,abs(y+sin(q.x*26.0+float(i))*0.018)))*step(r,0.205));}
		float star=step(abs(q.x)*3.2+abs(q.y+0.09),0.085)+step(abs(q.y+0.09)*3.2+abs(q.x),0.085);
		c=mix(c,stripe.rgb*0.85,clamp(ring+wave+star,0.0,1.0)*0.9);}
	c*=mix(0.80,1.0,smoothstep(0.0,0.10,min(p.y,1.0-p.y)));
	ALBEDO=c;ROUGHNESS=0.95;BACKLIGHT=c*0.55;
}
