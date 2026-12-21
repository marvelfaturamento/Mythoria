extends SceneTree
func _initialize(): call_deferred("run")
func run():
 var game=load("res://vale.tscn").instantiate()
 root.add_child(game)
 game.sex="F"
 for id in ["elfa_noturna","humano"]:
  if not root.get_node("RaceDB").model_exists(id,"F"): continue
  game.select(root.get_node("RaceDB").order.find(id))
  var h=game.hero
  var s=h.skeleton
  var b=[]
  for name in ["LeftUpperLeg","RightUpperLeg","LeftLowerLeg","RightLowerLeg","LeftFoot","RightFoot","LeftLowerArm","RightLowerArm","Hips","Head","UpperChest","Chest","Neck","LeftUpperArm","RightUpperArm","LeftToes","RightToes"]:
   b.append(s.find_bone(name))
  print(id," rest hips/knee/ankle ",s.get_bone_global_rest(b[0]).origin," ",s.get_bone_global_rest(b[2]).origin," ",s.get_bone_global_rest(b[4]).origin)
  var skin_arrays=h.model_mesh.mesh.surface_get_arrays(0)
  var vs:PackedVector3Array=skin_arrays[Mesh.ARRAY_VERTEX]
  var js:PackedInt32Array=skin_arrays[Mesh.ARRAY_BONES]
  var ws:PackedFloat32Array=skin_arrays[Mesh.ARRAY_WEIGHTS]
  var slots=js.size()/vs.size()
  var chest=s.get_bone_global_rest(b[10]).origin
  var arm=s.get_bone_global_rest(b[13]).origin
  var c=0
  var wtotal=0.0
  for i in vs.size():
   var v=vs[i]
   if absf(v.x-chest.x)>absf(arm.x-chest.x)*0.75 or v.y<chest.y-0.17 or v.y>chest.y+0.09 or v.z<chest.z+0.025: continue
   c+=1
   var w=0.0
   var sum=0.0
   for k in slots:
    var j=i*slots+k
    var bone=h.contact_binds[js[j]][0]
    var name=String(s.get_bone_name(bone))
    sum+=ws[j]
    if "Arm" in name or "Shoulder" in name: w+=ws[j]
   assert(absf(sum-1.0)<0.002)
   wtotal+=w
  print("torso arms ",wtotal/maxi(c,1))
  assert(c>0 and wtotal/c<(0.24 if id=="elfa_noturna" else 0.069))
  for state in ["Idle","Walk","Run","shared/Dance"]:
   h.play(StringName(state),0)
   var clip=h.anim.get_animation(h._names[StringName(state)])
   var rotations={}
   var positions={}
   for tr in clip.get_track_count():
    var bone=s.find_bone(String(clip.track_get_path(tr)).get_slice(":",1))
    if clip.track_get_type(tr)==Animation.TYPE_ROTATION_3D: rotations[bone]=tr
    if clip.track_get_type(tr)==Animation.TYPE_POSITION_3D: positions[bone]=tr
   var total=Vector4.ZERO
   var low=Vector4(INF,INF,INF,INF)
   var high=-low
   for i in 60:
    var p=h._clip_pose(clip,clip.length*i/60.0,rotations,positions)
    var v=Vector4(absf(p[b[2]].origin.x-p[b[3]].origin.x),absf(p[b[4]].origin.x-p[b[5]].origin.x),absf(p[b[6]].origin.x-p[b[7]].origin.x),p[b[8]].origin.y-minf(p[b[15]].origin.y,p[b[16]].origin.y))
    for k in 4:
     low[k]=minf(low[k],v[k]); high[k]=maxf(high[k],v[k])
    total+=v
   print(state," mean knee/ankle/elbow/hip-toe ",total/60," min ",low," max ",high," hip-toe range ",high.w-low.w)
   if state=="Run":
    for name in ["LeftUpperLeg","RightUpperLeg","LeftLowerLeg","RightLowerLeg"]:
     var track=rotations[s.find_bone(name)]
     var max_delta=0.0
     for k in range(1,clip.track_get_key_count(track)):
      var q:Quaternion=clip.track_get_key_value(track,k)
      var prev:Quaternion=clip.track_get_key_value(track,k-1)
      max_delta=maxf(max_delta,rad_to_deg(q.angle_to(prev)))
     print(name," max step ",max_delta)
     assert(max_delta<90.0)
    assert(high.x<0.26 and high.y<0.21)
    assert(high.w-low.w<0.15)
    assert(is_equal_approx(h.ref_speed(&"Run"),5.7))
 print("FEMALE_POSE_QUALITY_OK")
 game.free()
 quit()
