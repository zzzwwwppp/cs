extends CharacterBody3D

const Arena = preload("res://scripts/arena.gd")
const DB = preload("res://scripts/catalog.gd")
var spec: DB.Spec
var draw_time := 0.0
var inspect := 0.0
var use_time := 0.0
var gear: Node3D
var previous := DB.P9
var knife:=DB.TANTO
var pack:Array=DB.ready_kit(0,knife)
var spares:Array=DB.filled(true)
var return_slot:=DB.P9
var heat=0.
var heavy=false
var last_ack=0
var gravity=22.
const Weapon=preload("res://scripts/equipment/weapon_controller.gd")
var state=Weapon.IDLE
var inspect_style=0
var attack_timer=0.
var armor := 0
var helmet := 0
var buy_window:=-1.
var cash := 3200
var preferred := 0
var aim := 0
var magnification := 1.0
var alignment := 0.0
var base_fov := 79.0
var zoom_rate := 12.0
var sway:=.7
var prefs
var inertia:=Vector2.ZERO
var bump:=0.
var eye_y:=1.56
var running := false
var breath := 0.0
var run_pose := 0.0
var old_item: Node3D
var victory=false
var last_input=-1
var last_order=-1
var last_click=-1
var variant=0
var uid: int
var rig
var previous_root=Transform3D.IDENTITY
func create_body(side):
	if DisplayServer.get_name()=="headless":
		var bare=Arena.Actor.new()
		bare.prepare(variant,true)
		return bare
	return Arena.character(side,variant)
func enable_rig():
	if render_model is Arena.Actor:
		rig=render_model
	elif not rig:
		rig=Arena.Actor.new()
		rig.prepare(variant,true)
		rig.prop=Node3D.new()
		rig.add_child(rig.prop)
		add_child(rig)
	previous_root=global_transform


func cancel_aim() -> void:
	aim = 0
	alignment = 0
	magnification = 1
	if camera:
		camera.fov = base_fov

func allow_aim() -> bool:
	return hp>0 and not running and reload_left<=0 and not spec.optics.is_empty()

func cycle_aim() -> void:
	if not allow_aim():
		return
	inspect = 0
	aim = (aim+1)%(spec.optics.size()+1)

func zoom() -> int:
	return spec.optics[aim-1] if aim>0 and aim<=spec.optics.size() else 0

var nick: String
var team: int
var mine: bool
var life := 0
var kills := 0
var deaths := 0
var hp := 100
var respawn := 0.0
var slot := 0
var ammo := DB.filled()
var cooldown := 0.0
var reload_left := 0.0
var pitch := 0.0
var duck := false
var speed := 0.0
var mover := 0.0
var visual
var kick=0.
var inspect_mix=0.
var predict_left=0.
var recoil := 0.0
var render_model: Node3D
var collider := CollisionShape3D.new()
var camera: Camera3D
var hands := Node3D.new()

var distance_walked := 0.0
var protection := 0.0

func init(id: int, title: String, side: int, owned: bool) -> void:
	uid = id
	nick = title
	team = side
	mine = owned
	collision_layer = 2
	collision_mask = 1
	floor_snap_length = 0.34
	floor_constant_speed = true
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.37
	capsule.height = 1.86
	collider.shape = capsule
	collider.position.y = 0.93
	add_child(collider)
	if mine:
		camera = Camera3D.new()
		add_child(camera)
		camera.fov = 79
		camera.near = 0.025
		camera.current = true
		camera.add_child(hands)
		# Camera fill affects only view meshes on layer 18. World lighting is untouched.
		var fill=DirectionalLight3D.new()
		camera.add_child(fill)
		fill.light_cull_mask=1<<17
		fill.rotation_degrees=Vector3(-32,-38,0)
		fill.light_color=Color("fff3e2")
		fill.light_energy=1.23
		fill.shadow_enabled=false
	else:
		render_model = create_body(team)
		add_child(render_model)
		render_model.top_level = true
		render_model.add_child(hands)
		if render_model is Arena.Actor: render_model.prop=hands
	if get_parent().get("server") or not mine:enable_rig()
	pack=DB.ready_kit(side,knife)
	preferred=pack[0]
	set_tool(preferred)

