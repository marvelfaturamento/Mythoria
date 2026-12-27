extends RefCounted
## Original procedural PBR finishes. No external texture files or credits needed.
static var cache:Dictionary={}
static func maps(kind:String)->Array:
	if cache.has(kind):return cache[kind]
	var size:=128
	var color:=Image.create(size,size,false,Image.FORMAT_RGB8)
	var bump:=Image.create(size,size,false,Image.FORMAT_RGB8)
	var noise:=FastNoiseLite.new()
	noise.seed=117
	noise.frequency=0.15
	noise.fractal_octaves=3
	for y in size:
		for x in size:
			var n:=noise.get_noise_2d(x,y)*0.5+0.5
			var grain:=0.5+0.5*sin(float(x)*23.71+float(y)*47.13)
			var v:=0.75+n*0.17+grain*0.04
			var h:=0.5+n*0.18
			match kind:
				"steel":
					var brush:=noise.get_noise_2d(x*0.2,y*5.0)*0.5+0.5
					v=0.68+brush*0.23+grain*0.04
					h=0.5+brush*0.07
				"leather":
					v=0.53+n*0.32+grain*0.06
					h=n*0.65+grain*0.1
				"cloth":
					var weave:=0.5+0.5*sin(x*PI*0.5)*sin(y*PI*0.5)
					v=0.67+n*0.15+weave*0.12
					h=0.4+weave*0.18+n*0.1
				"mail":
					var row:=int(y/16)
					var u:=fposmod(float(x+8*(row%2)),16.0)-8.0
					var w:=fposmod(float(y),16.0)-8.0
					var r:=sqrt(u*u+w*w*1.55)
					var ring:=1.0-smoothstep(0.7,2.4,absf(r-5.5))
					v=0.26+ring*0.55+n*0.08
					h=0.2+ring*0.66
				"wood":
					var grain_line:=sin(x*0.31+noise.get_noise_2d(x*0.7,y*0.04)*2.8)
					v=0.58+n*0.14+grain_line*0.10
					h=0.5+grain_line*0.07
			color.set_pixel(x,y,Color(v,v,v))
			bump.set_pixel(x,y,Color(h,h,h))
	bump.bump_map_to_normal_map(1.2)
	color.generate_mipmaps()
	bump.generate_mipmaps(true)
	var result:=[ImageTexture.create_from_image(color),ImageTexture.create_from_image(bump)]
	cache[kind]=result
	return result

static func finish(kind:String,base:Color,scale:float=4.0,vertex_colors:bool=false)->StandardMaterial3D:
	var mat:=StandardMaterial3D.new()
	mat.albedo_color=base
	mat.vertex_color_use_as_albedo=vertex_colors
	mat.vertex_color_is_srgb=true
	var tex:=maps(kind)
	mat.albedo_texture=tex[0]
	mat.normal_enabled=true
	mat.normal_texture=tex[1]
	mat.normal_scale=0.23 if kind=="steel" else (0.52 if kind=="mail" else 0.35)
	mat.uv1_triplanar=true
	mat.uv1_scale=Vector3.ONE*scale
	mat.roughness={"steel":0.48,"mail":0.58,"leather":0.84,"cloth":0.94,"wood":0.76}.get(kind,0.7)
	mat.metallic={"steel":0.75,"mail":0.48}.get(kind,0.0)
	return mat
