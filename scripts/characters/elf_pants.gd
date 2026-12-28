extends RefCounted
const Clothes=preload("res://scripts/characters/elf_fitted_clothes.gd")
static func make(rig:Skeleton3D,actor:MeshInstance3D,holder:Node3D,data:Array,item:Dictionary,style:String,boots:bool)->MeshInstance3D:
	return Clothes.make(rig,actor,holder,data,item,"Calças",style,"pants",boots)