func change_side(side:int):
	if side==team:return
	team=side
	if mine:
		gear.queue_free()
		gear=spec.make_model("first",team)
		hands.add_child(gear)
		return
	render_model.remove_child(hands)
	render_model.queue_free()
	render_model=create_body(side)
	add_child(render_model)
	render_model.top_level=true
	render_model.global_transform=global_transform
	render_model.add_child(hands)
	if render_model is Arena.Actor:render_model.prop=hands
	enable_rig()

func set_tool(index: int) -> void:
	if spec and slot==index:
		return
	cancel_aim()
	predict_left=0.
	heat=0.
	heavy=false
	attack_timer=0.
	reload_left=0.
	if spec and spec.pocket<3:return_slot=slot
	previous = slot
	if previous not in pack or previous==index:
		for spare in pack:
			if spare>=0 and spare!=index:
				previous=spare
				break
	slot = index
	spec = DB.item(slot)
	if gear:
		if is_instance_valid(old_item):old_item.queue_free();old_item=null
		if mine and gear.has_meta("hd") and (spec.firearm() or spec.melee()):
			old_item=gear
		else:
			gear.hide()
			gear.queue_free()
	gear = spec.make_model("first" if mine else "third",team)
	hands.add_child(gear)
	draw_time = spec.switch_time
	use_time = 0
	inspect = 0

func spawn(pos: Vector3, number: int, shield: float) -> void:
	cancel_aim()
	running = false
	victory=false
	eye_y=1.56
	bump=0.
	inertia=Vector2.ZERO
	inspect = 0
	use_time = 0
	attack_timer=0.
	heavy=false
	life = number
	hp = 100
	var carried=ammo
	ammo = DB.filled()
	spares=DB.filled(true)
	for id in DB.THROWS:ammo[id]=carried[id]
	heat=0.
	armor = 0
	helmet = 0
	respawn = 0
	cooldown = 0
	reload_left = 0
	recoil = 0
	kick=0.
	inspect_mix=0.
	predict_left=0.
	if rig and rig.tree:
		rig.shock_time=0.
		rig.tree.set("parameters/Impulse/add_amount",0.)
	protection = shield
	velocity = Vector3.ZERO
	set_tool(preferred)
	pose(pos, PI if team == 1 else 0.0, 0, false, 0)
	if mine:
		camera.position.y = 1.56
	else:
		render_model.global_transform = global_transform
	previous_root=global_transform
	alive(true)

func alive(on: bool) -> void:
	if not on:
		cancel_aim()
	collision_layer = 2 if on else 0
	hands.visible = on
	if not mine:
		if not render_model is Arena.Actor or on: render_model.visible = on

func pose(pos: Vector3, angle: float, tilt: float, low: bool, pace: float) -> void:
	position = pos
	rotation.y = angle
	pitch = tilt
	speed = pace
	if low != duck:
		duck = low
		collider.shape.height = 1.23 if duck else 1.86
		collider.position.y = collider.shape.height * 0.5

func walk(dt: float, active: bool, jump: bool) -> bool:
	var axes := Vector2.ZERO
	var low := false
	var run := false
	if active:
		axes = Vector2(int(prefs.held(KEY_D)) - int(prefs.held(KEY_A)),
			int(prefs.held(KEY_S)) - int(prefs.held(KEY_W))).normalized()
		low = prefs.held(KEY_CTRL)
		run = prefs.held(KEY_SHIFT)
	running = run and not low and axes.length_squared()>0
	if running or jump: cancel_aim()
	var pace := 3.1 if low else (8.9 if run else 6.15)
	var motion := transform.basis * Vector3(axes.x, 0, axes.y) * pace * spec.speed
	var floor_before:=is_on_floor()
	var accel := (58.0 if axes==Vector2.ZERO else 42.) if floor_before else 15.0
	velocity.x = move_toward(velocity.x, motion.x, accel*dt)
	velocity.z = move_toward(velocity.z, motion.z, accel*dt)
	if is_on_floor():
		velocity.y = 7.25 if active and jump else -0.5
	else:
		velocity.y -= gravity*dt
	var old := position
	pose(position, rotation.y, pitch, low, 0)
	var falling:=velocity.y
	move_and_slide()
	if floor_before and velocity.y>3.:bump=-.055
	if not floor_before and is_on_floor() and falling< -3.:bump=maxf(-.14,falling*.011)
	var traveled := Vector2(position.x-old.x, position.z-old.z).length()
	speed = traveled / dt if is_on_floor() else 0.0
	distance_walked += speed*dt
	if distance_walked >= 2.45:
		distance_walked = 0.0
		return true
	return false

