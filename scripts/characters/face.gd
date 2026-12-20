extends RefCounted
## O exportador do pacote termina a pele na nuca. A cabeça segue o mesmo
## osso dos focinhos, das orelhas, dos chifres e dos cabelos originais.
## Medidas em milímetros, no espaço de repouso do rig, olhando para +Z.

const IRIS := {
	"anao": "68c7fc", "orc": "f49729", "lupareo": "fcca49",
	"dragonide": "ffbb29", "kitsune": "55ecde", "minotauro": "f08938",
	"driade": "ccf473", "golem": "68eaff", "vampiro": "fa3853",
	"corvo": "b69bfd", "felino": "99ec66", "atlante": "67e8ff"
}
const MUZZLES := {"lupareo": 360, "kitsune": 279, "minotauro": 319,
	"dragonide": 252, "felino": 211}
const INK := Color("170f17")
const IVORY := Color("efdbb4")

var _points := PackedVector3Array()
var _normals := PackedVector3Array()
var _colors := PackedColorArray()
var _indices := PackedInt32Array()
var _skin: Color
var _shadow: Color
var _light: Color
var _eye: Color
var _id: String
var _female: bool
var _animal: bool


static func fit(skeleton: Skeleton3D, mesh: MeshInstance3D, id: String, sex: String) -> void:
	var head := skeleton.find_bone("Head")
	var neck := skeleton.find_bone("Neck")
	if head < 0 or neck < 0 or skeleton.has_node("Rosto"):
		return
	var rest := skeleton.get_bone_global_rest(head)
	var unit := rest.origin.distance_to(skeleton.get_bone_global_rest(neck).origin) / 130.0
	var attachment := BoneAttachment3D.new()
	attachment.name = "Rosto"
	attachment.bone_name = "Head"
	skeleton.add_child(attachment)
	var features := MeshInstance3D.new()
	features.name = "Feicoes"
	var skin := Color("c28f66")
	for i in mesh.mesh.get_surface_count():
		var material := mesh.get_active_material(i) as BaseMaterial3D
		if material and (i == 0 or "pele" in material.resource_name):
			skin = material.albedo_color
	var sculpt := new()
	features.mesh = sculpt._make(id, sex, skin)
	features.basis = rest.basis.inverse().scaled(Vector3.ONE * unit)
	attachment.add_child(features)


func _make(id: String, sex: String, skin: Color) -> ArrayMesh:
	_id = id
	_female = sex == "F"
	_animal = id in MUZZLES or id == "corvo"
	_skin = skin
	_shadow = skin.lerp(INK, 0.36)
	_light = skin.lerp(IVORY, 0.23)
	_eye = Color(IRIS.get(id, "e6ac67"))
	_skull()
	# A coroa ainda não foi implementada; mantém os detalhes existentes.
	if id in MUZZLES:
		_muzzle(float(MUZZLES[id]))
	elif id != "corvo":
		_nose_and_mouth()
	for side in [-1.0, 1.0]:
		_eyes(side)
		_detail(side)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _points
	arrays[Mesh.ARRAY_NORMAL] = _normals
	arrays[Mesh.ARRAY_COLOR] = _colors
	arrays[Mesh.ARRAY_INDEX] = _indices
	var shape := ArrayMesh.new()
	shape.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var paint := StandardMaterial3D.new()
	paint.vertex_color_use_as_albedo = true
	paint.vertex_color_is_srgb = true
	paint.roughness = 0.66
	shape.surface_set_material(0, paint)
	return shape


