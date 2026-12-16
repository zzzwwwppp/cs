extends CharacterBody3D

const Arena = preload("res://scripts/arena.gd")
const DB = preload("res://scripts/catalog.gd")
var spec: DB.Spec
var draw_time := 0.0
var inspect := 0.0
var use_time := 0.0
var gear: Node3D
var previous := 3
var pack := [0,3,22,16,23]
var armor := 0
var helmet := 0
var cash := 3200
var preferred := 0
var aim := 0
var magnification := 1.0
var alignment := 0.0
var base_fov := 79.0
var zoom_rate := 12.0
var running := false
var breath := 0.0
var uid: int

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
	else:
		render_model = Arena.MODELS[team].instantiate()
		add_child(render_model)
		render_model.top_level = true
		render_model.add_child(hands)
	set_tool(0)

func set_tool(index: int) -> void:
	if spec and slot==index:
		return
	cancel_aim()
	previous = slot
	if previous not in pack or previous==index:
		for spare in pack:
			if spare>=0 and spare!=index:
				previous=spare
				break
	slot = index
	spec = DB.item(slot)
	if gear:
		gear.hide()
		gear.queue_free()
	gear = spec.make_model("first" if mine else "third")
	hands.add_child(gear)
	draw_time = 0.28
	use_time = 0
	inspect = 0

func spawn(pos: Vector3, number: int, shield: float) -> void:
	cancel_aim()
	running = false
	inspect = 0
	use_time = 0
	life = number
	hp = 100
	ammo = DB.filled()
	armor = 0
	helmet = 0
	respawn = 0
	cooldown = 0
	reload_left = 0
	recoil = 0
	protection = shield
	velocity = Vector3.ZERO
	set_tool(preferred)
	pose(pos, PI if team == 1 else 0.0, 0, false, 0)
	if mine:
		camera.position.y = 1.56
	else:
		render_model.global_transform = global_transform
	alive(true)

func alive(on: bool) -> void:
	if not on:
		cancel_aim()
	collision_layer = 2 if on else 0
	hands.visible = on
	if not mine:
		render_model.visible = on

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
		axes = Vector2(int(Input.is_physical_key_pressed(KEY_D)) - int(Input.is_physical_key_pressed(KEY_A)),
			int(Input.is_physical_key_pressed(KEY_S)) - int(Input.is_physical_key_pressed(KEY_W))).normalized()
		low = Input.is_key_pressed(KEY_CTRL)
		run = Input.is_key_pressed(KEY_SHIFT)
	running = run and not low and axes.length_squared()>0
	if running: cancel_aim()
	var pace := 3.1 if low else (8.9 if run else 6.15)
	var motion := transform.basis * Vector3(axes.x, 0, axes.y) * pace
	var accel := 48.0 if is_on_floor() else 16.0
	velocity.x = move_toward(velocity.x, motion.x, accel*dt)
	velocity.z = move_toward(velocity.z, motion.z, accel*dt)
	if is_on_floor():
		velocity.y = 7.25 if active and jump else -0.5
	else:
		velocity.y -= 22.0*dt
	var old := position
	pose(position, rotation.y, pitch, low, 0)
	move_and_slide()
	var traveled := Vector2(position.x-old.x, position.z-old.z).length()
	speed = traveled / dt if is_on_floor() else 0.0
	distance_walked += speed*dt
	if distance_walked >= 2.45:
		distance_walked = 0.0
		return true
	return false

func eye() -> Vector3:
	return position + Vector3.UP*(1.05 if duck else 1.56)

func look_direction() -> Vector3:
	return -Basis.from_euler(Vector3(pitch,rotation.y,0.0)).z

func animate(dt: float) -> void:
	var blend := 1.0-exp(-22.0*dt)
	mover += dt*speed*2.25
	recoil = move_toward(recoil,0.0,dt*6.8)
	var swing := sin(mover)*minf(speed/5.0,1.0)
	var reload_pose := sin(PI*clampf(reload_left/spec.load_time,0,1))
	breath += dt*spec.motion
	draw_time = maxf(0,draw_time-dt)
	inspect = maxf(0,inspect-dt)
	use_time = maxf(0,use_time-dt)
	var showoff := sin(inspect*PI/1.6)
	var rise := sin(draw_time/0.28*PI*0.5)
	var toss := sin(clampf(use_time/.48,0,1)*PI)
	if mine:
		var alpha := 1.0-exp(-zoom_rate*dt)
		var z := zoom()
		alignment = lerpf(alignment,1.0 if z else 0.0,alpha)
		magnification = lerpf(magnification,1.16 if z==1 else maxf(1,z),alpha)
		if z==0 and magnification<1.002:
			magnification = 1
			alignment = 0
		camera.fov = rad_to_deg(2*atan(tan(deg_to_rad(base_fov)*0.5)/magnification))
		camera.position.y = 1.05 if duck else 1.56
		camera.rotation.x = pitch
		var idle := .002*sin(breath*3.1)
		var palm := Vector3(.128+swing*.006-.094*showoff,-.133+absf(swing)*.005+idle-.062*rise-.047*reload_pose+.029*showoff+.033*toss,-.166+.012*recoil-.042*showoff-.072*toss)
		var turn := Vector3(.03+recoil*.099*spec.motion+reload_pose*.59-rise*.5+toss*.72,.099+showoff*1.05,-reload_pose*.77+showoff*.43+rise*.34)
		hands.scale = Vector3.ONE*(.31 if spec.reach>.69 else .36)
		if spec.id>=15: hands.scale = Vector3.ONE*.41
		# The Resource controls each variant’s presentation and pace.
		turn.z += (spec.motion-.92)*(.76*showoff+.5*reload_pose+.62*rise)
		turn.y += sin(inspect*TAU/1.6)*.18*spec.motion
		palm.z -= .045*showoff*spec.motion
		palm.x += sin(PI*reload_left/spec.load_time)*.041*spec.motion
		var sight := Vector3(0,-.164*hands.scale.y,-.19)
		hands.position = palm.lerp(sight,alignment)
		hands.rotation = turn.lerp(Vector3.ZERO,alignment)
		gear.visible = magnification<1.29
	else:
		render_model.global_position = render_model.global_position.lerp(position,blend)
		render_model.rotation.y = lerp_angle(render_model.rotation.y, rotation.y,blend)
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
	return 22

func basic_kit() -> void:
	pack=[-1,3,22,-1,-1]
	preferred=3
	set_tool(3)
