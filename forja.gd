extends RefCounted
var atlas
var steel
var gold
var cloth
var parts=[]
func _init(art):
	atlas=art
	steel=StandardMaterial3D.new()
	steel.albedo_texture=atlas
	steel.albedo_color=Color("f4f1ff")
	steel.roughness=.46
	steel.metallic=.24
	steel.cull_mode=BaseMaterial3D.CULL_DISABLED
	steel.emission_enabled=true
	steel.emission_texture=atlas
	steel.emission=Color("ab9983")
	steel.emission_energy_multiplier=.17
	gold=StandardMaterial3D.new()
	gold.albedo_color=Color("d09851")
	gold.metallic=.62
	gold.roughness=.29
	gold.cull_mode=BaseMaterial3D.CULL_DISABLED
	cloth=steel.duplicate()
	cloth.metallic=.02
	cloth.roughness=.84

func add_mesh(node,s,mat):
	s.generate_normals()
	var mesh=MeshInstance3D.new()
	node.add_child(mesh)
	mesh.mesh=s.commit()
	mesh.material_override=mat
	parts.append(mesh)
	return mesh

func quads(st,i,j,w):
	var a=(i-1)*(w+1)+j
	for k in [a,a+1,a+w+1,a+1,a+w+2,a+w+1]: st.add_index(k)

func rim(node,path,r):
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(path.size()):
		var axis=(path[mini(i+1,path.size()-1)]-path[maxi(i-1,0)]).normalized()
		var normal=axis.cross(Vector3.UP if absf(axis.y)<.92 else Vector3.FORWARD).normalized()
		for j in range(9):
			st.add_vertex(path[i]+normal.rotated(axis,-j*TAU/8.0)*r)
			if i and j<8: quads(st,i,j,8)
	add_mesh(node,st,gold)

# Cross sections from bottom to top: height, radii, depth offset, centre point drop.
func forge(node,rows,region,mirror=1.0,span=PI,material=null,trim=.005):
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var count=6*(rows.size()-1)
	var edges=[[],[],[],[]]
	for i in range(count+1):
		var f=i/float(count)
		var k=mini(i/6,rows.size()-2)
		var v=i/6.0-k
		var q=[]
		for j in range(5):
			q.append(cubic_interpolate(rows[k][j],rows[k+1][j],rows[maxi(k-1,0)][j],rows[mini(k+2,rows.size()-1)][j],v))
		for j in range(65):
			var t=j/64.0
			var ang=(2*t-1)*span
			var depth=cos(ang)
			var x=sin(ang)
			var p=Vector3(q[1]*x,q[0]-q[4]*pow(maxf(depth,0),6.0),q[3]-q[2]*depth)
			var u=.5+.5*x*mirror
			var uv=Vector2(region[0]+region[2]*u,region[1]+region[3]*(1.0-f))
			st.set_uv(uv/Vector2(1672,941))
			st.add_vertex(p)
			if i and j<64: quads(st,i,j,64)
			if i==0: edges[0].append(p)
			if i==count: edges[1].append(p)
			if j==0: edges[2].append(p)
			if j==64: edges[3].append(p)
	add_mesh(node,st,material if material else steel)
	if trim>0:
		for j in range(4 if span<3.14 else 2): rim(node,edges[j],trim)

func equip(actor,body):
	forge(body,[[.139,.202,.154,0,.008],[.241,.209,.158,0,.038],[.366,.264,.199,0,.031],[.487,.302,.214,-.005,.012],[.553,.293,.196,0,.008],[.627,.191,.162,.006,.047]],[817,168,106,96])
	forge(body,[[.041,.229,.178,0,.03],[.089,.225,.172,0,.017],[.154,.214,.163,0,.011]],[819,261,101,28],1,PI,cloth,.003)
	forge(body,[[.559,.204,.171,-.006,.054],[.611,.253,.182,0,.058],[.674,.151,.151,.014,.031]],[808,141,84,24],1,PI,cloth,.003)
	for x in [-1,1]:
		var leg=actor.get_node("Leg"+str(x))
		var calf=leg.get_node("Knee")
		var arm=body.get_node("Arm"+str(x))
		var wrist=arm.get_node("Elbow")
		var shoulder=Node3D.new()
		arm.add_child(shoulder)
		shoulder.rotation.z=-x*.36
		shoulder.position=Vector3(x*.019,0,0)
		forge(shoulder,[[-.125,.14,.148,0,.039],[-.074,.141,.156,0,.014],[.005,.157,.174,0,.026],[.066,.159,.165,0,.008],[.137,.111,.139,0,.022],[.164,.018,.038,0,.0]],[742,128,65,76],-x)
		forge(wrist,[[-.294,.072,.078,0,.028],[-.192,.086,.093,0,.019],[-.125,.103,.112,0,.039],[-.064,.124,.121,0,.026],[.013,.099,.104,0,-.069]],[710,262,52,88],-x)
		var tasset=Node3D.new()
		leg.add_child(tasset)
		tasset.position=Vector3(x*.041,.025,-.014)
		tasset.rotation.y=-x*.41
		forge(tasset,[[-.224,.139,.161,0,.048],[-.146,.144,.169,0,.013],[-.031,.135,.161,0,.008],[.042,.101,.139,0,0]],[790,308,57,95],-x,1.82)
		forge(calf,[[-.387,.078,.09,0,.02],[-.312,.076,.088,0,.023],[-.156,.108,.112,.005,.018],[-.09,.118,.14,0,.035],[.008,.113,.141,0,.019],[.066,.092,.127,0,-.072]],[763,461,62,152],-x)
		forge(calf.get_node("Foot"),[[-.115,.108,.182,-.058,0],[-.066,.103,.176,-.054,.009],[-.011,.086,.119,-.013,.02],[.019,.082,.09,0,.005]],[745,619,79,67],-x,PI,steel,.004)
	var panel=body.get_node("Sash")
	forge(panel,[[-.521,.001,.006,-.099,0],[-.44,.113,.019,-.093,0],[-.281,.118,.022,-.072,0],[-.13,.115,.021,-.06,0],[.016,.096,.024,-.028,0]],[862,318,46,163],1,PI,cloth,.004)

