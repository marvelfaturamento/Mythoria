shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// Halo de luz com raios e runas em dois aneis que giram ao contrario.
uniform vec4 tint:source_color=vec4(1.0,0.82,0.42,1.0);
uniform float rays=1.0;
uniform float presence=1.0;
float hash(float n){return fract(sin(n*91.345)*47453.5453);}
void fragment(){
	vec2 p=(UV-0.5)*2.0;float r=length(p);float a=atan(p.y,p.x);
	float ring=exp(-pow((r-0.52)*46.0,2.0))+exp(-pow((r-0.70)*60.0,2.0))*0.7;
	float s=(a+TIME*0.22)/6.28318*24.0;float id=floor(s);vec2 g=vec2(fract(s),(r-0.545)/0.13);
	vec2 cell=floor(g*vec2(4.0,5.0));float glyph=step(0.5,hash(id*7.0+cell.x*1.7+cell.y*3.1))*step(0.0,g.y)*step(g.y,1.0)*step(0.14,g.x)*step(g.x,0.86);
	float k=(a-TIME*0.10)/6.28318*16.0;float beam=pow(1.0-abs(fract(k)-0.5)*2.0,1.0+5.0*(r-0.3))*(mod(floor(k),2.0)<1.0?1.0:0.55);
	float burst=rays*smoothstep(0.72,0.76,r)*(1.0-smoothstep(0.76,1.0,r))*pow(beam,2.2)*1.3;
	float soft=exp(-pow((r-0.52)*5.0,2.0))*0.16;
	ALBEDO=tint.rgb*(ring+glyph*0.55+burst+soft)*presence*(0.9+0.1*sin(TIME*2.7));
}