func eye() -> Vector3:
	return position + Vector3.UP*(camera.position.y if mine else eye_y)

func look_direction() -> Vector3:
	return -Basis.from_euler(Vector3(pitch,rotation.y,0.0)).z

func animate(dt: float) -> void:
	state=Weapon.update(self,dt)
	if rig and rig!=render_model:
		var travel=basis.inverse()*(global_position-previous_root.origin)/maxf(.0001,dt)
		rig.step(self,dt,travel,angle_difference(previous_root.basis.get_euler().y,rotation.y))
		previous_root=global_transform
	var blend := 1.0-exp(-22.0*dt)
	mover += dt*speed*2.25
	recoil = move_toward(recoil,0.0,dt*6.8)
	var swing := sin(mover)*minf(speed/5.0,1.0)*sway
	eye_y=lerpf(eye_y,1.05 if duck else 1.56,1.-exp(-17.*dt))
	var reload_pose := sin(PI*clampf(reload_left/spec.load_time,0,1))
	breath += dt*spec.motion
	draw_time = maxf(0,draw_time-dt)
	inspect = maxf(0,inspect-dt)
	use_time = maxf(0,use_time-dt)
	inspect_mix=lerpf(inspect_mix,sin(inspect*PI/1.6),1.-exp(-21.*dt))
	var showoff:float=inspect_mix
	var rise := sin(draw_time/spec.switch_time*PI*0.5)
	var toss := sin(clampf(use_time/.48,0,1)*PI)
	if mine:
		var motion_scale:float=.18 if visual and visual.reduce else 1.
		var movement:float=motion_scale*(visual.weapon_sway*.01 if visual else 1.)
		var view:float=motion_scale*(visual.camera_fx*.01 if visual else 1.)
		var shake:float=motion_scale*(visual.shake*.01 if visual else .65)
		kick=lerpf(kick,recoil,1.-exp(-dt*(48. if recoil>kick else 18.)))
		var pulse:float=kick*movement*spec.motion
		var alpha := 1.0-exp(-zoom_rate*dt)
		var z := zoom()
		alignment = lerpf(alignment,1.0 if z else 0.0,alpha)
		magnification = lerpf(magnification,1.16 if z==1 else maxf(1,z),alpha)
		if z==0 and magnification<1.002:
			magnification = 1
			alignment = 0
		camera.fov = rad_to_deg(2*atan(tan(deg_to_rad(base_fov)*0.5)/magnification))
		bump=lerpf(bump,0.,1.-exp(-11.*dt))
		inertia=inertia.lerp(Vector2.ZERO,1.-exp(-9.*dt))
		camera.position.y=eye_y+(bump*sway+.012*absf(swing))*(1.-alignment)*view
		camera.rotation.z=swing*.004*(1.-alignment)*view+kick*.009*shake*(1.-.8*alignment)
		swing*=movement
		camera.rotation.x = pitch
		var idle := .0025*sin(breath*3.1)*sway*movement
		var palm := Vector3(.128+swing*.006-.094*showoff,-.133+absf(swing)*.005+idle-.062*rise-.047*reload_pose+.029*showoff+.033*toss,-.166+.012*pulse-.042*showoff-.072*toss)
		var turn := Vector3(.03+pulse*.099*spec.motion+reload_pose*.59-rise*.5+toss*.72,.099+showoff*1.05,-reload_pose*.77+showoff*.43+rise*.34)
		hands.scale = Vector3.ONE*(.31 if spec.reach>.69 else .36)
		if spec.kind==DB.Spec.Type.THROWABLE: hands.scale = Vector3.ONE*.41
		# The Resource controls each variant’s presentation and pace.
		turn.z += (spec.motion-.92)*(.76*showoff+.5*reload_pose+.62*rise)
		turn.y += sin(inspect*TAU/1.6)*showoff*.18*spec.motion
		palm.z -= .045*showoff*spec.motion
		palm.x += sin(PI*reload_left/spec.load_time)*.041*spec.motion
		if gear.has_meta("hd"):
			run_pose=lerpf(run_pose,float(running),1.-exp(-8.*dt))
			var drop=sin(minf(draw_time/spec.switch_time,1.)*PI)
			if is_instance_valid(old_item):
				if draw_time<spec.switch_time*.5:
					old_item.queue_free()
				else:
					old_item.visible=true
			else:
				drop=rise
			var focus=smoothstep(0.,1.,showoff)
			var length_adjust=.052 if spec.pocket==1 else 0.
			palm=Vector3(.171+.008*swing-.096*focus,-.145+idle+.005*absf(swing)-.32*drop-.086*reload_pose-.081*run_pose+.052*focus,-.308-.09*focus-.048*reload_pose+.026*pulse-length_adjust)
			turn=Vector3(.022+.088*pulse+.28*reload_pose-.44*drop-.28*run_pose,.139+.92*focus+.20*run_pose+sin(inspect*TAU/1.6)*showoff*.085,-.04-.43*reload_pose+.41*focus+.24*drop-.23*run_pose)
			if spec.melee():
				var phase=1.-clampf(attack_timer/(.67 if heavy else .36),0.,1.)
				var slash=sin(phase*PI)
				var snap=sin(phase*TAU)
				palm+=Vector3(-.20*slash+.048,.04*slash,-.123-(.36 if heavy else .14)*slash)
				turn+=Vector3(.5*snap,(-.22 if heavy else -.86)*snap,-.56*slash)
				turn.z+=focus*(.53 if inspect_style else -.21)
				if slot==DB.FOLD:turn.y+=.56*focus*sin(8*inspect)+.9*drop
				if slot==DB.CURVE:turn.x+=.41*focus
			elif use_time>0:
				turn.x+=.75*toss
				palm.z-=.15*toss
			hands.scale=Vector3.ONE
			palm+=Vector3(-inertia.x,inertia.y-bump*.3,0)*sway*movement
			hands.position=palm.lerp(Vector3(0,-.164,-.279+.011*pulse),alignment)
			hands.rotation=turn.lerp(Vector3(.017*pulse,0,0),alignment)
			gear.visible=magnification<1.30 and (not is_instance_valid(old_item) or draw_time<spec.switch_time*.5)
			var sk: Skeleton3D=gear.get_node(gear.get_meta("wrist"))
			for finger in ["Index1L","Middle1L","Ring1L","Little1L","Thumb1L","Index1R","Index2L","Middle2L","Ring2L","Little2L","Thumb2L","Index2R"]:
				var i=sk.find_bone(finger)
				if i<0:continue
				var bend=(sin(breath*2.7+i*.31)*.018-.1*focus-.18*reload_pose)*(.48 if "2" in finger else 1.)
				sk.set_bone_pose_rotation(i,sk.get_bone_rest(i).basis.get_rotation_quaternion()*Quaternion(Vector3.RIGHT,bend))
			return
		if is_instance_valid(old_item):old_item.queue_free()
		var sight := Vector3(0,-.164*hands.scale.y,-.19)
		hands.position = palm.lerp(sight,alignment)
		hands.rotation = turn.lerp(Vector3(.017*pulse,0,0),alignment)
		gear.visible = magnification<1.29
	else:
		var local_travel=transform.basis.inverse()*(position-render_model.global_position)*blend/maxf(dt,.0001)
		var yaw_gap=angle_difference(render_model.rotation.y,rotation.y)
		render_model.global_position = render_model.global_position.lerp(position,blend)
		render_model.rotation.y = lerp_angle(render_model.rotation.y, rotation.y,blend)
		if render_model is Arena.Actor:
			render_model.step(self,dt,local_travel,yaw_gap)
			return
		render_model.scale.y = lerpf(render_model.scale.y,0.665 if duck else 1.0,blend)
		render_model.get_node("Helmet").rotation.x = pitch*0.66
		render_model.get_node("LegL").rotation.x = swing*0.63
		render_model.get_node("LegR").rotation.x = -swing*0.63
		render_model.get_node("ArmL").rotation.x = pitch*0.66-reload_pose+toss*.9
		render_model.get_node("ArmR").rotation.x = pitch*0.66-reload_pose+toss*.9+alignment*.23
		alignment = lerpf(alignment,1.0 if aim else 0.0,blend)
		hands.position = Vector3(0.184-alignment*.09,1.16+alignment*.18+toss*.25+sin(pitch*0.66)*0.42,-0.476+recoil*0.076)
		hands.rotation = Vector3(pitch-reload_pose*0.8,0.095,0)

func fallback() -> int:
	for id in pack:
		if id>=0: return id
	return knife

func basic_kit() -> void:
	pack=[-1,DB.P9,knife,-1,-1]
	ammo=DB.filled()
	spares=DB.filled(true)
	preferred=DB.P9
	set_tool(preferred)
