extends Node3D

const HARBOR = preload("res://assets/harbor.glb")
const MODELS = [preload("res://assets/coral.glb"), preload("res://assets/azure.glb")]
const GEAR = [preload("res://assets/arc.glb"), preload("res://assets/spark.glb"), preload("res://assets/nova.glb")]
var preview := Node3D.new()
var lens := Camera3D.new()
var targets: Array[StaticBody3D] = []
var elapsed := 0.0

func _ready() -> void:
	add_child(HARBOR.instantiate())
	var terrain := StaticBody3D.new()
	add_child(terrain)
	var layout: Array = JSON.parse_string(FileAccess.get_file_as_string("res://assets/arena.json"))
	for b in layout:
		var shape := CollisionShape3D.new()
		var block := BoxShape3D.new()
		block.size = Vector3(b[3], b[4], b[5])
		shape.shape = block
		shape.position = Vector3(b[0], b[1], b[2])
		shape.rotation.x = b[6]
		terrain.add_child(shape)

	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-52, 32, 0)
	light.light_color = Color("fff1d8")
	light.light_energy = 0.83
	light.shadow_enabled = true
	light.directional_shadow_max_distance = 67
	light.shadow_bias = 0.055
	add_child(light)
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color("268eec")
	sky_mat.sky_horizon_color = Color("c0efff")
	sky_mat.sky_curve = 0.25
	sky_mat.ground_horizon_color = Color("bfedff")
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = Sky.new()
	env.sky.sky_material = sky_mat
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("dceeff")
	env.ambient_light_energy = 0.72
	env.fog_enabled = true
	env.fog_light_color = Color("bfe6fa")
	env.fog_density = 0.004
	var world := WorldEnvironment.new()
	world.environment = env
	add_child(world)
	add_child(preview)
	add_child(lens)
	lens.fov = 50
	lens.position = Vector3(2.4, 1.17, 10.0)
	lens.look_at(Vector3(-1.55, 1.27, 5.7))
	# The title screen uses the actual scene and game meshes.
	for team in 2:
		var bot := MODELS[team].instantiate() as Node3D
		preview.add_child(bot)
		bot.position = Vector3(1.48, 0, 7.34) if team == 0 else Vector3(-0.14, 0, 6.75)
		bot.rotation.y = -2.44 if team == 0 else 2.98
		bot.get_node("LegL").rotation.x = 0.27
		bot.get_node("LegR").rotation.x = -0.27
		var prop := GEAR[team*2].instantiate() as Node3D
		bot.add_child(prop)
		prop.get_node("Sleeve").hide()
		prop.position = Vector3(0.19, 1.14, -0.43)
		prop.rotation_degrees = Vector3(-14, 42, 7)
	for pos in [Vector3(0, 0, 10), Vector3(13, 0, 15), Vector3(-13, 0, 14), Vector3(0,0,-8), Vector3(14,0,6)]:
		var bot := StaticBody3D.new()
		add_child(bot)
		bot.position = pos
		bot.rotation.y = PI
		bot.add_child(MODELS[1].instantiate())
		var col := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = Vector3(0.8, 1.86, 0.65)
		col.shape = shape
		col.position.y = 0.93
		bot.add_child(col)
		targets.append(bot)
	mode(true, false)

func mode(menu: bool, solo: bool) -> void:
	preview.visible = menu
	lens.current = menu
	for bot in targets:
		bot.visible = solo
		bot.collision_layer = 4 if solo else 0
		bot.set_meta("hp", 100)
		bot.set_meta("wake", 0.0)

func tick_targets(delta: float) -> void:
	for bot in targets:
		if not bot.visible:
			var t: float = bot.get_meta("wake") - delta
			bot.set_meta("wake", t)
			if t <= 0.0:
				bot.show()
				bot.collision_layer = 4
				bot.set_meta("hp", 100)

func _process(delta: float) -> void:
	if not preview.visible:
		return
	elapsed += delta
	for i in 2:
		var bot := preview.get_child(i)
		bot.get_node("Helmet").rotation.y = sin(elapsed*0.76+i*2.0)*0.13
		bot.get_node("Helmet").position.y = 1.39 + 0.009*sin(elapsed*2.3+i)
