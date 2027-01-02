shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled, specular_schlick_ggx, shadows_disabled;
// Mar: ondulacao larga, turquesa no raso, espuma na praia e trilha de sol.
varying vec2 at;
varying float far;
float hash(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
float noise(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.0-2.0*f);return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1,1)),f.x),f.y);}
float swell(vec2 p){return noise(p*0.32+vec2(TIME*0.20,TIME*0.09))*0.50+noise(p*0.95-vec2(TIME*0.24,-TIME*0.30))*0.30+noise(p*2.7+vec2(-TIME*0.5,TIME*0.45))*0.20;}
void vertex(){at=(MODEL_MATRIX*vec4(VERTEX,1.0)).xz;
	float open=COLOR.r;
	VERTEX.y+=(sin(at.x*0.16+TIME*0.9)*0.5+sin(at.y*0.21-TIME*0.7+at.x*0.05)*0.5)*mix(0.015,0.16,open);
	far=length((VIEW_MATRIX*MODEL_MATRIX*vec4(VERTEX,1.0)).xyz);}
void fragment(){
	float deep=COLOR.r;float near=COLOR.g;
	float calm=1.0-smoothstep(60.0,420.0,far);
	float e=0.20;float h=swell(at);
	vec2 slope=vec2(swell(at+vec2(e,0.0))-h,swell(at+vec2(0.0,e))-h)/e;
	vec3 n=normalize(vec3(-slope.x*0.62*mix(0.25,1.0,calm),1.0,-slope.y*0.62*mix(0.25,1.0,calm)));
	NORMAL=normalize((VIEW_MATRIX*vec4(n,0.0)).xyz);
	float fresnel=pow(1.0-clamp(dot(NORMAL,VIEW),0.0,1.0),4.5);
	vec3 c=mix(vec3(0.17,0.66,0.60),vec3(0.03,0.40,0.50),smoothstep(0.02,0.30,deep));
	c=mix(c,vec3(0.012,0.150,0.290),smoothstep(0.22,1.0,deep));
	c+=vec3(0.02,0.10,0.10)*smoothstep(0.50,0.82,h);
	c=mix(c,vec3(0.50,0.70,0.88),fresnel*0.62);
	float shore=1.0-smoothstep(0.0,0.24,near);
	float line=sin(near*34.0-TIME*1.1+noise(at*0.7)*4.5)*0.5+0.5;
	float foam=shore*smoothstep(0.52,0.84,line*0.66+noise(at*3.2+TIME*0.2)*0.52);
	foam=max(foam,(1.0-smoothstep(0.006,0.060,near))*smoothstep(0.28,0.60,noise(at*4.0-TIME*0.2)));
	foam=max(foam,smoothstep(0.80,0.90,h)*smoothstep(0.35,0.75,noise(at*2.1+TIME*0.15))*deep*calm*0.8);
	c=mix(c,vec3(0.93,0.98,0.98),clamp(foam,0.0,1.0)*0.9);
	float spark=step(0.986,noise(at*7.0+vec2(TIME*0.9,-TIME*0.7)))*smoothstep(0.52,0.75,h)*calm;
	ALBEDO=c;EMISSION=vec3(1.0,0.96,0.84)*spark*0.9;
	ROUGHNESS=mix(0.07,0.7,foam);SPECULAR=0.6;
	ALPHA=clamp(0.50+smoothstep(0.0,0.45,near)*0.30+deep*0.25+fresnel*0.3+foam*0.5,0.0,0.985)*smoothstep(0.0,0.02,near);
}
