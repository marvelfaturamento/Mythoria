extends SkeletonModifier3D
## Esforco de quem conjura: o corpo puxa a energia, treme e abre o peito. Soma
## por cima do movimento gravado e cresce conforme a magia carrega.
const NAMES:=preload("res://scripts/characters/shared_animations.gd")
const STYLES:=["orbe","ceu","prece","mira","forca"]
var style:="orbe"
var progress:=0.0
var goal:=0.0
var weight:=0.0
var clock:=0.0
var facing:Node3D
var bones:={}

func install(model,rig:Skeleton3D)->bool:
	facing=model
	for id in ["Spine","Chest","UpperChest","Head","LeftUpperArm","LeftLowerArm","RightUpperArm","RightLowerArm","LeftShoulder","RightShoulder"]:
		var b:=rig.find_bone(id)
		if b<0:b=NAMES.target_bone(rig,id)
		if b>=0:bones[id]=b
	return bones.has("Spine") and bones.has("LeftUpperArm") and bones.has("RightUpperArm")

func begin(kind:String)->void:style=kind;progress=0.0;goal=1.0;active=true
func stop()->void:goal=0.0

func advance(dt:float)->void:
	clock+=dt;weight=move_toward(weight,goal,dt*(4.5 if goal>0.0 else 3.2))
	if weight<=0.0 and goal<=0.0:active=false

## Angulos em graus: frente/tras, giro e lado, no eixo do personagem.
func pose()->Dictionary:
	var p:=progress;var beat:=sin(clock*TAU*0.62);var wave:=sin(clock*TAU*1.15);var shake:=(sin(clock*71.0)+0.6*sin(clock*113.0+1.0))*(0.5+2.6*p*p);var out:={}
	match style:
		"ceu":
			out["Spine"]=[8.0*p+5.0*beat,10.0*sin(clock*2.1),0.0];out["Chest"]=[9.0*p+shake*0.25,0,0];out["Head"]=[12.0*p,0,0]
			for s in [-1.0,1.0]:out["U%d"%s]=[30.0+52.0*p+10.0*wave+shake,0,s*(16.0+10.0*sin(clock*2.6+s))];out["L%d"%s]=[10.0*beat+shake,0,-s*8.0]
		"prece":
			out["Spine"]=[4.0*beat+7.0*p,5.0*sin(clock*1.6),0];out["Chest"]=[7.0*p,0,0];out["Head"]=[10.0*p-6.0*(1.0-p),0,0]
			for s in [-1.0,1.0]:out["U%d"%s]=[14.0+24.0*p+6.0*beat+shake*0.5,0,s*(6.0+20.0*p*(0.6+0.4*wave))];out["L%d"%s]=[16.0*p+5.0*wave,0,-s*10.0*(1.0-p)]
		"mira":
			out["Spine"]=[3.0*beat,0,0];out["Chest"]=[2.0*p+shake*0.16,0,0];out["Head"]=[-3.0*p,0,0]
			for s in [-1.0,1.0]:out["U%d"%s]=[shake*0.30,0,0];out["L%d"%s]=[shake*0.22,0,0]
		"forca":
			out["Spine"]=[-10.0+20.0*p+5.0*beat,0,0];out["Chest"]=[-6.0+16.0*p+shake*0.5,0,0];out["Head"]=[-8.0+22.0*p,0,0]
			for s in [-1.0,1.0]:out["U%d"%s]=[-10.0+shake*1.4,0,s*(14.0+16.0*p)];out["L%d"%s]=[16.0*p+shake,0,0]
		_:
			# As maos giram em torno da esfera, uma contra a outra.
			out["Spine"]=[-4.0+11.0*p+4.0*beat,9.0*sin(clock*3.0),0];out["Chest"]=[5.0*p+shake*0.3,6.0*sin(clock*3.0+0.5),0];out["Head"]=[-3.0*p,-9.0*sin(clock*3.0),0]
			for s in [-1.0,1.0]:out["U%d"%s]=[10.0+20.0*sin(clock*3.6+(0.0 if s>0 else PI))*(1.0-0.45*p)+shake,0,s*(5.0+13.0*cos(clock*3.6+(0.0 if s>0 else PI))*(1.0-0.45*p))];out["L%d"%s]=[12.0*p+shake,0,0]
	return out

func _process_modification()->void:
	if weight<=0.001 or not is_instance_valid(facing):return
	var rig:=get_skeleton();var frame:=(rig.global_basis.orthonormalized().inverse()*facing.global_basis.orthonormalized()).orthonormalized();var k:=weight*weight*(3.0-2.0*weight);var all:=pose()
	for id in all:
		var bone:String={"U-1":"LeftUpperArm","U1":"RightUpperArm","L-1":"LeftLowerArm","L1":"RightLowerArm"}.get(id,id)
		if not bones.has(bone):continue
		var a:Array=all[id];var turn:=Basis.from_euler(Vector3(deg_to_rad(a[0])*k,deg_to_rad(a[1])*k,deg_to_rad(a[2])*k));turn=frame*turn*frame.inverse();var b:int=bones[bone];var now:=rig.get_bone_global_pose(b);var up:=rig.get_bone_parent(b);var base:=rig.get_bone_global_pose(up).basis if up>=0 else Basis.IDENTITY
		rig.set_bone_pose_rotation(b,(base.orthonormalized().inverse()*(turn*now.basis).orthonormalized()).get_rotation_quaternion())
