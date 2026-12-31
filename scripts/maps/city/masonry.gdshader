shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
// Um shader para a cidade: 0 pedra, 1 reboco, 2 madeira, 3 assoalho, 4 telha,
// 5 vidro aceso, 6 ferro, 7 tecido. UV em metros.
uniform int kind=0;
uniform vec4 tint:source_color=vec4(1.0);
uniform float indoor=0.0;
varying vec3 world;
float hash(vec2 p){p=fract(p*vec2(123.34,345.45));p+=dot(p,p+34.345);return fract(p.x*p.y);}
float noise(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.0-2.0*f);return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1,1)),f.x),f.y);}
float fbm(vec2 p){return noise(p)*0.55+noise(p*2.1+3.1)*0.28+noise(p*4.3+7.7)*0.17;}
// altura do bloco: xy = identidade, z = distancia da junta
vec3 blocks(vec2 p,vec2 s,float jitter){
	float row=floor(p.y/s.y);float shift=hash(vec2(row,3.0))*0.7+mod(row,2.0)*0.5;
	float x=p.x/s.x+shift;float col=floor(x);
	float cut=0.5+(hash(vec2(col,row))-0.5)*jitter;
	vec2 id=vec2(col,row);vec2 f=vec2(fract(x),fract(p.y/s.y));
	if(hash(id+9.0)>0.62){if(f.x<cut){id.x+=0.37;f.x/=cut;s.x*=cut;}else{f.x=(f.x-cut)/(1.0-cut);s.x*=1.0-cut;}}
	vec2 e=min(f,1.0-f)*s;
	return vec3(id,min(e.x,e.y));
}
float relief(vec2 p){
	if(kind==0){vec3 b=blocks(p+(vec2(noise(p*5.0),noise(p*5.0+9.0))-0.5)*0.05,vec2(0.62,0.31),0.5);
		return smoothstep(0.0,0.045,b.z)*(0.75+0.25*hash(b.xy))+fbm(p*9.0)*0.32;}
	if(kind==1)return fbm(p*2.2)*0.30+noise(p*24.0)*0.05;
	if(kind==2)return noise(vec2(p.x*24.0,p.y*1.6))*0.45+noise(vec2(p.x*60.0,p.y*3.0))*0.2;
	if(kind==3){float w=0.19;float r=floor(p.y/w);float f=fract(p.y/w);return smoothstep(0.0,0.07,min(f,1.0-f))+noise(vec2(p.x*1.6+r*7.0,p.y*30.0))*0.3;}
	return fbm(p*6.0)*0.3;
}
void vertex(){world=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
	if(kind==7)VERTEX.z+=sin(TIME*3.0+UV.x*5.0+world.x)*0.10*UV.x;}
