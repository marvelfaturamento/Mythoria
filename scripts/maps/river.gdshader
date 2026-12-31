shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, specular_schlick_ggx, shadows_disabled;
// Agua do rio: ondas em camadas, espuma na margem, caustica no raso e brilho.
varying vec2 at;
float hash(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
float noise(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.0-2.0*f);return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1,1)),f.x),f.y);}
float cell(vec2 p){vec2 i=floor(p),f=fract(p);float a=9.0,b=9.0;
	for(int x=-1;x<=1;x++)for(int y=-1;y<=1;y++){vec2 g=vec2(float(x),float(y));vec2 o=vec2(hash(i+g),hash(i+g+31.7));o=0.5+0.42*sin(TIME*0.9+6.28*o);float d=length(g+o-f);if(d<a){b=a;a=d;}else if(d<b)b=d;}
	return b-a;}
float swell(vec2 p){return noise(p*0.9+vec2(TIME*0.42,TIME*0.20))*0.55+noise(p*2.3-vec2(TIME*0.30,-TIME*0.55))*0.30+noise(p*5.6+vec2(-TIME*0.7,TIME*0.6))*0.15;}
void vertex(){at=VERTEX.xz;VERTEX.y+=(sin(VERTEX.x*0.8+TIME*1.2)+sin(VERTEX.z*1.1-TIME*0.9))*0.018;}
void fragment(){
	float depth=COLOR.r;
	float e=0.12;float h=swell(at);
	vec2 slope=vec2(swell(at+vec2(e,0.0))-h,swell(at+vec2(0.0,e))-h)/e;
	vec3 n=normalize(vec3(-slope.x*0.55,1.0,-slope.y*0.55));
	NORMAL=normalize((VIEW_MATRIX*vec4(n,0.0)).xyz);
	float fresnel=pow(1.0-clamp(dot(NORMAL,VIEW),0.0,1.0),4.0);
	vec3 shallow=vec3(0.13,0.50,0.46);vec3 deep=vec3(0.010,0.115,0.19);
	vec3 c=mix(shallow,deep,smoothstep(0.03,0.52,depth));
	c+=vec3(0.03,0.10,0.09)*smoothstep(0.52,0.80,h);
	float web=1.0-smoothstep(0.0,0.13,cell(at*0.85+slope*0.12));
	c+=vec3(0.32,0.46,0.36)*web*(1.0-smoothstep(0.02,0.30,depth))*0.40;
	c=mix(c,vec3(0.52,0.72,0.86),fresnel*0.70);
	// Espuma em faixas que chegam a margem.
	float shore=1.0-smoothstep(0.0,0.115,depth);
	float line=sin(depth*92.0-TIME*1.6+noise(at*1.4)*5.0)*0.5+0.5;
	float foam=shore*smoothstep(0.50,0.82,line*0.62+noise(at*6.0+TIME*0.25)*0.55);
	foam=max(foam,(1.0-smoothstep(0.004,0.040,depth))*smoothstep(0.30,0.62,noise(at*7.5-TIME*0.2)));
	c=mix(c,vec3(0.90,0.97,0.96),clamp(foam,0.0,1.0)*0.88);
	float spark=step(0.988,noise(at*17.0+vec2(TIME*1.1,-TIME*0.8)))*smoothstep(0.55,0.75,h);
	ALBEDO=c;EMISSION=vec3(1.0,0.96,0.82)*spark*0.9;
	ROUGHNESS=mix(0.06,0.65,foam);SPECULAR=0.60;METALLIC=0.0;
	ALPHA=clamp(0.42+smoothstep(0.0,0.35,depth)*0.44+fresnel*0.30+foam*0.5,0.0,0.96)*smoothstep(0.0,0.010,depth);
}
