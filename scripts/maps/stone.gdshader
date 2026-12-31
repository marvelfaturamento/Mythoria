shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;
// Pedra pintada: textura do cenario, borda clara gasta, musgo nas juntas.
uniform sampler2D rock : source_color, filter_linear_mipmap_anisotropic, repeat_enable, hint_default_white;
uniform float reach = 70.0;
varying float fade;
varying vec4 roll;
varying vec3 at;
float hash(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
float noise(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.0-2.0*f);return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1,1)),f.x),f.y);}
void vertex(){
	roll=INSTANCE_CUSTOM;at=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
	fade=1.0-smoothstep(reach*0.82,reach,distance(MODEL_MATRIX[3].xz,CAMERA_POSITION_WORLD.xz));
	VERTEX.y-=(1.0-fade)*0.14;
}
void fragment(){
	if(fade<0.02) discard;
	vec3 grain=texture(rock,at.xz*0.55+roll.xy*3.0).rgb;
	float g=dot(grain,vec3(0.333));
	vec3 warm=mix(vec3(0.43,0.41,0.39),vec3(0.60,0.53,0.43),roll.r);
	warm=mix(warm,vec3(0.40,0.44,0.50),step(0.72,roll.g));
	float big=noise(at.xz*3.0+roll.xy*9.0);
	vec3 c=warm*(0.58+g*0.72)*(0.84+big*0.30)*mix(0.42,1.0,smoothstep(0.40,0.95,COLOR.r));
	c=mix(c,c*1.35+0.03,smoothstep(0.985,1.0,COLOR.r)*0.35);
	float moss=smoothstep(0.50,0.80,noise(at.xz*1.7)+noise(at.xz*7.0)*0.35)*(1.0-smoothstep(0.75,1.0,COLOR.r)*0.72);
	c=mix(c,vec3(0.22,0.32,0.10)*(0.7+g*0.6),moss*0.55*smoothstep(0.35,0.0,abs(COLOR.r-0.72))+moss*0.12);
	ALBEDO=c;ROUGHNESS=mix(0.80,0.98,moss);SPECULAR=0.32;
	NORMAL=normalize(NORMAL+(VIEW_MATRIX*vec4((noise(at.xz*22.0)-0.5)*0.34,0.0,(noise(at.xz*22.0+7.0)-0.5)*0.34,0.0)).xyz);
}
