extends Node3D
## Mar aberto. A malha fina cobre o litoral jogavel; quatro faixas largas levam
## a agua ate o horizonte. O nado usa a mesma consulta do rio (river.depth_at).
const Shape:=preload("res://scripts/maps/coast/coast_shape.gd")
const WATER:=preload("res://scripts/maps/coast/ocean.gdshader")
const STEP:=3.0
var height:Callable

func setup(parent:Node3D,height_at:Callable)->void:
	name="MarDeVeyra";parent.add_child(self);height=height_at
	var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var cols:=int((1023.0-795.0)/STEP);var rows:=int(255.0/STEP);var deep:=PackedFloat32Array();deep.resize((cols+1)*(rows+1))
	for z in rows+1:
		for x in cols+1:
			var h:float=height.call(795.0+x*STEP,minf(z*STEP,254.9));deep[z*(cols+1)+x]=Shape.SEA-h if is_finite(h) else 12.0
	for z in rows:
		for x in cols:
			var i:=z*(cols+1)+x;var ids:=[i,i+1,i+cols+1,i+cols+2]
			if ids.map(func(k):return deep[k]).max()<=-0.2:continue
			for k in [0,1,2,1,3,2]:
				var at:int=ids[k];_vertex(st,Vector3(795.0+(at%(cols+1))*STEP,Shape.SEA,(at/(cols+1))*STEP),deep[at])
	var far:=2600.0
	for strip in [[1023.0,0.0,1023.0+far,255.0,6,3],[560.0,-far,1023.0+far,0.0,8,6],[560.0,255.0,1023.0+far,255.0+far,8,6]]:
		for x in strip[4]:
			for z in strip[5]:
				var a:=Vector2(lerpf(strip[0],strip[2],pow(float(x)/strip[4],2.0)),lerpf(strip[1],strip[3],float(z)/strip[5]));var b:=Vector2(lerpf(strip[0],strip[2],pow(float(x+1)/strip[4],2.0)),lerpf(strip[1],strip[3],float(z+1)/strip[5]))
				for p in [a,Vector2(b.x,a.y),Vector2(a.x,b.y),Vector2(b.x,a.y),b,Vector2(a.x,b.y)]:_vertex(st,Vector3(p.x,Shape.SEA,p.y),12.0)
	var mesh:=MeshInstance3D.new();mesh.name="Agua";mesh.mesh=st.commit();var m:=ShaderMaterial.new();m.shader=WATER;mesh.material_override=m;mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;add_child(mesh)

func _vertex(st:SurfaceTool,p:Vector3,depth:float)->void:
	st.set_normal(Vector3.UP);st.set_color(Color(clampf(depth/11.0,0.0,1.0),clampf(depth/4.0,0.0,1.0),0));st.add_vertex(p)
