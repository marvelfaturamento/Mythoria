shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_back, shadows_disabled, fog_disabled;
uniform vec4 tint : source_color = vec4(1.0,0.15,0.08,1.0);
uniform float strength = 0.0;
void fragment(){
	float rim=pow(1.0-clamp(dot(NORMAL,VIEW),0.0,1.0),1.7);
	ALBEDO=tint.rgb*(rim*1.1+0.16)*strength;
}
