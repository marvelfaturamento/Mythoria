shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled;
uniform vec4 tint : source_color = vec4(0.5, 0.8, 1.0, 1.0);
uniform float strength : hint_range(0.0, 1.0) = 1.0;
uniform float spin = 0.36;
float ring(float r, float radius, float width) {
	return 1.0-smoothstep(width*0.35,width,abs(r-radius));
}
void fragment() {
	vec2 p = (UV-0.5)*2.0;
	float r = length(p);
	float theta = atan(p.y,p.x)+TIME*spin;
	float arc = ring(r,0.87,0.025)+ring(r,0.76,0.016)+ring(r,0.52,0.018);
	float glyph = 1.0-smoothstep(0.11,0.22,abs(sin(theta*12.0)));
	arc += glyph*(1.0-smoothstep(0.025,0.062,abs(r-0.815)));
	float a = theta+sin(TIME*0.25)*0.4;
	float diamond = abs(cos(a))+abs(sin(a));
	arc += (1.0-smoothstep(0.008,0.035,abs(r*diamond-0.50)))*0.8;
	arc += ring(r,0.30,0.012)*0.65;
	float spokes = pow(abs(cos(theta*4.0)),35.0)*smoothstep(0.53,0.61,r)*(1.0-smoothstep(0.70,0.75,r));
	arc += spokes*0.7;
	float halo = exp(-pow((r-0.77)*12.0,2.0))*0.14;
	ALBEDO = mix(tint.rgb,vec3(1.0),min(0.65,arc*0.4));
	ALPHA = clamp((arc+halo)*strength,0.0,0.92)*(1.0-smoothstep(0.92,1.0,r));
}
