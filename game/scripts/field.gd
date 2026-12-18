extends Node3D
# Only the room owner advances game effects. Clients render replicated field entries.
const DB = preload("res://scripts/catalog.gd")
const AIR = 0
const ZONE = 1
const DROP = 2
var game
var entries := {}
var visuals := {}
var serial := 0
var sync_time := 0.0
var clock := 0.0

func reset() -> void:
	for node in visuals.values(): node.queue_free()
	visuals.clear()
	entries.clear()

func share(id: int) -> void:
	for key in entries:
		put.rpc_id(id,key,entries[key])

func add(id: int, pos: Vector3, velocity: Vector3, life: float, owner: int, phase: int, count:=0,spares:=0) -> void:
	if entries.size()>=56:
		remove(entries.keys()[0])
	serial+=1
	var entry := {"id":id,"pos":pos,"velocity":velocity,"life":life,"owner":owner,"phase":phase,"spares":spares,"count":count,"pulse":0.0}
	put(serial,entry)
	if not game.solo: put.rpc(serial,entry)

@rpc("authority","call_remote","reliable")
func put(key: int, entry: Dictionary) -> void:
	entries[key] = entry
	var node := Node3D.new()
	add_child(node)
	node.position = entry.pos
	visuals[key] = node
	if entry.phase!=ZONE:
		var model := DB.item(entry.id).make_model("drop" if entry.phase==DROP else "third")
		node.add_child(model)
		if entry.phase==DROP:
			model.rotation = Vector3(0,.62,.18)
			model.position.z = DB.item(entry.id).reach*.35
		else:
			model.scale = Vector3.ONE*1.22
	else:
		make_zone(node,entry.id,key)
		game.sound.emit_at("pulse"+str(entry.id),entry.pos,-3.)
		if game.has_method("impact"):
			game.impact(entry.pos,DB.item(entry.id).accent)

func make_zone(node: Node3D, id: int, seed_id: int) -> void:
	var sphere := SphereMesh.new()
	sphere.radial_segments = 9
	sphere.rings = 5
	sphere.radius = 1
	sphere.height = 2
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.vertex_color_use_as_albedo = true
	sphere.material = mat
	var dots := MultiMesh.new()
	dots.transform_format = MultiMesh.TRANSFORM_3D
	dots.use_colors = true
	dots.mesh = sphere
	dots.instance_count = 16 if id!=DB.SMOKE and game.options.quality==0 else 30
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_id
	var spec := DB.item(id)
	for i in dots.instance_count:
		var angle := TAU*i/dots.instance_count
		var distance := spec.radius*rng.randf_range(.41,.93)
		var at := Vector3(sin(angle),0,cos(angle))
		var size := Vector3(.105,.105,.105)
		var tint := spec.accent
		if id==DB.SMOKE:
			at = at*distance*.67 + Vector3.UP*rng.randf_range(.12,1.5)
			size = Vector3.ONE*rng.randf_range(1.35,1.96)
			tint = Color("94a5b6").lightened(rng.randf_range(.01,.22))
		elif id==DB.HEAT:
			at = at*distance
			size = Vector3(.23,rng.randf_range(.19,.87),.23)
			tint = tint.lerp(Color.GOLD,rng.randf())
		else:
			at = at*(1.4 if id==DB.DECOY else 2.4)
			at.y = rng.randf_range(.04,.7)
		dots.set_instance_transform(i,Transform3D(Basis.from_scale(size),at))
		dots.set_instance_color(i,tint)
	var mesh := MultiMeshInstance3D.new()
	mesh.multimesh = dots
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.add_child(mesh)

func remove(key: int) -> void:
	erase(key)
	if not game.solo: erase.rpc(key)

@rpc("authority","call_remote","reliable")
func erase(key: int) -> void:
	if not entries.has(key): return
	visuals[key].queue_free()
	visuals.erase(key)
	entries.erase(key)

func trace(a: Vector3,b: Vector3) -> Dictionary:
	return get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a,b,1))

func nearest(p) -> int:
	var best := 2.5
	var result := -1
	for key in entries:
		var e: Dictionary = entries[key]
		if e.phase!=DROP: continue
		var dist: float = p.eye().distance_to(e.pos)
		if dist<best and trace(p.eye(),e.pos).is_empty():
			result = key
			best = dist
	return result

