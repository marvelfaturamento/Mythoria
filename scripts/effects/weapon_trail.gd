extends MeshInstance3D
## Fita que segue a lamina de verdade durante o golpe: usa as posicoes reais da
## base e da ponta da arma, entao acompanha qualquer animacao e raca.
const LIFE:=0.17
const STEPS:=3
var weapon:Node3D
var low:=Vector3(0,0.25,0)
var high:=Vector3(0,1,0)
var tint:=Color.WHITE
var left:=0.0
var samples:Array=[]
var strip:=ImmediateMesh.new()

func _ready()->void:
	name="WeaponTrail";top_level=true;mesh=strip
	cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat:=StandardMaterial3D.new()
	mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED;mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode=BaseMaterial3D.BLEND_MODE_ADD;mat.cull_mode=BaseMaterial3D.CULL_DISABLED;mat.vertex_color_use_as_albedo=true
	mat.no_depth_test=false;material_override=mat
	set_process(false)

func swing(scene:Node3D,color:Color,seconds:float)->void:
	var found:=scene.find_children("*","MeshInstance3D",true,false)
	if found.is_empty():return
	var m:=found[0] as MeshInstance3D
	var box:AABB=m.transform*m.mesh.get_aabb()
	weapon=scene;tint=color;left=seconds;samples.clear()
	high=Vector3(0,box.end.y,0);low=Vector3(0,box.end.y*0.32,0)
	global_transform=Transform3D.IDENTITY
	set_process(true)

func _process(dt:float)->void:
	left-=dt
	for s in samples:s[2]-=dt
	while not samples.is_empty() and samples[0][2]<=0.0:samples.pop_front()
	if left>0.0 and is_instance_valid(weapon) and weapon.is_inside_tree():
		samples.append([weapon.global_transform*low,weapon.global_transform*high,LIFE])
	strip.clear_surfaces()
	if samples.size()<2:
		if left<=0.0:set_process(false)
		return
	strip.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in samples.size()-1:
		var before:Array=samples[maxi(0,i-1)];var a:Array=samples[i];var b:Array=samples[i+1];var after:Array=samples[mini(samples.size()-1,i+2)]
		for k in STEPS+(1 if i==samples.size()-2 else 0):
			var t:=float(k)/STEPS
			var life:float=lerpf(a[2],b[2],t)/LIFE
			var p:Vector3=a[0].cubic_interpolate(b[0],before[0],after[0],t);var q:Vector3=a[1].cubic_interpolate(b[1],before[1],after[1],t)
			strip.surface_set_color(Color(tint,0.0));strip.surface_add_vertex(p)
			strip.surface_set_color(Color(tint.lerp(Color.WHITE,0.35),0.62*life*life));strip.surface_add_vertex(q)
	strip.surface_end()
