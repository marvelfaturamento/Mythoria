shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, specular_schlick_ggx;
varying vec2 water_pos;
void vertex() {
	water_pos = VERTEX.xz;
}
void fragment() {
	float depth = COLOR.r;
	vec2 p = water_pos;
	float a = sin(p.x*3.1+p.y*1.9-TIME*1.5);
	float b = sin(p.x*1.3-p.y*4.0+TIME*1.1);
	float c = sin(p.x*6.4+p.y*5.1-TIME*2.2);
	float ripple = (a+b+c*0.35)/2.35;
	float fresnel = pow(1.0-clamp(abs(dot(NORMAL,VIEW)),0.0,1.0),3.2);
	vec3 shallow = vec3(0.20,0.55,0.51);
	vec3 deep = vec3(0.025,0.28,0.31);
	ALBEDO = mix(mix(shallow,deep,depth),vec3(0.65,0.81,0.82),fresnel*0.4)+ripple*0.025;
	ALPHA = clamp(0.24+depth*0.31+fresnel*0.31,0.23,0.82);
	ROUGHNESS = 0.19;
	SPECULAR = 0.65;
	NORMAL_MAP = vec3(0.5+a*0.09+b*0.04,0.5+b*0.09+c*0.03,1.0);
	NORMAL_MAP_DEPTH = 1.0;
}
