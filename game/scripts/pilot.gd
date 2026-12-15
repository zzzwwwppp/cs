extends CharacterBody3D

const Arena = preload("res://scripts/arena.gd")
const NAMES = ["弧光", "流萤", "星爆"]
const CAP = [24, 36, 8]
const POWER = [25, 17, 55]
const DELAY = [0.145, 0.092, 0.56]
const CHARGE = [1.45, 1.23, 1.85]
const REACH = [0.61, 0.42, 0.66]
var uid: int
var nick: String
var team: int
var mine: bool
var life := 0
var kills := 0
var deaths := 0
var hp := 100
var respawn := 0.0
var slot := 0
var ammo := [24,36,8]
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
var tools: Array[Node3D] = []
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
	for i in 3:
		var tool := Arena.GEAR[i].instantiate() as Node3D
		hands.add_child(tool)
		tools.append(tool)
		tool.get_node("Sleeve").visible = mine
		if mine:
			for mesh in tool.get_children():
				if mesh is MeshInstance3D:
					mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	set_tool(0)

func set_tool(index: int) -> void:
	slot = index
	for i in 3:
		tools[i].visible = i == slot

func spawn(pos: Vector3, number: int, shield: float) -> void:
	life = number
	hp = 100
	ammo = [24,36,8]
	respawn = 0
	cooldown = 0
	reload_left = 0
	recoil = 0
	protection = shield
	velocity = Vector3.ZERO
	set_tool(0)
	pose(pos, PI if team == 1 else 0.0, 0, false, 0)
	if mine:
		camera.position.y = 1.56
	else:
		render_model.global_transform = global_transform
	alive(true)

func alive(on: bool) -> void:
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
	var reload_pose := sin(PI*clampf(reload_left/CHARGE[slot],0,1))
	if mine:
		camera.position.y = lerpf(camera.position.y, (1.05 if duck else 1.56)+absf(swing)*0.015, blend)
		camera.rotation.x = pitch
		# Bring the whole first-person prop inside the body radius.
		hands.scale = Vector3.ONE*0.39
		hands.position = Vector3(0.142+swing*0.004, -0.119+absf(swing)*0.004-0.035*reload_pose, -0.14+0.014*recoil)
		hands.rotation = Vector3(0.025+recoil*0.095+reload_pose*0.55, 0.095, -0.55*reload_pose)
	else:
		render_model.global_position = render_model.global_position.lerp(position,blend)
		render_model.rotation.y = lerp_angle(render_model.rotation.y, rotation.y,blend)
		render_model.scale.y = lerpf(render_model.scale.y,0.665 if duck else 1.0,blend)
		render_model.get_node("Helmet").rotation.x = pitch*0.66
		render_model.get_node("LegL").rotation.x = swing*0.63
		render_model.get_node("LegR").rotation.x = -swing*0.63
		render_model.get_node("ArmL").rotation.x = pitch*0.66-reload_pose
		render_model.get_node("ArmR").rotation.x = pitch*0.66-reload_pose
		hands.position = Vector3(0.184,1.16+sin(pitch*0.66)*0.42,-0.476+recoil*0.076)
		hands.rotation = Vector3(pitch-reload_pose*0.8,0.095,0)
