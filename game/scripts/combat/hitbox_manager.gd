extends RefCounted
const Zones=preload("res://scripts/combat/zones.gd")
const ShapeSet=preload("res://scripts/combat/hitbox.gd")
var show_regions=false
var debug_nodes={}
func sample(p):
	var actor=p.rig if p is CharacterBody3D else p.get_child(0)
	if not is_instance_valid(actor) or not actor.get("sk"):return null
	if not p.has_meta("anatomy"):p.set_meta("anatomy",ShapeSet.new())
	var body=p.get_meta("anatomy")
	body.update(p.global_transform,actor.sk)
	return body
func trace(g,attacker,start:Vector3,dir:Vector3,length:float):
	# Terrain is the sole physics layer used here. Neither movement nor training colliders block the ray.
	var ray=PhysicsRayQueryParameters3D.create(start,start+dir*length,1)
	var hit=g.get_world_3d().direct_space_state.intersect_ray(ray)
	if hit:length=start.distance_to(hit.position)
	var actors=g.players.values()
	if g.solo and not g.squad.offline:actors.append_array(g.arena.targets)
	for target in actors:
		if target==attacker:continue
		if target is CharacterBody3D:
			if target.hp<=0 or target.uid in g.contest.observers:continue
		elif not target.visible:continue
		var center=target.global_position+Vector3.UP*.95
		var foot=start+dir*clampf((center-start).dot(dir),0.,length)
		if center.distance_squared_to(foot)>1.8:continue
		var body=sample(target)
		if not body:continue
		var candidate=body.nearest(start,dir,length)
		if candidate:
			hit=candidate
			hit.collider=target
			length=hit.distance
	return hit
func clear():
	show_regions=false
	for pieces in debug_nodes.values():
		for n in pieces:
			if is_instance_valid(n):n.queue_free()
	debug_nodes.clear()
func debug(g):
	if not show_regions or not OS.has_feature("editor"):return
	for p in g.arena.targets+g.players.values():
		if p==g.me:continue
		if not debug_nodes.has(p):
			var list=[]
			for i in 15:
				var mesh=MeshInstance3D.new()
				mesh.mesh=SphereMesh.new()
				mesh.mesh.radius=1.
				mesh.mesh.height=2.
				mesh.mesh.radial_segments=20
				mesh.mesh.rings=10
				var mat=StandardMaterial3D.new()
				mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
				mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
				mat.no_depth_test=true
				mat.albedo_color=Color(Color(Zones.COLORS[i]),.63)
				mesh.material_override=mat
				mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				g.add_child(mesh)
				list.append(mesh)
			debug_nodes[p]=list
		var body=sample(p)
		for i in 15:
			var node=debug_nodes[p][i]
			node.visible=p.visible and (not p is CharacterBody3D or p.hp>0) and body!=null and p.position.distance_squared_to(g.me.position)<225.
			if node.visible:node.global_transform=body.frames[i]
