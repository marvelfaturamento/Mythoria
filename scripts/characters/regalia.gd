extends RefCounted
## Traje de paladino. As medidas e os pesos são relativos ao esqueleto do GLB.
## Cada personagem recebe a própria malha, sem alterar o recurso importado.

const BULK := {"anao":1.50, "orc":1.50, "lupareo":0.95, "dragonide":1.05,
	"kitsune":0.80, "minotauro":1.65, "driade":0.80, "golem":1.75,
	"vampiro":0.75, "corvo":1.0, "felino":0.95, "atlante":0.95}
const GOLD := Color("f6c16b")
const LIGHT := Color("ffebac")
const BRONZE := Color("a46a34")
const DARK := Color("192235")
const STEEL := Color("6685ac")
const SILVER := Color("b4cce0")
const LEATHER := Color("532f2a")
const GEM := Color("71ffe6")

static func fit(skeleton: Skeleton3D, mesh: MeshInstance3D, id: String, sex: String, dye: Color) -> void:
	var suit := Suit.new()
	suit.build(skeleton, mesh, id, sex, dye)


class Suit:
	var rig: Skeleton3D
	var surface := SurfaceTool.new()
	var origin: Vector3
	var unit: float
	var bulk: float
	var female: bool
	var enamel: Color
	var ink: Color
	var cursor := 0

	func build(sk: Skeleton3D, actor: MeshInstance3D, race: String, sex: String, dye: Color) -> void:
		rig = sk
		origin = rig.get_bone_global_rest(rig.find_bone("Hips")).origin
		unit = (rig.get_bone_global_rest(rig.find_bone("Chest")).origin.y - origin.y) / 0.43
		female = sex == "F"
		bulk = float(BULK.get(race, 1.0)) * (0.85 if female else 1.0)
		enamel = Color("3563a2").lerp(dye, 0.65).lightened(0.06)
		ink = DARK.lerp(enamel, 0.38)
		undergarment(actor)
		surface.begin(Mesh.PRIMITIVE_TRIANGLES)
		torso()
		for side in [".L", ".R"]:
			limbs(side)
		surface.generate_normals()
		var metal := StandardMaterial3D.new()
		metal.vertex_color_use_as_albedo = true
		metal.vertex_color_is_srgb = true
		metal.metallic = 0.38
		metal.roughness = 0.34
		metal.rim_enabled = true
		metal.rim = 0.18
		metal.cull_mode = BaseMaterial3D.CULL_DISABLED
		surface.set_material(metal)
		var fitted := MeshInstance3D.new()
		fitted.name = "Regalia"
		fitted.mesh = surface.commit()
		fitted.skin = rig.create_skin_from_rest_transforms()
		fitted.skeleton = NodePath("..")
		fitted.custom_aabb = actor.custom_aabb
		rig.add_child(fitted)

	func at(bone: String) -> Vector3:
		return (rig.get_bone_global_rest(rig.find_bone(bone)).origin - origin) / unit

	func vertex(p: Vector3, color: Color, a: int, b: int, t: float) -> void:
		surface.set_color(color)
		surface.set_bones(PackedInt32Array([a,b,0,0]))
		surface.set_weights(PackedFloat32Array([1.0-t,t,0,0]))
		surface.add_vertex(origin + p * unit)
		cursor += 1

	# Perfil de baixo para cima. Os valores são altura, semieixos, cor e
	# inclinação do recorte em V. O eixo pode acompanhar qualquer membro.
	func shell(bone: String, center: Vector3, up: Vector3, rows: Array, segments := 24) -> void:
		var x := up.cross(Vector3.BACK).normalized()
		var z := x.cross(up)
		var anchor := rig.find_bone(bone)
		var start := cursor
		for r in rows:
			var a := anchor
			var b := anchor
			var mix := 0.0
			if bone == "Spine":
				if r[0] < 0.20:
					a = rig.find_bone("Hips")
					mix = smoothstep(0.07, 0.22, r[0])
				else:
					b = rig.find_bone("Chest")
					mix = smoothstep(0.23, 0.41, r[0])
			for j in segments:
				var angle := TAU * j / segments
				var cx := sin(angle)
				var cz := cos(angle)
				var v := float(r[4]) * (absf(cx) - 0.6) if r.size() > 4 else 0.0
				var p: Vector3 = center + x * (cx*r[1]) + z * (cz*r[2]) + up * (r[0]+v)
				var c: Color = r[3]
				if j == 0 or j == segments/2:
					c = c.lightened(0.12)
				vertex(p, c, a, b, mix)
		for i in rows.size()-1:
			var ring := start + i*segments
			for j in segments:
				var v0 := ring+j
				var v1 := ring+((j+1)%segments)
				for index in [v0,v0+segments,v1, v1,v0+segments,v1+segments]:
					surface.add_index(index)

	func torso() -> void:
		var waist := 0.156 * (0.70+0.30*bulk) * (0.94 if female else 1.0)
		var chest := at("UpperArm.L").x * 1.10
		var hip := 0.188 * (0.78+0.22*bulk) * (1.08 if female else 1.0)
		var d := (1.0 if not female else 1.07) * (0.92+bulk*0.08)
		# Couraça e três faixas de metal rebatido.
		shell("Spine", Vector3.ZERO, Vector3.UP, [
			[-.085,hip,.133*d,ink,.065], [.06,hip*.94,.139*d,enamel,.025],
			[.13,waist,.127*d,DARK], [.16,waist*.98,.119*d,STEEL,.025],
			[.19,waist,.12*d,ink,.03], [.195,waist*1.045,.13*d,BRONZE,.035],
			[.202,waist*1.045,.13*d,GOLD,.035], [.209,waist*1.03,.125*d,SILVER,.035],
			[.26,waist*1.1,.13*d,ink,.05], [.268,waist*1.16,.141*d,BRONZE,.054],
			[.278,waist*1.16,.141*d,GOLD,.054], [.29,waist*1.14,.136*d,STEEL,.06],
			[.32,chest*.88,.142*d,DARK,.075], [.326,chest*.93,.158*d,BRONZE,.076],
			[.338,chest*.94,.16*d,LIGHT,.077], [.346,chest*.94,.158*d,GOLD,.077],
			[.365,chest*.95,.155*d,enamel,.068], [.431,chest,.163*d,ink,.047],
			[.48,chest*1.02,.161*d,enamel,.05], [.515,chest*1.02,.152*d,STEEL,.056],
			[.521,chest*1.025,.156*d,GOLD,.056], [.535,chest*1.03,.153*d,LIGHT,.056],
			[.547,chest,.146*d,BRONZE,.05], [.568,chest*.9,.132*d,ink,.04],
			[.593,chest*.67,.111*d,STEEL,.028], [.614,.103,.099*d,DARK,.012],
			[.637,.109,.104*d,GOLD], [.647,.108,.103*d,LIGHT], [.646,.069,.069,BRONZE]
		], 36)
		var w := maxf(waist*1.12, hip*.97)
		shell("Hips", Vector3.ZERO, Vector3.UP, [
			[.033,w*.95,.135*d,DARK,.05], [.038,w,.149*d,BRONZE,.05],
			[.049,w,.15*d,GOLD,.05], [.055,w*.99,.147*d,LEATHER,.05],
			[.092,w*.975,.145*d,LEATHER,.035], [.097,w*.98,.148*d,LIGHT,.035],
			[.11,w*.97,.147*d,GOLD,.035], [.119,w*.9,.12*d,BRONZE,.035]
		], 36)
		# Insígnias na frente e no dorso.
		for sign_z in [1.0,-1.0]:
			jewel("Chest",Vector3(0,.424,.164*d*sign_z),.076,.114,sign_z)
			jewel("Hips",Vector3(0,.053,.152*d*sign_z),.055,.057,sign_z)

	func jewel(bone: String, center: Vector3, w: float, h: float, side: float) -> void:
		var axis := Vector3.BACK * side
		var index := rig.find_bone(bone)
		var start := cursor
		for row in [[1.0,-.024,BRONZE],[.90,.002,LIGHT],[.68,.008,GOLD],[.59,.006,BRONZE],
				[.5,.01,ink],[.38,.016,GEM],[.01,.031,Color("edfffa")]]:
			for v in [Vector3.UP*h, Vector3.LEFT*w*side, Vector3.DOWN*h, Vector3.RIGHT*w*side]:
				vertex(center + v*row[0] + axis*row[1], row[2], index, index, 0)
		for i in 6:
			for j in 4:
				var a := start+i*4+j
				var b := start+i*4+(j+1)%4
				for k in [a,a+4,b, b,a+4,b+4]:
					surface.add_index(k)

	func limbs(side: String) -> void:
		var shoulder := at("UpperArm"+side)
		var elbow := at("LowerArm"+side)
		var wrist := at("Hand"+side)
		var thigh := at("UpperLeg"+side)
		var knee := at("LowerLeg"+side)
		var ankle := at("Foot"+side)
		var r := 0.143 * (0.73+bulk*0.27)
		var axis := (shoulder-elbow).normalized()
		shell("UpperArm"+side, shoulder, axis, [
			[-.18,r*.55,r*.53,ink,.033], [-.17,r*.74,r*.73,BRONZE,.033],
			[-.155,r*.75,r*.74,GOLD,.033], [-.142,r*.72,r*.71,STEEL,.033],
			[-.086,r*.78,r*.77,ink,.024], [-.08,r*.98,r*.95,BRONZE,.038],
			[-.067,r,r*.98,GOLD,.038], [-.055,r,r*.98,LIGHT,.038],
			[-.046,r*.97,r*.96,enamel,.038], [.015,r*.93,r*.92,ink,.015],
			[.05,r*.8,r*.78,STEEL], [.057,r*.78,r*.76,GOLD],
			[.066,r*.73,r*.71,LIGHT], [.086,r*.56,r*.55,enamel],
			[.101,r*.29,r*.28,STEEL], [.103,.001,.001,GOLD]
		])
		r = .079 * (0.54+bulk*0.46)
		shell("LowerArm"+side, wrist, (elbow-wrist).normalized(), [
			[-.012,r*.53,r*.49,BRONZE], [.0,r*.74,r*.72,LIGHT],
			[.018,r*.74,r*.72,GOLD], [.024,r*.7,r*.67,ink],
			[.10,r*.91,r*.87,STEEL,-.04], [.148,r,r*.96,enamel,-.047],
			[.155,r*1.04,r,GOLD,-.047], [.17,r*1.04,r,LIGHT,-.048],
			[.179,r*.94,r*.91,BRONZE,-.046], [.19,r*.83,r*.82,ink,-.04]
		], 20)
		# O punho acompanha a mão até a base das garras do modelo.
		var palm := Vector3(.04*signf(wrist.x),-.14,0)
		shell("Hand"+side, wrist+palm, -palm.normalized(), [
			[-.034,.012,.008,LEATHER], [-.029,.034,.024,LEATHER],
			[-.018,.048,.034,ink], [.01,.05,.039,STEEL],
			[.024,.052,.042,GOLD], [.031,.054,.042,BRONZE],
			[.062,.052,.042,STEEL], [.107,.044,.034,ink],
			[.142,.038,.034,LEATHER]
		], 16)
		r = minf(.108, .09 * (0.64+bulk*0.36))
		var l := thigh.distance_to(knee)
		shell("UpperLeg"+side, thigh, (thigh-knee).normalized(), [
			[-l*.67,r*.96,r*1.09,BRONZE,.065], [-l*.63,r,r*1.15,GOLD,.065],
			[-l*.60,r,r*1.15,LIGHT,.065], [-l*.58,r*.96,r*1.11,ink,.065],
			[-l*.36,r,r*1.16,enamel,.042], [-l*.34,r*1.05,r*1.2,GOLD,.042],
			[-l*.31,r*1.05,r*1.2,LIGHT,.042], [-l*.29,r,r*1.16,enamel,.042],
			[.016,r,r*1.15,ink,.032]
		], 20)
		l = knee.distance_to(ankle)
		r *= .94
		shell("LowerLeg"+side, ankle, (knee-ankle).normalized(), [
			[0,r*.53,r*.52,LEATHER], [.015,r*.71,r*.69,GOLD],
			[.032,r*.71,r*.69,BRONZE], [.047,r*.64,r*.63,ink],
			[l*.63,r,r,STEEL], [l*.76,r*.98,r*.97,ink],
			[l*.82,r*.98,r*.97,GOLD,.025], [l*.85,r*.98,r*.97,LIGHT,.025],
			[l*.87,r*.94,r*.93,enamel,.03], [l*.98,r*.95,r*1.05,ink,-.025],
			[l*1.03,r*.94,r,GOLD,-.045], [l*1.055,r*.92,r,LIGHT,-.045],
			[l*1.06,r*.57,r*.66,BRONZE,-.046]
		], 20)
		var toe := at("Toes"+side)
		if ankle.distance_to(toe) > .16:
			l = ankle.distance_to(toe)
			shell("Foot"+side, toe, (ankle-toe).normalized(), [
				[0,.042,.04,LEATHER], [.038,.051,.048,ink],
				[.073,.056,.05,GOLD], [.085,.055,.05,BRONZE],
				[l*.64,.055,.053,STEEL], [l*.9,.062,.059,ink],
				[l*.95,.064,.061,GOLD], [l,.052,.051,BRONZE]
			], 18)
		shell("Toes"+side, toe, Vector3.UP, [
			[-.041,.042,.074,LEATHER], [-.031,.06,.095,DARK],
			[-.021,.061,.099,BRONZE], [-.014,.061,.100,GOLD],
			[.011,.057,.096,STEEL], [.028,.052,.078,ink],
			[.037,.035,.044,DARK], [.042,.001,.001,LEATHER]
		], 20)

	# As mangas e calças aproveitam a topologia, pesos e poses inversas do
	# próprio modelo. Só os triângulos cobertos pelo tecido entram na cópia.
	func undergarment(actor: MeshInstance3D) -> void:
		var src := actor.mesh
		var surface_id := 0
		for i in src.get_surface_count():
			var mat := src.surface_get_material(i)
			if mat and "pele" in mat.resource_name:
				surface_id = i
				break
		var attrs := src.surface_get_arrays(surface_id)
		var verts: PackedVector3Array = attrs[Mesh.ARRAY_VERTEX]
		var normals: PackedVector3Array = attrs[Mesh.ARRAY_NORMAL]
		var indices: PackedInt32Array = attrs[Mesh.ARRAY_INDEX]
		var transform := rig.get_bone_global_rest(rig.find_bone("Hips")) * actor.skin.get_bind_pose(0)
		var out_indices := PackedInt32Array()
		var colors := PackedColorArray()
		var uvs := PackedVector2Array()
		var keep := PackedByteArray()
		for i in verts.size():
			var p := (transform * verts[i] - origin) / unit
			var covered := p.y < .584 and p.z > -.155 and (p.y < -.31 or p.z < .15)
			keep.append(1 if covered else 0)
			var arm := absf(p.x) > .22
			colors.append(STEEL if arm else ink)
			var u := absf(p.x) + p.z * .44
			uvs.append(Vector2(u,p.y) * (29.0 if arm else 22.0))
			verts[i] += normals[i] * (.003 * unit)
		for i in range(0,indices.size(),3):
			if keep[indices[i]] and keep[indices[i+1]] and keep[indices[i+2]]:
				out_indices.append(indices[i])
				out_indices.append(indices[i+1])
				out_indices.append(indices[i+2])
		if out_indices.is_empty():
			return
		attrs[Mesh.ARRAY_VERTEX] = verts
		attrs[Mesh.ARRAY_INDEX] = out_indices
		attrs[Mesh.ARRAY_COLOR] = colors
		attrs[Mesh.ARRAY_TEX_UV] = uvs
		var fabric := ArrayMesh.new()
		fabric.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, attrs)
		fabric.surface_set_material(0, mail_material())
		var mail := MeshInstance3D.new()
		mail.name = "Cota"
		mail.mesh = fabric
		mail.skin = actor.skin
		mail.skeleton = NodePath("..")
		mail.custom_aabb = actor.custom_aabb
		rig.add_child(mail)

	static var mail: StandardMaterial3D

	static func mail_material() -> StandardMaterial3D:
		if mail:
			return mail
		mail = StandardMaterial3D.new()
		mail.vertex_color_use_as_albedo = true
		mail.vertex_color_is_srgb = true
		mail.roughness = .57
		mail.metallic = .20
		var image := Image.new()
		var svg := """<svg xmlns="http://www.w3.org/2000/svg" width="64" height="64">
		<rect width="64" height="64" fill="#696969"/>
		<g stroke-width="6" fill="none">
		<path stroke="#c2c2c2" d="M-10 16 Q0 42 10 16 T30 16 T50 16 T70 16 M-20 48 Q-10 74 0 48 T20 48 T40 48 T60 48 T80 48"/>
		<path stroke="#eee" d="M-10 16 Q0 35 10 16 M30 16 Q40 35 50 16 M0 48 Q10 67 20 48 M40 48 Q50 67 60 48"/>
		</g></svg>"""
		if image.load_svg_from_string(svg) == OK:
			image.generate_mipmaps()
			mail.albedo_texture = ImageTexture.create_from_image(image)
		return mail