void fragment(){
	vec2 p=UV;vec3 c=vec3(1.0);float rough=0.92;float ground=COLOR.r;float shade=COLOR.g;
	float stain=fbm(world.xz*0.35+world.y*0.21);
	if(kind==0){
		vec3 b=blocks(p+(vec2(noise(p*5.0),noise(p*5.0+9.0))-0.5)*0.05,vec2(0.62,0.31),0.5);
		float t=hash(b.xy);
		c=mix(vec3(0.50,0.475,0.43),vec3(0.69,0.63,0.53),t);c=mix(c,vec3(0.50,0.52,0.55),step(0.80,hash(b.xy+4.0))*0.7);
		c*=0.80+fbm(p*7.0)*0.42;
		c=mix(vec3(0.27,0.245,0.21),c,smoothstep(0.004,0.034,b.z));c*=mix(1.0,1.14,smoothstep(0.03,0.055,b.z)*(1.0-smoothstep(0.055,0.09,b.z)));
	}else if(kind==1){
		c=vec3(0.80,0.73,0.60)*(0.86+fbm(p*1.7)*0.26);
		float worn=smoothstep(0.66,0.74,fbm(p*0.9+11.0)+(1.0-ground)*0.20)*(1.0-indoor);
		vec3 b=blocks(p,vec2(0.34,0.13),0.4);vec3 brick=mix(vec3(0.46,0.24,0.16),vec3(0.62,0.36,0.24),hash(b.xy))*(0.8+0.3*noise(p*14.0));
		brick=mix(vec3(0.42,0.38,0.32),brick,smoothstep(0.003,0.016,b.z));c=mix(c,brick,worn);
		c*=mix(1.0,0.80,smoothstep(0.52,0.78,fbm(vec2(p.x*3.0,p.y*0.35)))*(1.0-indoor));
	}else if(kind==2){
		float g=noise(vec2(p.x*24.0,p.y*1.6))*0.6+noise(vec2(p.x*60.0,p.y*3.0))*0.4;
		c=mix(vec3(0.17,0.105,0.062),vec3(0.42,0.275,0.165),g)*(0.9+0.2*stain);
	}else if(kind==3){
		float w=0.19;float r=floor(p.y/w);float f=fract(p.y/w);float len=floor(p.x/2.2+hash(vec2(r,1.0)));
		c=mix(vec3(0.27,0.165,0.095),vec3(0.50,0.33,0.19),hash(vec2(r,len)))*(0.78+0.36*noise(vec2(p.x*1.6+r*7.0,p.y*30.0)));
		c*=smoothstep(0.0,0.06,min(f,1.0-f))*0.75+0.25;rough=0.62;
	}else if(kind==4){
		c=mix(vec3(0.44,0.17,0.10),vec3(0.76,0.37,0.21),shade);c=mix(c,vec3(0.80,0.50,0.32),step(0.86,fract(shade*7.3)));
		c*=(0.62+0.42*COLOR.r)*(0.84+0.3*noise(world.xz*5.0));c=mix(c,vec3(0.30,0.33,0.17),smoothstep(0.62,0.80,fbm(world.xz*0.8))*0.45);
	}else if(kind==5){
		vec2 q=mat2(vec2(0.707,0.707),vec2(-0.707,0.707))*p*7.0;vec2 f=abs(fract(q)-0.5);float lead=smoothstep(0.40,0.46,max(f.x,f.y));
		vec3 warm=mix(vec3(1.0,0.56,0.20),vec3(1.0,0.80,0.45),hash(floor(q)));
		c=mix(warm*0.45,vec3(0.05),lead);EMISSION=warm*(1.0-lead)*0.85;rough=0.2;
	}else if(kind==6){c=vec3(0.12,0.12,0.135)*(0.8+0.4*noise(p*20.0));rough=0.5;METALLIC=0.5;}
	else{c=vec3(0.52,0.09,0.08)*(0.82+0.25*sin(p.x*30.0)*0.5+0.12);}
	c*=tint.rgb;
	if(kind<5&&indoor<0.5){
		// Umidade e musgo sobem do chao e ficam nas faces altas.
		float damp=(1.0-ground);c*=mix(1.0,0.70,damp*0.8);
		if(kind<2){float moss=smoothstep(0.64,0.86,fbm(p*1.3+2.0)+damp*0.24);c=mix(c,vec3(0.22,0.29,0.11),moss*0.55);}
		c*=0.90+stain*0.20;
	}
	ALBEDO=c*(kind==4?1.0:mix(0.60,1.0,shade));ROUGHNESS=rough;SPECULAR=0.3;
	if(kind<4&&FRONT_FACING){
		float e=0.012;float h=relief(p);float hx=relief(p+vec2(e,0.0))-h;float hy=relief(p+vec2(0.0,e))-h;
		vec3 dx=dFdx(VERTEX),dy=dFdy(VERTEX);vec2 ux=dFdx(UV),uy=dFdy(UV);float det=ux.x*uy.y-ux.y*uy.x;
		float far=1.0-smoothstep(14.0,34.0,-VERTEX.z);
		if(abs(det)>1e-12&&far>0.01){vec3 T=(dx*uy.y-dy*ux.y)/det;vec3 B=(dy*ux.x-dx*uy.x)/det;
			float amp=(kind==0?0.022:0.010)*far;NORMAL=normalize(NORMAL-(normalize(T)*hx+normalize(B)*hy)/e*amp);}
	}
}
