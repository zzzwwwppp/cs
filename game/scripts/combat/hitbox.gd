extends RefCounted
# Ellipsoids in joint space. All four outfits share the same 47-bone rest rig.
# Each row is bone, offset along bone, radii across / along / depth.
const SHAPES=[
	["Head",.087,.148,.177,.157],
	["Chest",.104,.226,.205,.156],
	["Spine",-.026,.188,.195,.149],
	["UpperArmL",.137,.084,.185,.086],["UpperArmR",.137,.084,.185,.086],
	["ForearmL",.144,.075,.175,.072],["ForearmR",.144,.075,.175,.072],
	["HandL",.052,.063,.103,.059],["HandR",.052,.063,.103,.059],
	["ThighL",.21,.103,.253,.111],["ThighR",.21,.103,.253,.111],
	["ShinL",.198,.08,.236,.087],["ShinR",.198,.08,.236,.087],
	["FootL",.064,.088,.169,.083],["FootR",.064,.088,.169,.083]]
var joints=PackedInt32Array()
var bones:Array[Transform3D]=[]
var frames:Array[Transform3D]=[]
var inverse:Array[Basis]=[]
func _init():
	for row in SHAPES:
		bones.append(Transform3D(Basis.from_scale(Vector3(row[2],row[3],row[4])),Vector3(0,row[1],0)))
		frames.append(Transform3D.IDENTITY)
		inverse.append(Basis.IDENTITY)
func bind(sk):
	for spec in SHAPES:
		var id=sk.find_bone(spec[0])
		assert(id>=0)
		joints.append(id)
func update(root:Transform3D,sk:Skeleton3D):
	if joints.is_empty():bind(sk)
	for i in 15:
		var bone=sk.get_bone_global_pose(joints[i])
		var world=root*bone*bones[i]
		frames[i]=world
		inverse[i]=world.basis.inverse()
# Solve in unit sphere space, keeping t in world metres. Origin inside counts once.
func entry(i:int,origin:Vector3,direction:Vector3)->float:
	var delta=inverse[i]*(origin-frames[i].origin)
	var c=delta.length_squared()-1.
	if c<=0.:return 0.
	var v=inverse[i]*direction
	var b=delta.dot(v)
	if b>=0.:return INF
	var a=v.length_squared()
	var h=b*b-a*c
	return c/(-b+sqrt(h)) if h>=0. else INF
func nearest(start:Vector3,dir:Vector3,max_range:float):
	var index=-1
	for i in 15:
		var t=entry(i,start,dir)
		if t<max_range:
			index=i
			max_range=t
	if index<0:return {}
	var at=start+dir*max_range
	var normal=(inverse[index].transposed()*(inverse[index]*(at-frames[index].origin))).normalized()
	return {"zone":index,"distance":max_range,"position":at,"normal":normal}
