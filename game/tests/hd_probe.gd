extends SceneTree
const DB=preload("res://scripts/catalog.gd")
const Actor=preload("res://scripts/hd_actor.gd")
var failures=0
var checked=0
func _initialize():
	run.call_deferred()
func check(ok,desc):
	checked+=1
	if not ok:
		failures+=1
		if failures<20: print("FAIL ",desc)
func run():
	var layouts={}
	for id in 21:
		var obj
		var key
		if id<4:
			obj=Actor.new()
			root.add_child(obj)
			obj.prepare(id)
			key=Actor.KEYS[id]
		elif id<6:
			key=["black","umber"][id-4]
			obj=load("res://assets/hd/arms/"+key+".glb").instantiate()
			root.add_child(obj)
		else:
			key="p%02d"%(id-6)
			obj=DB.item(id-6).make_model("preview")
			root.add_child(obj)
			for view in ["first","third","drop"]:
				var alt=DB.item(id-6).make_model(view)
				check(alt.has_meta("hd") and alt.get_child(0).material_override==null,key+view)
				check(alt.get_child_count()==(2 if view=="first" else 1),view)
				alt.free()
		for mesh in obj.find_children("*","MeshInstance3D",true,false):
			var mat=mesh.get_active_material(0)
			check(mesh.material_override==null and mat is StandardMaterial3D,key+" material")
			check(mat.normal_enabled and mat.ao_enabled and mat.roughness_texture==mat.ao_texture and mat.metallic_texture==mat.ao_texture,key+" ORM")
			for tex in [mat.albedo_texture,mat.normal_texture,mat.ao_texture]:
				check(tex!=null and tex.get_width()==2048 and tex.get_height()==2048 and tex.resource_path.contains(key+"_"),key+" texture")
			var arrays=mesh.mesh.surface_get_arrays(0)
			check(arrays[Mesh.ARRAY_TEX_UV].size()==arrays[Mesh.ARRAY_VERTEX].size(),key+" uv count")
			var uv=arrays[Mesh.ARRAY_TEX_UV]
			layouts[hash(uv)]=key
			for t in uv:check(t.is_finite() and t.x>=0 and t.y>=0 and t.x<=1.001 and t.y<=1.001,key+" uv bounds")
			if id<6:
				var weights=arrays[Mesh.ARRAY_WEIGHTS]
				for j in range(0,weights.size(),4):
					check(absf(weights[j]+weights[j+1]+weights[j+2]+weights[j+3]-1)<.001,key+" skin weights")
		if id<4:
			var sk=obj.sk
			check(sk.get_bone_count()==47,"skeleton count")
			for anim in Actor.MOVES:
				obj.play(anim)
				for f in 24:
					obj.advance(1./24)
					for b in sk.get_bone_count():
						var pose=sk.get_bone_global_pose(b)
						check(pose.is_finite() and absf(pose.basis.determinant()-1.)<.002,key+" "+anim+" "+sk.get_bone_name(b))
				check(obj.tree.get("parameters/Pose/current_state")==anim,anim+" transition")
			print(key," animations tested")
		obj.free()
	check(layouts.size()==21,"distinct UVs")
	print("CHECKED ",checked," LAYOUTS ",layouts.size()," ERRORS ",failures)
	quit(failures)
