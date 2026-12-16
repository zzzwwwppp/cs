extends SceneTree
# Create a reusable Humanoid library in the rest basis of the imported armature.
const MOVES=["idle","walk","run","left","right","back","jump","air","land","duck","low_walk","turn","hit","fall","draw","inspect"]
const LENGTHS=[3.1,.64,.52,.64,.64,.64,.22,.9,.24,2.6,.58,.55,.28,.89,.32,1.6]
var sk: Skeleton3D
func _initialize():
	var obj=load("res://assets/hd/characters/deep.glb").instantiate()
	sk=obj.find_child("Skeleton3D",true,false)
	var lib=AnimationLibrary.new()
	for idx in MOVES.size():
		var a=Animation.new()
		a.length=LENGTHS[idx]
		if idx not in [6,8,12,13,14,15]:
			a.loop_mode=Animation.LOOP_LINEAR
		var tracks={}
		for j in 33:
			var f=j/32.0
			var phase=f*TAU
			var wave=sin(phase)
			var lift=sin(f*PI)
			var crouch=idx in [9,10]
			var moving=idx in [1,2,3,4,5,10]
			var run=idx==2
			var amount=clampf(f*1.32,0,1) if idx==13 else 0.0
			amount=amount*amount*(3.-2.*amount)
			var shock=lift if idx in [8,12] else 0.
			var upper=-.055-.048*int(moving)-.18*int(run)-.30*int(crouch)-.29*shock
			var low=.329*int(crouch)+(.15*lift if idx==8 else .0)
			var bob=.032*absf(wave) if moving else .004*(wave+1)
			var rot={"Hips":Vector3(-amount*1.47,0,.025*wave if moving else 0.),
				"Spine":Vector3(upper*.54,.13*wave if idx==11 else .036*wave,0),
				"Chest":Vector3(upper*.46+.014*wave,-.062*wave if moving else 0.,.2*shock),
				"Head":Vector3(-upper*.83-.026*wave-.36*lift*int(idx==15),.28*wave if idx==11 else .041*wave,0)}
			var y=-low-.013-bob-.78*amount
			for sign_ in [-1,1]:
				var side="R" if sign_>0 else "L"
				var swing=sign_*wave
				var stride=(.68 if run else .47)*swing if moving else 0.
				var knee=.86 if crouch else .12
				var thigh=knee
				var tilt=0.
				if moving:
					var bend=maxf(0,sign_*cos(phase))*(.55 if run else .41)
					knee+=bend
					thigh+=bend
					if idx in [3,4]:
						tilt=stride*(-.79 if idx==3 else .79)
					else: thigh+=stride*(-.83 if idx==5 else 1.)
				if idx in [6,7]:
					var h=(.54+.17*sign_)*(f if idx==6 else 1.)
					knee+=h*.55
					thigh+=h
				if idx==8:
					knee+=.44*lift
					thigh+=.44*lift
				rot["Thigh"+side]=Vector3(thigh+amount*.38,0,tilt)
				rot["Shin"+side]=Vector3(-2*knee-.54*amount,0,0)
				rot["Foot"+side]=Vector3(2*knee-thigh,0,-tilt)
				var gesture=lift*(.33*int(idx==15)-.62*int(idx==14))
				rot["UpperArm"+side]=Vector3(gesture-.24*int(run)-amount*1.37,.21*lift*int(idx==15),sign_*amount*.48)
				rot["Forearm"+side]=Vector3(.08*lift*int(idx==15)-amount*.49,0,.19*lift*int(idx==15))
			if j==0:
				var track=a.add_track(Animation.TYPE_POSITION_3D)
				a.track_set_path(track,"Rig/Skeleton3D:Hips")
				for part in rot:
					var nr=a.add_track(Animation.TYPE_ROTATION_3D)
					a.track_set_path(nr,"Rig/Skeleton3D:"+part)
					tracks[part]=nr
			a.position_track_insert_key(0,f*a.length,Vector3(.015*wave if moving else 0.,.923+y,.067*amount))
			for part in rot:
				var i=sk.find_bone(part)
				var rest=sk.get_bone_global_rest(i).basis
				var base=sk.get_bone_rest(i).basis
				var q=(base*rest.inverse()*Basis.from_euler(rot[part])*rest).orthonormalized().get_rotation_quaternion()
				a.rotation_track_insert_key(tracks[part],f*a.length,q)
		lib.add_animation(MOVES[idx],a)
	print("SAVED ",ResourceSaver.save(lib,"res://assets/hd/humanoid.res"))
	obj.free()
	quit()
