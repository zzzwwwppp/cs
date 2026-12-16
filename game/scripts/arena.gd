extends Node3D

const HARBOR = preload("res://assets/harbor.glb")
const Actor=preload("res://scripts/hd_actor.gd")
static func character(team: int,variant:=0) -> Node3D:
	var idx=variant%2+(0 if team else 2)
	if not Gear.Spec.legacy and ResourceLoader.exists("res://assets/hd/characters/"+Actor.KEYS[idx]+".glb"):
		var unit=Actor.new()
		unit.prepare(idx)
		return unit
	return MODELS[team].instantiate()

const MODELS = [preload("res://assets/coral.glb"), preload("res://assets/azure.glb")]
const Gear = preload("res://scripts/catalog.gd")
var preview := Node3D.new()
var lens := Camera3D.new()
var targets: Array[StaticBody3D] = []
var elapsed := 0.0

const LEVELS = ["harbor","dunes","polar","pier","neon"]
const TITLES = ["07 号工业货场","黄沙古城","极地基地","深海码头","霓虹街区"]
const PADS = [
	[[0,10],[13,15],[-13,14],[0,-8],[14,6]],
	[[0,11],[7,10],[-12,19],[2,-5],[-17,6]],
	[[0,10],[9,18],[-9,8],[0,-11],[14,-5]],
	[[0,12],[-6,7],[14,15],[-17,-5],[1,-10]],
	[[0,12],[6,14],[-10,9],[2,-10],[-15,0]]
]
const SKY = [
	["268eec","c0efff","fff1d8","dceeff",.83,.72,-52,32],
	["3183d9","ffeccf","ffe4bf","e2eaff",.65,.64,-48,-39],
	["2356a3","c1e6f9","fff6dc","b0d1ff",.58,.69,-31,62],
	["196aae","bbe8fa","ffebcc","c3e3ff",.72,.67,-42,-24],
	["0b1436","443977","a2c4ff","e1deff",.48,.72,-56,16]
]
var level := -1
var district: Node3D
var light := DirectionalLight3D.new()
var env := Environment.new()
var sky_mat := ProceduralSkyMaterial.new()
var quality := 2
var district_finish := ShaderMaterial.new()
var surface_maps := {}

func _ready() -> void:
	add_child(light)
	light.directional_shadow_max_distance = 67
	light.shadow_bias = .055
	env.background_mode = Environment.BG_SKY
	env.sky = Sky.new()
	env.sky.sky_material = sky_mat
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.fog_enabled = true
	env.fog_sky_affect = .12
	var world := WorldEnvironment.new()
	world.environment = env
	add_child(world)
	district_finish.shader=preload("res://scripts/district.gdshader")
	load_level(0)
	add_child(preview)
	add_child(lens)
	lens.fov = 50
	lens.position = Vector3(2.4, 1.17, 10.0)
	lens.look_at(Vector3(-1.55, 1.27, 5.7))
	# The title screen uses the actual scene and game meshes.
	for team in 2:
		var bot := character(team)
		preview.add_child(bot)
		bot.position = Vector3(1.48, 0, 7.34) if team == 0 else Vector3(-0.14, 0, 6.75)
		bot.rotation.y = -2.44 if team == 0 else 2.98
		if not bot is Actor:
			bot.get_node("LegL").rotation.x = 0.27
			bot.get_node("LegR").rotation.x = -0.27
		var prop := Gear.item(team*2).make_model("third")
		bot.add_child(prop)
		if bot is Actor:
			bot.prop=prop
			bot.advance(.1)
			continue
		prop.position = Vector3(0.19, 1.14, -0.43)
		prop.rotation_degrees = Vector3(-14, 42, 7)
	for pos in [Vector3(0, 0, 10), Vector3(13, 0, 15), Vector3(-13, 0, 14), Vector3(0,0,-8), Vector3(14,0,6)]:
		var bot := StaticBody3D.new()
		add_child(bot)
		bot.position = pos
		bot.rotation.y = PI
		bot.add_child(character(1,targets.size()))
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
	for j in targets.size():
		var bot := targets[j]
		var pad: Array = PADS[level][j]
		bot.position=Vector3(pad[0],0,pad[1])
		bot.visible = solo
		bot.collision_layer = 4 if solo else 0
		bot.set_meta("hp", 100)
		bot.set_meta("wake", 0.0)

func tick_targets(delta: float) -> void:
	for bot in targets:
		if bot.visible and bot.get_child(0) is Actor:
			bot.get_child(0).advance(delta)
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
		if bot is Actor:
			bot.advance(delta)
			continue
		bot.get_node("Helmet").rotation.y = sin(elapsed*0.76+i*2.0)*0.13
		bot.get_node("Helmet").position.y = 1.39 + 0.009*sin(elapsed*2.3+i)

