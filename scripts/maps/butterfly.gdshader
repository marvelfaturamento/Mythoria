shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap, specular_disabled;
// Asas desenhadas no shader e batidas no vertice; uma malha para todas.
varying vec4 roll;
void vertex(){
	roll=INSTANCE_CUSTOM;
	float beat=sin(TIME*(17.0+roll.a*7.0)+roll.a*40.0)*0.85+0.35;
	float x=abs(VERTEX.x);
	VERTEX.y+=x*sin(beat);VERTEX.x*=cos(beat);
}
void fragment(){
	vec2 p=vec2(abs(UV.x-0.5)*2.0,UV.y);
	float a=length((p-vec2(0.46,0.33))/vec2(0.52,0.33));
	float b=length((p-vec2(0.34,0.74))/vec2(0.36,0.25));
	float body=step(p.x,0.07)*step(0.14,p.y)*step(p.y,0.86);
	float wing=min(a,b);
	if(wing>1.0&&body<0.5) discard;
	vec3 tint=roll.rgb;
	float vein=smoothstep(0.90,1.0,abs(sin(atan(p.y-0.5,p.x)*6.0)));
	vec3 c=mix(tint*1.15,tint*0.45,smoothstep(0.35,0.80,wing));
	c=mix(c,vec3(0.035,0.025,0.03),max(smoothstep(0.76,0.84,wing),vein*0.45));
	c=mix(c,vec3(1.0,0.96,0.86),step(length((p-vec2(0.74,0.17))*vec2(1.0,1.2)),0.055)+step(length(p-vec2(0.50,0.90)),0.04));
	ALBEDO=mix(c,vec3(0.03),body);BACKLIGHT=c*0.6;ROUGHNESS=0.9;
}
