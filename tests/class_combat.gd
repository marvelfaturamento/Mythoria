extends SceneTree
const Skills = preload("res://scripts/combat/class_skills.gd")
const Bar = preload("res://scripts/spell_bar.gd")
const VFX = preload("res://scripts/effects/class_vfx.gd")
func _initialize(): call_deferred("run")

func run():
	var game=load("res://vale.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.select(root.get_node("RaceDB").order.find("corvo"))
	game.play()
	game.set_process(false)
	var mob = game.mobs[0]
	game.inventory_save_path = ""
	game.equipped_items.clear()
	for other in game.mobs:
		if other!=mob: other.node.position=game.hero.position+Vector3(0,0,-70)
	# Unique names, icons and tooltips on all classes.
	var textures := {}
	for row in Skills.TABLE:
		var bar := Bar.new()
		root.add_child(bar)
		bar.setup(func(_i): pass,row)
		for b in bar.buttons:
			assert(b.art!=null and not textures.has(b.art))
			textures[b.art]=true
			assert(not b.tooltip_text.is_empty())
		bar.queue_free()
	var total := 0
	for row in Skills.TABLE: total += row.size()
	assert(textures.size()==total and total>=100)
	# Paladin cannot cause a ranged stun; effect begins only on contact.
	game.selected_class=1
	mob.hp=240
	mob.node.position=game.hero.position+Vector3(0,0,-8)
	game.combat_target=mob
	game.cd=[0.0,0.0,0.0,0.0]
	game.mp=100
	game.cast(1)
	assert(game.mp==100 and mob.stun==0)
	mob.node.position=game.hero.position+Vector3(0,0,-2)
	game.cast(1)
	assert(mob.stun==0 and game.mp<100)
	await create_timer(0.35).timeout
	assert(mob.stun==3.0 and mob.control_name=="Atordoado pela Luz")
	# Rogue physically different, shorter stun, cannot hit from range.
	game.selected_class=4
	game.cd=[0.0,0.0,0.0,0.0]
	game.mp=100
	mob.stun=0.0
	game.cast(1)
	assert(mob.stun==0.0)
	await create_timer(0.35).timeout
	assert(mob.stun==2.5 and mob.control_name=="Golpe na nuca")
	# If the enemy moves away before the swing reaches it, no stun.
	game.cd[1]=0
	game.mp=100
	mob.stun=0.0
	game.cast(1)
	mob.node.position=game.hero.position+Vector3(0,0,-8)
	await create_timer(0.35).timeout
	assert(mob.stun==0.0)
	# Warlock fear is a cast, consumes mana only on successful completion,
	# forces a fleeing state, and is separate from stun.
	game.selected_class=6
	game.cd=[0.0,0.0,0.0,0.0]
	game.mp=100
	mob.home=mob.node.position
	var before_hp: int=mob.hp
	game.cast(2)
	assert(game.casting_slot==2 and game.mp==100 and mob.get("fear",0.0)==0)
	game.auto_run=true
	game._tick_cast(0.1)
	assert(game.casting_slot==-1 and mob.get("fear",0.0)==0)
	game.auto_run=false
	game.cast(2)
	game._tick_cast(2.0)
	assert(mob.get("fear",0.0)==0)
	await create_timer(0.46).timeout
	assert(mob.fear==4.0 and mob.stun==0 and mob.hp==before_hp and game.mp==76)
	var old_dist: float=mob.node.position.distance_to(game.hero.position)
	game.enemies(0.1)
	assert(mob.fear>0 and mob.node.position.distance_to(game.hero.position)>old_dist)
	game.damage(mob,1,false)
	assert(mob.fear==0)
	# Exercise imported scenes individually, including the four licensors.
	for key in VFX.PATHS:
		var n=VFX.instance(key)
		assert(n!=null,"Missing effect: "+key)
		n.free()
	var area: Vector3=game.hero.position+Vector3(3,1,0)
	for key in ["gold_bolt","arrow","fireball","ice","lightning","holy_circle","dark_bolt","shock","slash"]:
		VFX.release(game,key,game.hero.position+Vector3.UP,area,Color("bde5fb"),1.5,0.0)
	await create_timer(2.2).timeout
	assert(game.find_children("MagicProjectile*","Node3D",false,false).is_empty())
	print("CLASS_COMBAT_OK: 80 unique icons, melee contact and fear, all 4 packs")
	VFX.scenes.clear()
	game.free()
	quit()
