shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
uniform float age = 0.0;
uniform float strength = 1.0;
void fragment(){
	float d=length(UV-0.5)*2.0;
	float a=atan(UV.y-0.5,UV.x-0.5);
	float wobble=0.025*sin(a*7.0+age*4.0)+0.018*sin(a*13.0);
	float r=mix(0.12,0.92,1.0-pow(1.0-age,2.2))+wobble;
	float foam=1.0-smoothstep(0.0,0.075,abs(d-r));
	float second=(1.0-smoothstep(0.0,0.05,abs(d-r*0.62)))*0.55;
	float broken=0.65+0.35*sin(a*19.0+d*21.0);
	ALBEDO=vec3(0.86,0.96,1.0);
	ALPHA=clamp((foam*broken+second)*pow(1.0-age,1.2)*0.85*strength,0.0,1.0);
}
