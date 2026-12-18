extends Node3D
const Surface=preload("res://assets/hd/materials/surface.gd")
const MOVES=["idle","walk","run","left","right","back","jump","air","land","duck","low_walk","turn","hit","fall","draw","inspect"]
const KEYS=["deep","frost","sand","shade"]
const LABELS=["深蓝","寒锋","赤沙","暗影"]
static var models={}
var sk: Skeleton3D
var tree: AnimationTree
var action=""
var clock=0.
var memory=100
var transient=0.
var airborne=false
var prop: Node3D
var head_angle=0.
var upper_pitch=0.
var tool_roll=0.
var rest_arms=false
var stride_phase=0.
var stride_direction=Vector3.FORWARD
var gait_mix=0.
var move_speed=-1.
var celebrate=0.
var twist=0.
var sector=0
var look_mix=0.

const SHOCK=preload("res://scripts/combat/reactions.res")
var shock_time=0.
var strength=0.
var reaction=""
func react(e):
	var clip="body"
	var part=e.zone
	if part==0:clip="visor" if e.absorbed else "head"
	elif e.absorbed:clip="guard"
	elif part>=9:clip="legL" if part%2 else "legR"
	elif part>=3:clip="armL" if part%2 else "armR"
	elif e.side!=0:clip="sideL" if e.side<0 else "sideR"
	reaction=clip
	tree.set("parameters/Reaction/transition_request",clip)
	strength=clampf(.37+(e.loss+e.absorbed)*.011,.42,1.)
	shock_time=.30

func layer(graph):
	var select=AnimationNodeTransition.new()
	select.allow_transition_to_self=true
	select.xfade_time=.028
	var clips=SHOCK.get_animation_list()
	select.input_count=clips.size()
	graph.add_node("Reaction",select,Vector2(238,310))
	for i in clips.size():
		var clip=clips[i]
		select.set_input_name(i,clip)
		select.set_input_reset(i,true)
		var anim=AnimationNodeAnimation.new()
		anim.animation="shock/"+clip
		graph.add_node("rx_"+clip,anim,Vector2(-150,2300+120*i))
		graph.connect_node("Reaction",i,"rx_"+clip)
	var add=AnimationNodeAdd2.new()
	add.filter_enabled=true
	for bone in ["Spine","Chest","Neck","Head","UpperArmL","UpperArmR","ForearmL","ForearmR","ThighL","ThighR","ShinL","ShinR"]:
		add.set_filter_path(NodePath("Rig/Skeleton3D:"+bone),true)
	graph.add_node("Impulse",add,Vector2(660,70))
	graph.connect_node("Impulse",0,"Rate")
	graph.connect_node("Impulse",1,"Reaction")
	graph.connect_node("output",0,"Impulse")

const BARE=preload("res://scripts/combat/rig.tscn")
func prepare(id: int,bare=false):
	if not bare and not models.has(id):models[id]=load("res://assets/hd/characters/"+KEYS[id]+".glb")
	var model=BARE.instantiate() if bare else models[id].instantiate()
	# Preserve the exported skeleton path for the shared animation library.
	add_child(model)
	if not bare:Surface.finish(model)
	sk=model.find_child("Skeleton3D",true,false)
	var ap=AnimationPlayer.new()
	model.add_child(ap)
	ap.add_animation_library("",load("res://assets/hd/humanoid.res"))
	ap.add_animation_library("shock",SHOCK)
	tree=AnimationTree.new()
	model.add_child(tree)
	tree.anim_player=tree.get_path_to(ap)
	var graph=AnimationNodeBlendTree.new()
	var blend=AnimationNodeTransition.new()
	blend.input_count=MOVES.size()
	blend.xfade_time=.135
	graph.add_node("Pose",blend,Vector2(240,0))
	graph.add_node("Rate",AnimationNodeTimeScale.new(),Vector2(460,0))
	for j in MOVES.size():
		blend.set_input_name(j,MOVES[j])
		blend.set_input_reset(j,true)
		var anim=AnimationNodeAnimation.new()
		anim.animation=MOVES[j]
		graph.add_node(MOVES[j],anim,Vector2(-160,135*j))
		graph.connect_node("Pose",j,MOVES[j])
	graph.connect_node("Rate",0,"Pose")
	layer(graph)
	tree.tree_root=graph
	tree.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	tree.active=true
	play("idle")
	advance(0.)

func play(next: String,rate:=1.) -> void:
	if action!=next:
		action=next
		clock=0.
		tree.set("parameters/Pose/transition_request",next)
	tree.set("parameters/Rate/scale",rate)

