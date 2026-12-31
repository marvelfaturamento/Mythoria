shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap, specular_disabled, depth_draw_opaque;
// Vegetacao pequena: vento, afastamento do heroi e cor por instancia.
uniform vec3 low : source_color = vec3(0.10,0.20,0.05);
uniform vec3 high : source_color = vec3(0.46,0.62,0.18);
uniform vec3 center : source_color = vec3(0.95,0.72,0.18);
uniform float sway = 0.10;
uniform float reach = 46.0;
global uniform vec4 scenery_hero;
varying vec3 pigment;
varying float fade;
void vertex(){
	vec3 base=(MODEL_MATRIX*vec4(0.0,0.0,0.0,1.0)).xyz;
	vec3 w=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
	float h=COLOR.r;
	float gust=sin(TIME*1.5+base.x*0.22+base.z*0.17)*0.6+sin(TIME*3.7+base.x*0.9)*0.25;
	vec3 push=vec3(gust,0.0,gust*0.55)*sway*h*h;
	// O jogador abre caminho na grama.
	vec2 away=w.xz-scenery_hero.xz;
	float near=1.0-smoothstep(0.25,0.95,length(away));
	push.xz+=normalize(away+vec2(0.001))*near*0.28*h;
	push.y-=near*0.16*h;
	float d=distance(base.xz,CAMERA_POSITION_WORLD.xz);
	fade=1.0-smoothstep(reach*0.70,reach,d);
	vec3 local=(inverse(MODEL_MATRIX)*vec4(push,0.0)).xyz;
	VERTEX=VERTEX*vec3(1.0,mix(0.0,1.0,fade),1.0)+local;
	float tone=INSTANCE_CUSTOM.r*0.6+COLOR.g*0.4;
	pigment=mix(low,high,clamp(h*0.95+tone*0.22-0.08,0.0,1.0));
	pigment=mix(pigment,pigment*vec3(1.22,1.02,0.62),smoothstep(0.62,1.0,INSTANCE_CUSTOM.r));
	if(COLOR.b>0.75) pigment=INSTANCE_CUSTOM.gba*mix(0.62,1.12,h);
	else if(COLOR.b>0.25) pigment=center;
}
void fragment(){
	if(fade<0.02) discard;
	ALBEDO=pigment;
	ROUGHNESS=0.95;
	BACKLIGHT=pigment*0.75;
	if(!FRONT_FACING) NORMAL=-NORMAL;
}