func _skull() -> void:
	var jaw := 1.0
	if _female:
		jaw = 0.87
	if _id in ["orc", "minotauro", "golem", "anao"]:
		jaw += 0.19
	var rows := [
		[-107, 3, 4, 68], [-103, 31 * jaw, 30, 66],
		[-91, 56 * jaw, 61, 47], [-69, 70 * jaw, 81, 30],
		[-47, 80 * jaw, 96, 16], [-28, 91, 105, 8],
		[-11, 98, 111, 6], [7, 99, 110, 5],
		[23, 99, 109, 4], [39, 102, 113, 3],
		[56, 101, 112, 0], [78, 94, 105, -4],
		[99, 78, 88, -8], [115, 56, 65, -9],
		[124, 32, 38, -10], [128, 12, 13, -10], [128, 0.1, 0.1, -10]
	]
	var start := _points.size()
	var count := 48
	for row in rows:
		var y := float(row[0])
		for j in count:
			var angle := TAU * j / count
			var x := float(row[1]) * sin(angle)
			var front := cos(angle)
			var z := float(row[3]) + float(row[2]) * front
			var shade := 1.0
			if front > 0.0:
				var socket := exp(-pow((absf(x) - 43.0) / 25.0, 2) - pow((y - 20.0) / 18.0, 2))
				var cheek := exp(-pow((absf(x) - 55.0) / 38.0, 2) - pow((y + 11.0) / 25.0, 2))
				var brow := exp(-pow((absf(x) - 38.0) / 36.0, 2) - pow((y - 40.0) / 15.0, 2))
				z += (12.0 * cheek + 8.0 * brow - 10.0 * socket) * front
				shade += 0.08 * cheek - 0.33 * socket + 0.05 * brow
			_vertex(Vector3(x, y, z), _tone(_skin, shade))
	_join(start, rows.size(), count)


func _eyes(s: float) -> void:
	var eye_x := 49.0 if _animal else 39.0
	var tilt := 0.20 if _animal else 0.13
	var lift := 23.0 if _id == "minotauro" else (15.0 if _animal else 0.0)
	var pos := Vector3(s * eye_x, 19 + lift, 107 if _animal else 101)
	var basis := Basis(Vector3.UP, s * 0.36) * Basis(Vector3.BACK, tilt * s)
	var lid := _shadow.lerp(INK, 0.64)
	var sclera := _eye.darkened(0.29) if _animal or _id == "golem" else IVORY
	_oval(pos, Vector3(24, 13, 11), lid, basis)
	_oval(pos + basis.z * 2.0, Vector3(21, 9.5, 11), sclera, basis)
	var center := pos + basis.z * 11.0 - basis.x * s * 2.0
	_oval(center, Vector3(9, 9, 4), _eye, basis)
	var width := 2.8 if _id in ["felino", "dragonide", "kitsune"] else 5.4
	_oval(center + basis.z * 3.4, Vector3(width, 7, 2), INK, basis)
	_oval(center + basis.z * 5.0 + Vector3(-3, 3, 0), Vector3(2.5, 2.5, 1.6), Color.WHITE, basis)
	var brow := _skin.lerp(INK, 0.66)
	if _id == "anao":
		brow = Color("9d552c")
	if _animal or _id == "golem":
		brow = _shadow
	var arch := [Vector3(s*11,28,117),Vector3(s*29,31,118),
		Vector3(s*53,39,106),Vector3(s*75,41,85),Vector3(s*91,31,54)]
	for i in arch.size():
		arch[i] += Vector3(0,lift,0)
	_tube(arch, [2,9,10,7,0.4] if _animal else [1,5,6,4,0.3], brow)
	if _animal:
		for i in range(arch.size()):
			arch[i] += Vector3(0,7,2)
		_tube(arch, [1,6,9,7,0.4], _light)
	_tube([Vector3(s*20,10+lift,111),Vector3(s*42,7+lift,108),Vector3(s*63,12+lift,98),
		Vector3(s*85,20+lift,68)], [0.4,4.0,4.8,0.3], _light)


func _nose_and_mouth() -> void:
	var wide := _id in ["orc","golem","anao"]
	var w := 1.25 if wide else 0.88
	_tube([Vector3(0,40,115),Vector3(0,21,112),Vector3(0,0,116),
		Vector3(0,-16,127),Vector3(0,-23,135),Vector3(0,-30,120)],
		[2,10*w,11*w,14*w,13*w,5], _skin)
	for s in [-1.0,1.0]:
		_oval(Vector3(s*13*w,-24,121), Vector3(10*w,7,10), _skin)
		_oval(Vector3(s*13*w,-27,130), Vector3(5*w,2.5,2), _shadow)
	if _id == "anao":
		return
	var lip := _skin.lerp(Color("84383c"), 0.50 if _female else 0.27)
	_tube([Vector3(-42,-50,100),Vector3(-20,-46,110),Vector3(0,-48,114),
		Vector3(20,-46,110),Vector3(42,-50,100)], [0.3,5,4,5,0.3], lip)
	_tube([Vector3(-37,-51,103),Vector3(0,-56,113),Vector3(37,-51,103)],
		[0.2,6,0.2], lip.lightened(0.09))
	_tube([Vector3(-37,-50,103),Vector3(-16,-50,114),Vector3(0,-51,117),
		Vector3(16,-50,114),Vector3(37,-50,103)], [0.3,1.6,1.5,1.6,0.3], _shadow)


