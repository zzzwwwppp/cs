extends SceneTree
func _initialize():
	var clips=JSON.parse_string(FileAccess.get_file_as_string(ProjectSettings.globalize_path("res://../art/combat/reactions.json")))
	var rig=load("res://scripts/combat/rig.tscn").instantiate()
	var sk=rig.find_child("Skeleton3D",true,false)
	var lib=AnimationLibrary.new()
	for key in clips:
		var anim=Animation.new()
		anim.length=.30
		for bone in clips[key]:
			var track=anim.add_track(Animation.TYPE_ROTATION_3D)
			anim.track_set_path(track,NodePath("Rig/Skeleton3D:"+bone))
			var rest=sk.get_bone_rest(sk.find_bone(bone)).basis.get_rotation_quaternion()
			for frame in clips[key][bone]:
				anim.rotation_track_insert_key(track,frame[0],rest*Quaternion(frame[2],frame[3],frame[4],frame[1]))
		lib.add_animation(key,anim)
	var code=ResourceSaver.save(lib,"res://scripts/combat/reactions.res")
	print("CONVERTED ",lib.get_animation_list(), " result ",code)
	rig.free()
	quit(code)