func load_level(id: int) -> void:
	if level==id: return
	level=id
	if district:
		remove_child(district)
		district.queue_free()
	district = load("res://assets/%s.glb"%LEVELS[id]).instantiate()
	add_child(district)
	var navigation := NavigationRegion3D.new()
	navigation.name="Routes"
	navigation.navigation_mesh=load("res://navigation/zone%d.res"%id)
	NavigationServer3D.map_set_cell_size(get_world_3d().navigation_map,.15)
	NavigationServer3D.map_set_cell_height(get_world_3d().navigation_map,.10)
	district.add_child(navigation)
	var terrain := StaticBody3D.new()
	district.add_child(terrain)
	var layout: Array = JSON.parse_string(FileAccess.get_file_as_string("res://assets/%s.json"%("arena" if id==0 else LEVELS[id])))
	for b in layout:
		var shape := CollisionShape3D.new()
		var block := BoxShape3D.new()
		block.size = Vector3(b[3], b[4], b[5])
		shape.shape = block
		shape.position = Vector3(b[0], b[1], b[2])
		shape.rotation.x = b[6]
		terrain.add_child(shape)

	if not surface_maps.has(id):
		surface_maps[id]=contact_map(layout,id)
	district_finish.set_shader_parameter("ground",surface_maps[id])
	district_finish.set_shader_parameter("zone",id)
	for child in district.get_children():
		if child is MeshInstance3D and child.name!="Glass":
			child.material_override=district_finish
	var preset: Array=SKY[id]
	light.rotation_degrees=Vector3(preset[6],preset[7],0)
	light.light_color=Color(preset[2])
	light.light_energy=preset[4]
	sky_mat.sky_top_color=Color(preset[0])
	sky_mat.sky_horizon_color=Color(preset[1])
	sky_mat.ground_horizon_color=Color(preset[1])
	sky_mat.sky_curve=.24
	env.ambient_light_color=Color(preset[3])
	env.ambient_light_energy=preset[5]
	env.fog_light_color=Color(preset[1])
	env.fog_density=.007 if id==4 else .003
	if id==2:
		var mat := StandardMaterial3D.new()
		mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.albedo_color=Color(.13,.69,.89,.29)
		district.get_node("Glass").material_override=mat
		for d in [-1,1]:
			glow(Vector3(13*d,3.6,10*d),Color("28dfff"))
	if id==4:
		for d in [-1,1]:
			shop_sign("星 潮 便 利 店",Vector3(-15,4.37,6.23*d),d,Color.WHITE,0.012)
			shop_sign("夜 航",Vector3(19,6,6*d+4.03*d),d,Color("ff5da9"),.041)
			shop_sign("跃 港  •  赛 场",Vector3(-17,7.1,17.48*d),d,Color("40ffff"),.018)
			for facing in [-1,1]:
				shop_sign("光\n速\n站",Vector3(-11.82,7.32,10.98*d+.31*facing),facing,Color("ff85ad"),.018)
				shop_sign("极\n昼",Vector3(14.93,5.9,5.41*d+.32*facing),facing,Color("77f7ff"),.019)
			glow(Vector3(-13,3.2,5*d),Color("38ffff"))
			glow(Vector3(4,3,5*d),Color("ff328a"))
			glow(Vector3(12,-1.1,6*d),Color("b26bff"))
			glow(Vector3(16,5,10*d),Color("ff4399"))
	configure(quality)

func glow(at: Vector3,tint: Color) -> void:
	var lamp := OmniLight3D.new()
	lamp.light_color=tint
	lamp.omni_range=11
	lamp.light_energy=3.2
	lamp.position=at
	district.add_child(lamp)

var sign_font:SystemFont
func shop_sign(title: String,pos: Vector3,side: int,color: Color,scale_: float) -> void:
	var signboard := Label3D.new()
	if not sign_font:
		sign_font=SystemFont.new()
		sign_font.font_names=PackedStringArray(["Microsoft YaHei","SimHei"])
		sign_font.font_weight=800
	signboard.font=sign_font
	signboard.text=title
	signboard.modulate=color
	signboard.font_size=68
	signboard.pixel_size=scale_
	signboard.outline_size=7
	signboard.position=pos
	signboard.rotation.y=0.0 if side>0 else PI
	district.add_child(signboard)

func configure(q: int) -> void:
	quality=clampi(q,0,3)
	district_finish.set_shader_parameter("fine",quality>0)
	light.shadow_enabled=quality>0
	light.directional_shadow_max_distance=[25,35,64,86][quality]
	get_viewport().msaa_3d=[Viewport.MSAA_DISABLED,Viewport.MSAA_DISABLED,Viewport.MSAA_2X,Viewport.MSAA_4X][quality]
	for child in district.get_children():
		if child is OmniLight3D: child.visible=quality>0

# Soft contact shading derived once per level from the existing solid footprints.
# G also stores repeatable grain for material variation. No per-frame CPU updates.
func contact_map(layout: Array, id: int) -> Texture2D:
	const SCALE := 5
	const W := 48*SCALE
	const H := 60*SCALE
	var pixels := PackedByteArray()
	pixels.resize(W*H*2)
	pixels.fill(255)
	var rng := RandomNumberGenerator.new()
	rng.seed=908+id
	for i in W*H:
		pixels[i*2+1]=rng.randi()&255
	for b in layout:
		if b[1]-b[4]*.5>.35 or b[1]+b[4]*.5<.24 or b[6]!=0: continue
		var center:=Vector2(b[0]+24,b[2]+30)*SCALE
		var half:=Vector2(b[3],b[5])*(.5*SCALE)
		var fade:=clampf(b[4]*.54,.35,1.3)*SCALE
		var edge:=Vector2.ONE*ceilf(fade)
		var a:=(center-half-edge).floor().max(Vector2.ZERO)
		var z:=(center+half+edge).ceil().min(Vector2(W,H))
		for y in range(int(a.y),int(z.y)):
			for x in range(int(a.x),int(z.x)):
				var delta:=((Vector2(x+.5,y+.5)-center).abs()-half).max(Vector2.ZERO)
				var t:=maxf(0.,1.-delta.length()/fade)
				var idx:=(y*W+x)*2
				pixels[idx]=mini(pixels[idx],roundi(255.-105.*t*t))
	var img:=Image.create_from_data(W,H,false,Image.FORMAT_RG8,pixels)
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)