func toss(p) -> void:
	add(p.slot,p.eye(),p.look_direction()*13.0+Vector3.UP*3.2,2.25,p.uid,AIR)

func drop(p,id=-1) -> bool:
	if id<0:id=p.slot
	var dest: Vector3 = p.position+Vector3.UP*.65-p.transform.basis.z*1.28
	if trace(p.eye(),dest): dest = p.position+Vector3.UP*.52
	var ground := trace(dest,dest+Vector3.DOWN*10)
	if not ground: return false
	add(id,ground.position+Vector3.UP*.35,Vector3.ZERO,38,p.uid,DROP,p.ammo[id],p.spares[id])
	return true

func affect(e: Dictionary) -> void:
	var owner = game.players.get(e.owner)
	if not owner or e.id in [DB.SMOKE,DB.DECOY]: return
	var spec := DB.item(e.id)
	var targets: Array = game.players.values()
	if game.solo: targets += game.arena.targets
	for p in targets:
		if game.victor>=0: return
		var pilot: bool = p is CharacterBody3D
		if pilot and (p.hp<=0 or not game.contest.opponent(p,owner) and not game.contest.cfg.friendly and e.id!=DB.FLASH): continue
		if not pilot and not p.visible: continue
		var dest: Vector3 = p.eye() if pilot else p.position+Vector3.UP
		if dest.distance_to(e.pos)>spec.radius or trace(e.pos,dest): continue
		if e.id==DB.FLASH:
			if pilot:
				var factor := 1.0 if p.look_direction().dot(dest.direction_to(e.pos))>.15 else .36
				if p.mine: blind(spec.duration*factor)
				elif game.squad.brains.has(p.uid):game.squad.brains[p.uid].blind=spec.duration*factor
				else: blind.rpc_id(p.uid,spec.duration*factor)
		else:
			game.damage(owner,p,spec.power,-1,dest,e.id)

@rpc("authority","call_remote","reliable")
func blind(duration: float) -> void:
	game.ui.glare = duration

func tick(dt: float) -> void:
	sync_time-=dt
	var poses := {}
	for key in entries.keys():
		if not entries.has(key): continue
		var e: Dictionary = entries[key]
		e.life-=dt
		if e.phase==AIR:
			e.velocity+=Vector3.DOWN*16*dt
			var next: Vector3 = e.pos+e.velocity*dt
			var hit := trace(e.pos,next)
			if hit or e.life<=0:
				var pos: Vector3 = hit.position+hit.normal*.13 if hit else e.pos
				remove(key)
				add(e.id,pos,Vector3.ZERO,DB.item(e.id).duration,e.owner,ZONE)
				affect(entries[serial])
				if entries.has(serial): entries[serial].pulse=.75
			else:
				e.pos=next
				if sync_time<=0: poses[key]=next
		elif e.life<=0:
			remove(key)
		elif e.phase==ZONE and e.id==DB.HEAT:
			e.pulse-=dt
			if e.pulse<=0:
				e.pulse=.75
				affect(e)
	if sync_time<=0:
		sync_time=.066
		if poses and not game.solo: update_air.rpc(poses)

@rpc("authority","call_remote","unreliable_ordered",3)
func update_air(poses: Dictionary) -> void:
	for k in poses:
		if entries.has(k): entries[k].pos=poses[k]

func _process(dt: float) -> void:
	clock+=dt
	for k in entries:
		var e: Dictionary = entries[k]
		var v: Node3D = visuals[k]
		if e.phase==AIR:
			v.position = v.position.lerp(e.pos,minf(1,dt*32))
			v.rotate_x(dt*7)
		elif e.phase==DROP:
			v.position.y=e.pos.y+sin(clock*2.7+k)*.048
			v.rotation.y+=dt*.56
		else:
			v.rotation.y+=dt*(.09 if e.id==DB.SMOKE else 1.1)
			v.scale.y=1+.095*sin(clock*6+k)
			if not game.server: e.life-=dt
			if e.id==DB.DECOY:
				e.pulse-=dt
				if e.pulse<=0:
					e.pulse=.42
					if game.me:
						game.sound.weapon(DB.item(DB.AR47),"fire",v.position,-2.)
