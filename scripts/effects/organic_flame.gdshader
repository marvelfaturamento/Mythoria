shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
uniform vec4 tint : source_color = vec4(1.0,0.67,0.24,1.0);
uniform float phase = 0.0;
uniform float intensity : hint_range(0.0,2.0) = 1.0;
uniform bool camera_facing = true;
float hash(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
float noise(vec2 p){vec2 i=floor(p);vec2 f=fract(p);f=f*f*(3.0-2.0*f);return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1,1)),f.x),f.y);}
void vertex(){
	if(camera_facing){
		vec3 scale = vec3(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz),length(MODEL_MATRIX[2].xyz));
		MODELVIEW_MATRIX = VIEW_MATRIX * mat4(vec4(INV_VIEW_MATRIX[0].xyz*scale.x,0.0),vec4(INV_VIEW_MATRIX[1].xyz*scale.y,0.0),vec4(INV_VIEW_MATRIX[2].xyz*scale.z,0.0),MODEL_MATRIX[3]);
	}
}
void fragment(){
	float y=1.0-UV.y;
	float t=TIME*2.1+phase;
	float n=noise(vec2(UV.x*5.0,y*5.0-t*1.8));
	float n2=noise(vec2(UV.x*12.0,y*9.0-t*2.8));
	float sway=(noise(vec2(y*3.5,t*0.9))-0.5)*0.27*y;
	float x=abs(UV.x-0.5+sway+(n-0.5)*0.15*y);
	float width=mix(0.38,0.025,pow(y,0.84))*(0.72+0.40*n);
	float tongues=(1.0-smoothstep(width*0.35,width+0.06,x))*smoothstep(0.0,0.12,y)*(1.0-smoothstep(0.67+0.20*n,1.0,y));
	float alpha=tongues*smoothstep(0.04,0.72,n*0.65+n2*0.35)*intensity;
	float core=(1.0-smoothstep(0.0,width*0.65,x))*(1.0-smoothstep(0.12,0.68,y));
	ALBEDO=mix(tint.rgb,vec3(1.0,0.96,0.83),core*0.83);
	EMISSION=ALBEDO*0.55; ALPHA=alpha*0.88;
}
