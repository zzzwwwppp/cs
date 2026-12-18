extends SceneTree
func _initialize():run.call_deferred()
func run():
	var a=load("res://scripts/hd_actor.gd").new()
	var b=a.get_script().new()
	var bad=0
	for node in [a,b]:
		root.add_child(node)
		node.prepare(0,true)
		node.prop=Node3D.new()
		node.add_child(node.prop)
	for pose in ["walk","run","jump","duck"]:
		for node in [a,b]:
			node.play(pose)
			node.advance(.18)
		for clip in a.SHOCK.get_animation_list():
			a.tree.set("parameters/Reaction/transition_request",str(clip))
			a.strength=1.
			a.shock_time=.3
			for i in 5:
				for node in [a,b]:node.advance(1./60)
			var delta=0.
			for i in a.sk.get_bone_count():
				var diff=a.sk.get_bone_pose_rotation(i).angle_to(b.sk.get_bone_pose_rotation(i))
				if a.sk.get_bone_name(i)=="Hips" and diff>.002:bad+=1
				delta=maxf(delta,diff)
			if delta<.035 or delta>.36:print("FAIL ",pose,clip,delta);bad+=1
			for i in 17:
				for node in [a,b]:node.advance(1./60)
			for i in a.sk.get_bone_count():
				if a.sk.get_bone_pose_rotation(i).angle_to(b.sk.get_bone_pose_rotation(i))>.003:bad+=1
	for i in 60:
		a.react({"zone":i%15,"absorbed":0,"loss":35,"side":1})
		a.advance(.016)
	if a.action!="duck":bad+=1
	a.free()
	b.free()
	print("BLEND 10 actions x 4 poses, 60 successive events ERRORS ",bad)
	quit(int(bad>0))