func _muzzle(length: float) -> void:
	var dragon := _id == "dragonide"
	var bull := _id == "minotauro"
	var width := 64.0 if bull else (53.0 if dragon else 43.0)
	var fur := _light.lerp(IVORY, 0.34) if not dragon else _light
	var tip := length - 12.0
	for s in [-1.0,1.0]:
		_tube([Vector3(s*65,-2,72),Vector3(s*39,-15,121),
			Vector3(s*22,-25,tip*0.74),Vector3(s*17,-33,tip),
			Vector3(s*13,-32,length+5)], [18,width*0.68,width*0.57,width*0.60,2], _skin)
		_tube([Vector3(s*79,-38,66),Vector3(s*56,-49,125),
			Vector3(s*width*0.9,-59,tip*0.76),Vector3(s*width*0.82,-58,tip),
			Vector3(s*7,-58,length+4)], [0.2,3,3,2,0.7], _shadow.lerp(INK,0.64))
		if dragon or bull:
			_tube([Vector3(s*47,-62,tip*0.80),Vector3(s*48,-46,tip*0.80),
				Vector3(s*45,-27,tip*0.79)], [7,5,0.3], IVORY)
	_tube([Vector3(0,-64,45),Vector3(0,-65,106),Vector3(0,-68,tip*0.8),
		Vector3(0,-66,tip),Vector3(0,-57,length+5)], [31,width,0.78*width,0.72*width,1], fur, Vector3.UP, 0.54)
	_oval(Vector3(0,-66,tip-8), Vector3(width*0.83,17,26),fur)
	if dragon:
		_oval(Vector3(0,-19,length-2), Vector3(41,22,25),_skin)
		for s in [-1.0,1.0]:
			_oval(Vector3(s*23,-8,length+3), Vector3(17,12,18), _shadow)
			_oval(Vector3(s*23,-5,length+18), Vector3(9,5,5), INK)
	else:
		_oval(Vector3(0,-13,length), Vector3(width*0.78,22,22), INK)
		for s in [-1.0,1.0]:
			_oval(Vector3(s*width*0.39,-11,length+18), Vector3(7,5,4), Color("07060b"))