func advance(dt: float) -> void:
	clock+=dt
	if shock_time>0.:
		shock_time=maxf(0.,shock_time-dt)
		tree.set("parameters/Impulse/add_amount",strength*smoothstep(0.,.065,shock_time))
	tree.advance(dt)
	plant(dt)
	if rest_arms or not prop:relax(dt)
	if celebrate>0.:
		# Raise the free hand during the team celebration, leaving the other hand attached.
		var shoulder=sk.find_bone("UpperArmL")
		var fore=sk.find_bone("ForearmL")
		var hand=sk.find_bone("HandL")
		for pair in [[shoulder,fore,Vector3(-.7,.6,-.27)],[fore,hand,Vector3(.07,.93,-.31)]]:
			var limb=sk.get_bone_global_pose(pair[0])
			var dir=limb.origin.direction_to(sk.get_bone_global_pose(pair[1]).origin)
			limb.basis=Basis(Quaternion.IDENTITY.slerp(Quaternion(dir,pair[2].normalized()),celebrate))*limb.basis
			orient(pair[0],limb)
	if head_angle or twist:
		var i=sk.find_bone("Head")
		sk.set_bone_pose_rotation(i,sk.get_bone_pose_rotation(i)*Quaternion(Vector3.UP,twist)*Quaternion(Vector3.RIGHT,head_angle*.55))
	if prop:
		if absf(upper_pitch)+absf(tool_roll)>.0001:
			for part in ["UpperArmL","UpperArmR"]:
				var bone=sk.find_bone(part)
				var pose=sk.get_bone_global_pose(bone)
				pose.basis=Basis.from_euler(Vector3(upper_pitch,0,tool_roll))*pose.basis
				orient(bone,pose)
		var index=sk.find_bone("HandR")
		var delta=sk.get_bone_global_pose(index)*sk.get_bone_global_rest(index).affine_inverse()
		prop.transform=delta*Transform3D(Basis(Vector3.UP,.42).scaled(Vector3.ONE*.83),Vector3(.055,1.265,-.366))

func step(p,dt: float,travel: Vector3,turn: float) -> void:
	var next="idle"
	twist=lerpf(twist,clampf(turn,-.45,.45),1.-exp(-13.*dt))
	celebrate=move_toward(celebrate,1. if p.victory and p.hp>0 else 0.,dt*3.6)
	var rate=1.
	transient=maxf(0,transient-dt)
	head_angle=lerpf(head_angle,p.pitch,1.-exp(-11.*dt))
	var reload_pose=sin(PI*clampf(p.reload_left/p.spec.load_time,0,1))
	var use_pose=sin(PI*clampf(p.use_time/.48,0,1))
	var lift=clampf(p.pitch*.6,-.59,.66)+.27*int(p.aim>0)-.36*reload_pose+.53*use_pose
	upper_pitch=lerpf(upper_pitch,lift if p.hp>0 else 0.,1.-exp(-14.*dt))
	tool_roll=lerpf(tool_roll,-.24*reload_pose if p.hp>0 else 0.,1.-exp(-15.*dt))
	if p.hp<=0:
		next="fall"
		transient=0
		head_angle=0
	elif p.victory:
		transient=0
		upper_pitch=-.53*celebrate
	elif p.draw_time>.18 and action!="draw":
		next="draw"
		transient=.25
	elif transient>0: next=action
	elif p.inspect>.0: next="inspect"
	elif (absf(travel.y)>2.1 or airborne and (absf(travel.y)>.5 or travel.y>-.35 and clock<.22)) and p.speed<.1:
		next="jump" if not airborne or (action=="jump" and clock<.2) else "air"
		airborne=true
	elif airborne:
		airborne=false
		next="land"
		transient=.18
	elif p.duck: next="low_walk" if p.speed>.4 else "duck"
	elif p.speed>.55:
		next="run" if p.speed>7 else "walk"
		if absf(travel.x)>absf(travel.z)*1.18: next="left" if travel.x<0 else "right"
		elif travel.z>.25: next="back"
	elif absf(turn)>.13:next="turn"
	if next in ["run","walk","left","right","back","low_walk"]:
		rate=clampf(p.speed/(4.9 if next=="run" else 2.1 if p.duck else 3.3),.45,2.05)
	move_speed=Vector2(travel.x,travel.z).length()
	if move_speed>.1:
		var bearing=atan2(travel.x,-travel.z)
		sector=posmod(roundi(bearing*4./PI),8)
		var angle=lerp_angle(atan2(stride_direction.x,-stride_direction.z),bearing,1.-exp(-23.*dt) if gait_mix>.1 else 1.)
		stride_direction=Vector3(sin(angle),0,-cos(angle))
	memory=p.hp
	play(next,rate)
	advance(dt)
	visible=p.hp>0 or clock<1.42

