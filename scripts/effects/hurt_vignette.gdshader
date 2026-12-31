shader_type canvas_item;
uniform float strength = 0.0;
void fragment(){
	vec2 q=abs(UV-0.5)*2.0;
	float edge=smoothstep(0.80,1.42,length(q*vec2(0.92,1.0)));
	COLOR=vec4(0.55,0.03,0.02,edge*strength);
}
