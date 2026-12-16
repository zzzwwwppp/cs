extends SceneTree
const Actor=preload("res://scripts/hd_actor.gd")

func _initialize(): run.call_deferred()

func run():
	var data={}
	var lib=load("res://assets/hd/humanoid.res")
	for clip in Actor.MOVES:
		var actor=Actor.new()
		root.add_child(actor)
		actor.prop=Node3D.new()
		actor.add_child(actor.prop)
		actor.prepare(0)
		actor.play(clip)
		var sk=actor.sk
		var source=lib.get_animation(clip)
		var length=source.length
		var count=ceili(length*30.)
		var frames=[]
		actor.tree.tree_root.get_node("Pose").xfade_time=0
		for j in range(count+1):
			actor.advance(length/count if j else 0.)
			var frame={}
			for i in sk.get_bone_count():
				var pose=sk.get_bone_rest(i).affine_inverse()*sk.get_bone_pose(i)
				var q=pose.basis.get_rotation_quaternion()
				var p=pose.origin
				if absf(q.w)<.99999999 or p.length_squared()>1e-10 or i<17:
					frame[sk.get_bone_name(i)]=[p.x,p.y,p.z,q.w,q.x,q.y,q.z]
			frames.append(frame)
		data[clip]=frames
		actor.free()
	var path=ProjectSettings.globalize_path("res://../art/hd/animations/")
	DirAccess.make_dir_recursive_absolute(path)
	var file=FileAccess.open(path+"motions.json",FileAccess.WRITE)
	file.store_string(JSON.stringify(data))
	file.close()
	print("SAVED ",data.size()," motion clips")
	quit()