func relax(dt: float):
	look_mix=lerpf(look_mix,0. if action in ["inspect","draw","fall"] else 1.,1.-exp(-12.*dt)) if dt>0 else 1.
	for side in ["L","R"]:
		var s=1 if side=="R" else -1
		var a=sk.find_bone("UpperArm"+side)
		var b=sk.find_bone("Forearm"+side)
		var c=sk.find_bone("Hand"+side)
		var upper=sk.get_bone_global_pose(a)
		var elbow=sk.get_bone_global_pose(b)
		var travel=sin(stride_phase*TAU)*gait_mix*s*.42
		var q=Quaternion((elbow.origin-upper.origin).normalized(),Vector3(.29*s,-1.,.08+travel).normalized())
		upper.basis=Basis(Quaternion.IDENTITY.slerp(q,look_mix))*upper.basis
		orient(a,upper)
		elbow=sk.get_bone_global_pose(b)
		var fore=sk.get_bone_global_pose(c).origin-elbow.origin
		q=Quaternion(fore.normalized(),Vector3(-.04*s,-1.,-.23+travel).normalized())
		elbow.basis=Basis(Quaternion.IDENTITY.slerp(q,look_mix))*elbow.basis
		orient(b,elbow)

func plant(dt: float):
	# In stance the sole travels opposite to the rendered body's horizontal movement.
	var gait=action in ["walk","run","left","right","back","low_walk"]
	gait_mix=move_toward(gait_mix,1. if gait else 0.,dt*7.5)
	if gait_mix<.001:return
	var low=action=="low_walk"
	var sprint=action=="run"
	var stride=1.26 if low else (2.54 if sprint else 2.04)
	var hold=.42 if low else (.26 if sprint else .34)
	var pace=move_speed
	if pace<0:
		pace=2.1 if low else (5.9 if sprint else 3.5)
		stride_direction={"left":Vector3.LEFT,"right":Vector3.RIGHT,"back":Vector3.BACK}.get(action,Vector3.FORWARD)
	stride_phase=fposmod(stride_phase+dt*pace/stride,1.)
	var hip_id=sk.find_bone("Hips")
	var h=sk.get_bone_pose_position(hip_id)
	var target_y=.468 if low else .84+.033*cos(4.*PI*(stride_phase-hold*.5))
	h.y=lerpf(h.y,target_y,gait_mix)
	sk.set_bone_pose_position(hip_id,h)
	for side in ["L","R"]:
		var sign_=1 if side=="R" else -1
		var t=fposmod(stride_phase+(.5 if sign_==1 else 0.),1.)
		var swing=clampf((t-hold)/(1.-hold),0,1)
		var sweep=(hold*.5-t) if t<hold else hold*(smoothstep(0.,1.,swing)-.5)
		var goal=Vector3(.14*sign_,.117,.008)+stride_direction*stride*sweep
		goal.y+=pow(sin(PI*swing),2.)*(.078 if low else .19 if sprint else .124)
		var a=sk.find_bone("Thigh"+side)
		var b=sk.find_bone("Shin"+side)
		var c=sk.find_bone("Foot"+side)
		var upper=sk.get_bone_global_pose(a)
		var knee=sk.get_bone_global_pose(b)
		var foot=sk.get_bone_global_pose(c)
		var u=upper.origin.distance_to(knee.origin)
		var v=knee.origin.distance_to(foot.origin)
		var to=foot.origin.lerp(goal,gait_mix)-upper.origin
		var length=clampf(to.length(),.07,u+v-.0001)
		var along=(u*u+length*length-v*v)/(2.*length)
		var pole=Vector3(.105*sign_,0.,-1.).slide(to.normalized()).normalized()
		var bend=to.normalized()*along+pole*sqrt(maxf(0.,u*u-along*along))
		upper.basis=Basis(Quaternion((knee.origin-upper.origin).normalized(),bend.normalized()))*upper.basis
		orient(a,upper)
		knee=sk.get_bone_global_pose(b)
		var shank=sk.get_bone_global_pose(c).origin-knee.origin
		knee.basis=Basis(Quaternion(shank.normalized(),(to.normalized()*length-bend).normalized()))*knee.basis
		orient(b,knee)
		var ankle=sk.get_bone_global_pose(c)
		ankle.basis=foot.basis.orthonormalized().slerp(sk.get_bone_global_rest(c).basis.orthonormalized(),gait_mix)
		orient(c,ankle)

func orient(id: int,world_pose: Transform3D):
	# Preserve bind translations and scales. Only the rotation is solved.
	var parent=sk.get_bone_global_pose(sk.get_bone_parent(id))
	var local=parent.basis.inverse()*world_pose.basis
	sk.set_bone_pose_rotation(id,local.orthonormalized().get_rotation_quaternion())
