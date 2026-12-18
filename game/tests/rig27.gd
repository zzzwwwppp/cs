extends SceneTree
func _initialize():run.call_deferred()
func run():
	var base
	var errors=0
	for name_ in ["deep","frost","sand","shade"]:
		var obj=load("res://assets/hd/characters/"+name_+".glb").instantiate()
		root.add_child(obj)
		var sk=obj.find_child("Skeleton3D",true,false)
		print(name_, " ",obj.get_path_to(sk)," ", sk.global_transform," ",sk.get_bone_count())
		if base:
			for i in sk.get_bone_count():
				if base.get_bone_name(i)!=sk.get_bone_name(i) or not sk.get_bone_rest(i).is_equal_approx(base.get_bone_rest(i)):
					push_error("rest differs "+str(i))
					errors+=1
			obj.queue_free()
			continue
		base=sk
		for i in sk.get_bone_count():
			var t=sk.get_bone_global_rest(i)
			print(i," ",sk.get_bone_name(i)," ", t.origin," Y ",t.basis.y)
		for child in sk.get_children():sk.remove_child(child);child.free()
		var scene=PackedScene.new()
		if scene.pack(obj)!=OK or ResourceSaver.save(scene,"res://scripts/combat/rig.tscn")!=OK:quit(2);return
	var lib=load("res://assets/hd/humanoid.res")
	var a=lib.get_animation("idle")
	print(a.track_get_path(0))
	for i in a.get_track_count():
		if ":Head" in str(a.track_get_path(i)):print(a.track_get_path(i)," ",a.track_get_type(i)," ",a.track_get_key_value(i,0))
	quit(errors)