func _detail(s: float) -> void:
	match _id:
		"dragonide":
			_tube([Vector3(s*34,53,79),Vector3(s*60,75,28),Vector3(s*82,93,-16),
				Vector3(s*122,175,-77),Vector3(s*120,192,-120),Vector3(s*102,202,-180),
				Vector3(s*70,140,-240),Vector3(s*59,114,-257)],
				[12,29,37,34,30,24,8,0.8], Color("624931"))
			for j in 5:
				var start := Vector3(s*82,93,-16)
				var delta := Vector3(s*40,82,-61)
				var p := start + delta * (0.15+j*0.173)
				_tube([p,p+delta*0.06], [39-j*0.8,39-j*0.8],
					Color("bf8b48") if j==0 else Color("523723"))
			for k in 4:
				var y := 34.0 - k*23
				_tube([Vector3(s*61,y-9,80),Vector3(s*93,y,46),
					Vector3(s*114,y+7,-26),Vector3(s*(174-k*10),y+30,-121)],
					[3,18,16,0.6], _light if k%2 else _skin)
			for k in 4:
				var y := 50.0 + k*16
				_tube([Vector3(0,y-9,116-k*8),Vector3(s*14,y,115-k*8),
					Vector3(s*33,y+9,99-k*8)], [1,7,1], _light)
		"lupareo", "kitsune", "felino", "minotauro", "corvo":
			var fur := _light if _id != "minotauro" else _shadow
			for k in 4:
				var y := 22.0 - k*22
				_tube([Vector3(s*60,y,84),Vector3(s*83,y-9,60),
					Vector3(s*104,y-22,16),Vector3(s*(129-k*4),y-38,-44)],
					[5,18,17,0.5], fur if k%2 else _skin)
			if _id in ["kitsune","lupareo","felino"]:
				var high := {"kitsune":300,"lupareo":240,"felino":150}
				var ty := float(high[_id])
				_tube([Vector3(s*52,73,0),Vector3(s*66,104,-7),Vector3(s*83,ty-16,-21),
					Vector3(s*93,ty+26,-23)], [34,50,36 if _id=="felino" else 15,0.3], _skin, Vector3.BACK, 0.86)
				_tube([Vector3(s*56,81,20),Vector3(s*65,110,32),Vector3(s*88,ty+7,-8)],
					[3,26,1], _shadow, Vector3.BACK, 0.38)
			elif _id == "minotauro":
				_tube([Vector3(s*72,38,-1),Vector3(s*140,48,0),Vector3(s*220,69,0),
					Vector3(s*299,178,40),Vector3(s*281,320,100),Vector3(s*269,352,114)],
					[45,42,38,28,7,0.2],IVORY)
				for j in 3:
					var p := Vector3(s*(140+20*j),48+5*j,0)
					_tube([p,p+Vector3(s*7,2,0)],[43-j,43-j],Color("c59047"))
		"driade", "atlante", "orc":
			for k in 3:
				var y := 0.0 - k*13
				_tube([Vector3(s*(49+k*6),y-13,111-k*9),Vector3(s*73,y,83-k*3),
					Vector3(s*90,y+12,47)], [0.3,3,0.3], _eye)
			if _id == "orc":
				_oval(Vector3(s*38,-72,99), Vector3(21,23,16),_skin)
			if _id != "orc":
				_tube([Vector3(s*93,4,6),Vector3(s*124,28,-2),Vector3(s*181,67,-23)],
					[5,11,0.5], _shadow)
		"golem":
			_tube([Vector3(s*82,71,56),Vector3(s*101,17,31),Vector3(s*96,-43,45),
				Vector3(s*70,-89,60),Vector3(s*24,-95,89)], [8,24,23,14,2],_shadow)
			_tube([Vector3(s*77,8,80),Vector3(s*61,-24,103),Vector3(s*82,-48,69),
				Vector3(s*65,-81,89)], [0.3,4,3,0.2],_eye)
		"vampiro":
			_tube([Vector3(s*18,-50,115),Vector3(s*18,-61,116)],[3,0.4],IVORY)
		"anao":
			_tube([Vector3(s*4,-38,143),Vector3(s*40,-48,141),
				Vector3(s*84,-47,96),Vector3(s*107,-14,76)],
				[10,21,14,0.6],Color("ae6235"))


func _tone(color: Color, amount: float) -> Color:
	return Color(color.r*amount, color.g*amount, color.b*amount, 1.0)


func _vertex(point: Vector3, color: Color) -> void:
	_points.append(point)
	_colors.append(color)


func _oval(p: Vector3, radii: Vector3, col: Color, axes := Basis.IDENTITY) -> void:
	var start := _points.size()
	for row in 9:
		var angle := (row/8.0 - 0.5) * (PI - 0.001)
		for j in 16:
			var arc := TAU*j/16.0
			var uv := Vector3(cos(angle)*sin(arc),sin(angle),cos(angle)*cos(arc))
			_vertex(p + axes*(uv*radii), col)
	_join(start, 9, 16)


func _tube(path: Array, radii: Array, col: Color, hint := Vector3.BACK, depth := 1.0) -> void:
	var start := _points.size()
	for i in path.size():
		var tangent: Vector3 = (path[mini(i+1,path.size()-1)]-path[maxi(0,i-1)]).normalized()
		var side := tangent.cross(hint).normalized()
		if side.is_zero_approx():
			side = tangent.cross(Vector3.UP).normalized()
		var front := side.cross(tangent)
		for j in 12:
			var arc := TAU*j/12.0
			_vertex(path[i] + (side*sin(arc) + front*cos(arc)*depth)*radii[i], col)
	_join(start, path.size(), 12)


func _join(start: int, rows: int, count: int) -> void:
	for row in rows:
		for j in count:
			var a := start + row*count + j
			var next := start + row*count + (j+1)%count
			var along := _points[next] - _points[start + row*count + (j+count-1)%count]
			var across := _points[a + (count if row < rows-1 else 0)] - _points[a - (count if row > 0 else 0)]
			_normals.append(along.cross(across).normalized())
			if row < rows-1:
				_indices.append_array(PackedInt32Array([a, a+count, next+count, a, next+count, next]))
