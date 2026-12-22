extends RefCounted
## Local, bounded routines; use the same walk/run skeleton as combat.
static func step(game, actor: Node3D, destination: Vector3, speed: float, dt: float, home: Vector3, limit: float) -> bool:
	var delta: Vector3=(destination-actor.global_position)*Vector3(1,0,1)
	if delta.length()<0.15: return false
	var move:=delta.normalized()*minf(speed*dt,delta.length())
	var next:=actor.global_position+move
	var away: Vector3=(next-home)*Vector3(1,0,1)
	if away.length()>limit and away.length()>(actor.global_position-home).length(): return false
	if game.forest:
		var clamped: Vector3=game.forest.clamp_position(next)
		if Vector2(clamped.x-next.x,clamped.z-next.z).length()>0.05: return false
		if game.forest.river and is_finite(game.forest.river.surface_at(next)): return false
	var height: float=game.support_height(next,actor.global_position.y)
	if not is_finite(height) or absf(height-actor.global_position.y)>0.65: return false
	var start:=actor.global_position+Vector3.UP*0.68
	var finish:=Vector3(next.x,start.y,next.z)+move.normalized()*0.30
	var ray:=PhysicsRayQueryParameters3D.create(start,finish,2)
	var hit: Dictionary=game.get_world_3d().direct_space_state.intersect_ray(ray)
	if not hit.is_empty() and absf(hit.normal.y)<0.55: return false
	next.y=height
	actor.global_position=next
	actor.rotation.y=lerp_angle(actor.rotation.y,atan2(move.x,move.z),clampf(dt*10,0,1))
	return true

static func destination(home: Vector3,radius: float) -> Vector3:
	var angle:=randf()*TAU
	return home+Vector3(cos(angle),0,sin(angle))*randf_range(radius*0.35,radius)

static func activity(role: String) -> String:
	match role:
		"farmer","gather": return "Bend and pick up"
		"guard","scout","training","forge": return "Attack_Punch"
		"conversation": return "Shaking head no"
		_: return "Idle"

static func tick(game, entry: Dictionary, dt: float, hostile := false) -> void:
	var node: Node3D=entry.node
	var visual=entry.get("visual")
	if not is_instance_valid(node) or not is_instance_valid(visual): return
	var home: Vector3=entry.home
	var dist:=node.global_position.distance_to(game.hero.global_position)
	visual.animation_player.active=dist<58
	if dist>58: return
	var radius: float=entry.get("patrol_radius",5.0)
	var default_role := "villager"
	if hostile:
		var kind: String=entry.get("kind","")
		default_role="gather" if kind in ["orc","orc-female","puglin"] else ("guard" if entry.get("big",false) or kind.begins_with("skeleton") else "wander")
	var role: String=entry.get("role",default_role)
	if not hostile and entry.get("service",false) and dist<4.5:
		visual.play_clip("Idle")
		return
	entry["routine_left"]=float(entry.get("routine_left",0.0))-dt
	if entry.routine_left<=0:
		var old: String=entry.get("routine","idle")
		entry["routine"]="patrol" if old!="patrol" and radius>0.2 else "activity"
		entry.routine_left=randf_range(3.5,7.5) if entry.routine=="patrol" else randf_range(2.0,4.5)
		if entry.routine=="patrol":
			entry["routine_goal"]=destination(home,radius)
		else:
			# Nearby residents turn toward one another before a conversational gesture.
			if not hostile and role in ["villager","miller","conversation"]:
				for other in game.residents:
					if other.node==node or not is_instance_valid(other.node): continue
					var delta: Vector3=(other.node.global_position-node.global_position)*Vector3(1,0,1)
					if delta.length()<4.5 and delta.length()>0.35:
						node.rotation.y=atan2(delta.x,delta.z)
						other.node.rotation.y=atan2(-delta.x,-delta.z)
						other["routine"]="activity"
						other["routine_left"]=entry.routine_left
						if is_instance_valid(other.visual): other.visual.play_clip("Shaking head no",0.2,true)
						role="conversation"
						break
			visual.play_clip(activity(role),0.2,true)
	if entry.get("routine","")=="patrol":
		var goal: Vector3=entry.get("routine_goal",home)
		if step(game,node,goal,1.7,dt,home,radius+0.45):
			visual.play_clip("Walk",0.18)
		else:
			entry.routine_left=0.0
			visual.play_clip("Idle")
	elif not visual.animation_player.is_playing():
		visual.play_clip("Idle")
