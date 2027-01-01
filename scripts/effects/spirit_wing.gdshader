shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// Pena espectral: desenho no shader, energia correndo da raiz para a ponta.
uniform vec4 tint:source_color=vec4(1.0,0.86,0.55,1.0);
uniform vec4 deep:source_color=vec4(0.45,0.62,1.0,1.0);
uniform float presence=1.0;
varying float seed;
float hash(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
float noise(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.0-2.0*f);return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1,1)),f.x),f.y);}
void vertex(){seed=COLOR.r;VERTEX.z+=sin(TIME*2.1+seed*9.0+UV.y*2.5)*0.022*UV.y;}
void fragment(){
	float x=(UV.x-0.5)*2.0;float t=UV.y;
	float w=pow(sin(3.14159*clamp(t*0.84+0.13,0.0,1.0)),0.62)*0.92;
	float edge=abs(x)/max(w,0.001);
	if(edge>1.0) discard;
	float barb=0.5+0.5*sin((t-abs(x)*0.16)*120.0);
	float tear=smoothstep(0.28,0.42,noise(vec2((t-abs(x)*0.18)*17.0,seed*50.0+sign(x)*4.0))+(1.0-edge)*0.45);
	float quill=exp(-pow(x*13.0,2.0));
	float flow=noise(vec2(x*2.5+seed*20.0,t*4.0-TIME*1.15));
	float rim=smoothstep(0.68,0.98,edge);
	float body=(0.16+0.16*barb+0.42*flow*flow+0.42*rim+0.55*quill)*tear;
	vec3 c=mix(tint.rgb,deep.rgb,smoothstep(0.15,1.0,t));
	ALBEDO=c*body*presence*mix(0.95,0.55,t)+vec3(1.0)*quill*0.16*presence;
}
